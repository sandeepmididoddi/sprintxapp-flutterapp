"""Tests for Phase 6C Admin Operations: Offers (2 scopes), Policies & 90-day hidden snapshots."""

from collections.abc import AsyncIterator

import pytest
from httpx import ASGITransport, AsyncClient
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.auth.verifier import TokenVerificationError, get_token_verifier
from app.core.config import get_settings
from app.db.base import Base
from app.db.session import get_db_session
from app.main import create_app
from app.models.identity import Role, User, UserRole
from app.schemas.identity import VerifiedIdentity


class FakeVerifier:
    def __init__(self) -> None:
        self._users = {
            "tok-admin": VerifiedIdentity(provider_uid="adm1", email="admin@sprintx.test"),
            "tok-user": VerifiedIdentity(provider_uid="usr1", email="abuser@sprintx.test"),
        }

    async def verify_id_token(self, token: str) -> VerifiedIdentity:
        if token not in self._users:
            raise TokenVerificationError("Invalid token")
        return self._users[token]


@pytest.fixture
async def setup_env() -> AsyncIterator[tuple[AsyncClient, async_sessionmaker[AsyncSession]]]:
    get_settings.cache_clear()
    engine = create_async_engine("sqlite+aiosqlite:///:memory:", future=True)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    session_factory = async_sessionmaker(bind=engine, class_=AsyncSession, expire_on_commit=False)

    app = create_app()

    async def _override_db() -> AsyncIterator[AsyncSession]:
        async with session_factory() as session:
            yield session

    verifier = FakeVerifier()
    app.dependency_overrides[get_db_session] = _override_db
    app.dependency_overrides[get_token_verifier] = lambda: verifier

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as ac:
        yield ac, session_factory

    await engine.dispose()
    get_settings.cache_clear()


async def test_offers_policies_and_moderation_90_day_snapshot(
    setup_env: tuple[AsyncClient, async_sessionmaker[AsyncSession]],
) -> None:
    client, sf = setup_env
    ha = {"Authorization": "Bearer tok-admin"}
    hu = {"Authorization": "Bearer tok-user"}
    admin_sess = await client.post("/api/v1/auth/session", headers=ha)
    admin_data = admin_sess.json()
    admin_user_id = admin_data.get("user", admin_data)["id"]
    user_sess = await client.post("/api/v1/auth/session", headers=hu)
    user_data = user_sess.json()
    target_user_id = user_data.get("user", user_data)["id"]

    # Non-admin blocked
    blocked = await client.get("/api/v1/admin/ops/offers", headers=hu)
    assert blocked.status_code == 403

    # Grant admin role in DB
    import uuid

    async with sf() as db:
        admin_user = await db.get(User, uuid.UUID(admin_user_id))
        assert admin_user is not None
        admin_role = (
            await db.execute(select(Role).where(Role.name == "admin"))
        ).scalar_one_or_none()
        if admin_role is None:
            admin_role = Role(name="admin", description="Admin")
            db.add(admin_role)
            await db.flush()
        db.add(UserRole(user_id=admin_user.id, role_id=admin_role.id))
        await db.commit()

    # 1. Create MEMBERSHIP offer (full admin control)
    o1 = await client.post(
        "/api/v1/admin/ops/offers",
        headers=ha,
        json={
            "title": "New Year Membership Pass",
            "promo_code": "NYMEM25",
            "scope": "MEMBERSHIP",
            "discount_kind": "PERCENT",
            "value": 25,
        },
    )
    assert o1.status_code == 201, o1.text
    assert o1.json()["scope"] == "MEMBERSHIP"

    # 2. Create combined MENTORS_EVENTS_OTHER offer
    o2 = await client.post(
        "/api/v1/admin/ops/offers",
        headers=ha,
        json={
            "title": "Festive Mentor & Event Bundle",
            "promo_code": "FEST200",
            "scope": "MENTORS_EVENTS_OTHER",
            "discount_kind": "FLAT_PAISE",
            "value": 20000,
        },
    )
    assert o2.status_code == 201, o2.text
    assert o2.json()["scope"] == "MENTORS_EVENTS_OTHER"

    # 3. Upsert Privacy Policy
    pol = await client.put(
        "/api/v1/admin/ops/policies/privacy_policy",
        headers=ha,
        json={
            "title": "SprintX Privacy Policy",
            "content": "SprintX protects all user data with least-privilege encryption.",
            "version": "1.2",
        },
    )
    assert pol.status_code == 200

    # 4. Suspend user -> hidden 90-day immutable snapshot saved
    mod = await client.post(
        "/api/v1/admin/ops/moderation",
        headers=ha,
        json={
            "target_user_id": target_user_id,
            "action": "SUSPEND",
            "reason": "Reported abusive behavior in thread",
            "report_ref": "RPT-2026-09",
            "suspend_days": 30,
        },
    )
    assert mod.status_code == 200, mod.text
    assert mod.json()["retention_days"] == 90

    snaps = await client.get("/api/v1/admin/ops/moderation/snapshots", headers=ha)
    assert snaps.status_code == 200
    assert len(snaps.json()) == 1
    assert snaps.json()[0]["user_id"] == target_user_id
