"""Phase 4 integration tests for durable chat, idempotency, receipts, outbox, & notifications."""

from collections.abc import AsyncIterator

import pytest
from httpx import ASGITransport, AsyncClient
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.auth.verifier import TokenVerificationError, get_token_verifier
from app.db.base import Base
from app.db.session import get_db_session
from app.main import create_app
from app.models.comm import OutboxEvent
from app.schemas.identity import VerifiedIdentity


class FakeVerifier:
    def __init__(self) -> None:
        self._users = {
            "tok-a": VerifiedIdentity(provider_uid="u-a", email="a@sprintx.test"),
            "tok-b": VerifiedIdentity(provider_uid="u-b", email="b@sprintx.test"),
            "tok-c": VerifiedIdentity(provider_uid="u-c", email="c@sprintx.test"),
        }

    async def verify_id_token(self, token: str) -> VerifiedIdentity:
        if token not in self._users:
            raise TokenVerificationError("Invalid token")
        return self._users[token]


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

    verifier = FakeVerifier()
    app.dependency_overrides[get_db_session] = _override_db
    app.dependency_overrides[get_token_verifier] = lambda: verifier

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        yield client, session_factory
    await engine.dispose()


async def test_chat_membership_idempotency_receipts_and_outbox(
    test_env: tuple[AsyncClient, async_sessionmaker[AsyncSession]],
) -> None:
    client, session_factory = test_env
    ha = {"Authorization": "Bearer tok-a"}
    hb = {"Authorization": "Bearer tok-b"}
    hc = {"Authorization": "Bearer tok-c"}

    await client.post("/api/v1/auth/session", headers=ha)
    b_id = (await client.post("/api/v1/auth/session", headers=hb)).json()["user"]["id"]
    await client.post("/api/v1/auth/session", headers=hc)

    conv = await client.post("/api/v1/conversations", headers=ha, json={"member_user_ids": [b_id]})
    assert conv.status_code == 201
    conv_id = conv.json()["id"]

    # Non-member C cannot read or send
    assert (
        await client.get(f"/api/v1/conversations/{conv_id}/messages", headers=hc)
    ).status_code == 403
    assert (
        await client.post(
            f"/api/v1/conversations/{conv_id}/messages", headers=hc, json={"body": "intrude"}
        )
    ).status_code == 403

    # Idempotent send with client_message_id
    m1 = await client.post(
        f"/api/v1/conversations/{conv_id}/messages",
        headers=ha,
        json={"body": "Hey Bob, let's collaborate!", "client_message_id": "cm-1"},
    )
    m2 = await client.post(
        f"/api/v1/conversations/{conv_id}/messages",
        headers=ha,
        json={"body": "Hey Bob, let's collaborate!", "client_message_id": "cm-1"},
    )
    assert m1.status_code == 201
    assert m1.json()["id"] == m2.json()["id"]

    # Outbox event committed once
    async with session_factory() as session:
        events = (await session.execute(select(OutboxEvent))).scalars().all()
        assert len(events) == 1
        assert events[0].event_type == "chat.message.persisted"

    # Bob marks message READ
    rec = await client.post(
        f"/api/v1/messages/{m1.json()['id']}/receipt", headers=hb, json={"status": "READ"}
    )
    assert rec.status_code == 200
    assert rec.json()["status"] == "READ"

    # Bob sees reply notification & can mark read + archive; C cannot touch it
    notifs = await client.get("/api/v1/notifications?tab=replies", headers=hb)
    assert len(notifs.json()) == 1
    nid = notifs.json()[0]["id"]
    assert (await client.post(f"/api/v1/notifications/{nid}/read", headers=hc)).status_code == 403
    assert (
        await client.post(f"/api/v1/notifications/{nid}/read", headers=hb)
    ).json()["is_read"] is True
    assert (
        await client.post(f"/api/v1/notifications/{nid}/archive", headers=hb)
    ).json()["archived"] is True
    assert (await client.get("/api/v1/notifications", headers=hb)).json() == []

    # Device token registration
    tok = await client.post(
        "/api/v1/devices/token",
        headers=hb,
        json={"platform": "android", "token": "fcm_sample_token_123456"},
    )
    assert tok.status_code == 200
    assert tok.json()["registered"] is True
