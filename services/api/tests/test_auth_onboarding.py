"""Phase 2 integration tests for auth session mapping, onboarding, profile, and RBAC."""

from collections.abc import AsyncIterator

import pytest
from httpx import ASGITransport, AsyncClient
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.auth.verifier import TokenVerificationError, get_token_verifier
from app.db.base import Base
from app.db.session import get_db_session
from app.main import create_app
from app.models.identity import AuditLog, User, UserStatus
from app.repositories.identity import IdentityRepository
from app.schemas.identity import VerifiedIdentity


class FakeTokenVerifier:
    def __init__(self, tokens: dict[str, VerifiedIdentity]) -> None:
        self._tokens = tokens

    async def verify_id_token(self, token: str) -> VerifiedIdentity:
        if token not in self._tokens:
            raise TokenVerificationError("Invalid or expired authentication token")
        return self._tokens[token]


@pytest.fixture
async def test_env() -> AsyncIterator[tuple[AsyncClient, async_sessionmaker[AsyncSession]]]:
    engine = create_async_engine("sqlite+aiosqlite:///:memory:", future=True)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    session_factory = async_sessionmaker(bind=engine, class_=AsyncSession, expire_on_commit=False)

    app = create_app()

    async def _override_db() -> AsyncIterator[AsyncSession]:
        async with session_factory() as session:
            yield session

    verifier = FakeTokenVerifier(
        {
            "tok-founder": VerifiedIdentity(
                provider="firebase",
                provider_uid="fb-uid-founder",
                email="founder@sprintx.test",
                email_verified=True,
                display_name="Sandeep Founder",
            ),
            "tok-other": VerifiedIdentity(
                provider="firebase",
                provider_uid="fb-uid-other",
                email="other@sprintx.test",
                email_verified=True,
            ),
            "tok-admin": VerifiedIdentity(
                provider="firebase",
                provider_uid="fb-uid-admin",
                email="admin@sprintx.test",
                email_verified=True,
            ),
            "tok-suspended": VerifiedIdentity(
                provider="firebase",
                provider_uid="fb-uid-suspended",
                email="suspended@sprintx.test",
                email_verified=False,
            ),
        }
    )

    app.dependency_overrides[get_db_session] = _override_db
    app.dependency_overrides[get_token_verifier] = lambda: verifier

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        yield client, session_factory

    await engine.dispose()


async def test_missing_and_invalid_token_rejected(
    test_env: tuple[AsyncClient, async_sessionmaker[AsyncSession]],
) -> None:
    client, _ = test_env
    assert (await client.post("/api/v1/auth/session")).status_code == 401
    assert (
        await client.post(
            "/api/v1/auth/session", headers={"Authorization": "Bearer bad-token"}
        )
    ).status_code == 401


async def test_session_provisioning_is_idempotent_and_onboarding_works(
    test_env: tuple[AsyncClient, async_sessionmaker[AsyncSession]],
) -> None:
    client, session_factory = test_env
    headers = {"Authorization": "Bearer tok-founder"}

    first = await client.post("/api/v1/auth/session", headers=headers)
    assert first.status_code == 200
    body1 = first.json()
    assert body1["is_new_user"] is True
    assert body1["user"]["roles"] == ["member"]
    assert body1["user"]["onboarding_completed"] is False

    second = await client.post("/api/v1/auth/session", headers=headers)
    assert second.status_code == 200
    body2 = second.json()
    assert body2["is_new_user"] is False
    assert body2["user"]["id"] == body1["user"]["id"]

    onboarding = await client.post(
        "/api/v1/onboarding/complete",
        headers=headers,
        json={
            "first_name": "Sandeep",
            "last_name": "M",
            "username": "sandeep_m",
            "primary_persona": "Founder",
            "location": "Hyderabad, India",
            "interests": ["AIStartups", "Investments"],
        },
    )
    assert onboarding.status_code == 200
    ob_body = onboarding.json()
    assert ob_body["onboarding_completed"] is True
    assert ob_body["profile"]["username"] == "sandeep_m"
    assert ob_body["profile"]["primary_persona"] == "Founder"
    assert "founder" in ob_body["roles"]
    assert "admin" not in ob_body["roles"]

    # Duplicate username rejected for another user
    other_headers = {"Authorization": "Bearer tok-other"}
    await client.post("/api/v1/auth/session", headers=other_headers)
    conflict = await client.post(
        "/api/v1/onboarding/complete",
        headers=other_headers,
        json={
            "first_name": "Other",
            "last_name": "User",
            "username": "sandeep_m",
            "primary_persona": "Investor",
        },
    )
    assert conflict.status_code == 409

    # Audit logs written
    async with session_factory() as session:
        logs = (await session.execute(select(AuditLog))).scalars().all()
        actions = {log.action for log in logs}
        assert "auth.user_provisioned" in actions
        assert "onboarding.completed" in actions


async def test_profile_update_rbac_suspension_and_soft_delete(
    test_env: tuple[AsyncClient, async_sessionmaker[AsyncSession]],
) -> None:
    client, session_factory = test_env
    member_headers = {"Authorization": "Bearer tok-founder"}
    admin_headers = {"Authorization": "Bearer tok-admin"}
    suspended_headers = {"Authorization": "Bearer tok-suspended"}

    await client.post("/api/v1/auth/session", headers=member_headers)
    updated = await client.patch(
        "/api/v1/me/profile",
        headers=member_headers,
        json={"headline": "Building SprintX", "education": "BTech"},
    )
    assert updated.status_code == 200
    assert updated.json()["profile"]["headline"] == "Building SprintX"

    # Non-admin denied on admin route
    assert (await client.get("/api/v1/admin/users", headers=member_headers)).status_code == 403

    # Grant admin role in DB and verify access
    admin_session_res = await client.post("/api/v1/auth/session", headers=admin_headers)
    admin_id = admin_session_res.json()["user"]["id"]
    suspended_res = await client.post("/api/v1/auth/session", headers=suspended_headers)
    suspended_id = suspended_res.json()["user"]["id"]

    async with session_factory() as session:
        import uuid

        repo = IdentityRepository(session)
        await repo.ensure_user_role(uuid.UUID(admin_id), "admin")
        sus_user = await session.get(User, uuid.UUID(suspended_id))
        assert sus_user is not None
        sus_user.status = UserStatus.SUSPENDED
        await session.commit()

    admin_list = await client.get("/api/v1/admin/users", headers=admin_headers)
    assert admin_list.status_code == 200
    assert len(admin_list.json()) == 3

    # Suspended user blocked
    assert (await client.get("/api/v1/me", headers=suspended_headers)).status_code == 403

    # Soft delete blocks future requests
    deleted = await client.delete("/api/v1/me", headers=member_headers)
    assert deleted.status_code == 200
    assert deleted.json()["status"] == "deleted"
    assert (await client.get("/api/v1/me", headers=member_headers)).status_code == 403
