"""Tests for strict Admin RBAC and live WebSocket broadcast relay."""

from collections.abc import AsyncIterator

import pytest
from httpx import ASGITransport, AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.auth.verifier import TokenVerificationError, get_token_verifier
from app.core.config import get_settings
from app.db.base import Base
from app.db.session import get_db_session
from app.main import create_app
from app.schemas.identity import VerifiedIdentity


class FakeVerifier:
    def __init__(self) -> None:
        self._users = {
            "tok-user": VerifiedIdentity(provider_uid="u1", email="founder@sprintx.test"),
        }

    async def verify_id_token(self, token: str) -> VerifiedIdentity:
        if token not in self._users:
            raise TokenVerificationError("Invalid token")
        return self._users[token]


@pytest.fixture
async def client() -> AsyncIterator[AsyncClient]:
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
        yield ac

    await engine.dispose()
    get_settings.cache_clear()


async def test_non_admin_user_blocked_from_admin_routes(client: AsyncClient) -> None:
    headers = {"Authorization": "Bearer tok-user"}
    await client.post("/api/v1/auth/session", headers=headers)

    overview = await client.get("/api/v1/admin/overview", headers=headers)
    assert overview.status_code == 403

    settings = await client.patch(
        "/api/v1/admin/settings",
        headers=headers,
        json={"pilot_max_bookings_per_user_day": 5},
    )
    assert settings.status_code == 403


async def test_local_sync_endpoint_respects_environment(
    client: AsyncClient, monkeypatch: pytest.MonkeyPatch
) -> None:
    resp = await client.post(
        "/api/v1/admin/local-sync",
        json={"event_type": "mentor.updated", "payload": {"id": "m1", "hourly": 1800}},
    )
    assert resp.status_code == 200
    assert resp.json()["status"] == "broadcasted"

    monkeypatch.setenv("ENVIRONMENT", "production")
    get_settings.cache_clear()
    prod_resp = await client.post(
        "/api/v1/admin/local-sync",
        json={"event_type": "mentor.updated", "payload": {"id": "m1"}},
    )
    assert prod_resp.status_code == 404
