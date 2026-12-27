"""Phase 7B tests: AutoPay mandates, idempotent order creation, webhook dedupe & cancel."""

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
    async def verify_id_token(self, token: str) -> VerifiedIdentity:
        if token != "tok-user":
            raise TokenVerificationError("Invalid")
        return VerifiedIdentity(provider_uid="usr-ap", email="autopay@sprintx.test")


@pytest.fixture
async def setup_env() -> AsyncIterator[AsyncClient]:
    get_settings.cache_clear()
    engine = create_async_engine("sqlite+aiosqlite:///:memory:", future=True)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    sf = async_sessionmaker(bind=engine, class_=AsyncSession, expire_on_commit=False)
    app = create_app()

    async def override_db() -> AsyncIterator[AsyncSession]:
        async with sf() as s:
            yield s

    app.dependency_overrides[get_db_session] = override_db
    app.dependency_overrides[get_token_verifier] = FakeVerifier

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as ac:
        yield ac

    await engine.dispose()


@pytest.mark.asyncio
async def test_autopay_idempotency_webhook_dedupe_and_cancel(setup_env: AsyncClient) -> None:
    client = setup_env
    h = {"Authorization": "Bearer tok-user", "X-Idempotency-Key": "idem-key-123"}
    await client.post("/api/v1/auth/session", headers={"Authorization": "Bearer tok-user"})

    payload = {
        "purpose": "MEMBERSHIP",
        "reference_code": "pro",
        "base_amount_inr": 299,
        "discount_inr": 0,
        "is_autopay": True,
        "rail": "UPI_AUTOPAY",
        "app_or_brand": "GPAY",
        "frequency": "MONTHLY",
        "simulate_outcome": "PENDING",
    }
    first = await client.post("/api/v1/payments/orders", headers=h, json=payload)
    assert first.status_code == 201
    o = first.json()
    assert o["idempotent_replay"] is False
    assert o["status"] == "PENDING"
    assert o["mandate"]["status"] == "PENDING"
    assert o["total_inr"] == 353

    # Retry with same X-Idempotency-Key returns same order — NO duplicate debit!
    replay = await client.post("/api/v1/payments/orders", headers=h, json=payload)
    assert replay.status_code == 201
    assert replay.json()["idempotent_replay"] is True
    assert replay.json()["order_id"] == o["order_id"]

    # Webhook resolves PENDING -> COMPLETED and activates AutoPay mandate
    wh_body = {
        "event_id": "evt_unique_001",
        "event_type": "payment.captured",
        "order_id": o["order_id"],
        "status": "COMPLETED",
    }
    wh1 = await client.post("/api/v1/payments/webhooks/preview", json=wh_body)
    assert wh1.json()["status"] == "processed"
    wh2 = await client.post("/api/v1/payments/webhooks/preview", json=wh_body)
    assert wh2.json()["status"] == "duplicate_ignored"

    check = await client.get(
        f"/api/v1/payments/orders/{o['order_id']}",
        headers={"Authorization": "Bearer tok-user"},
    )
    assert check.json()["status"] == "COMPLETED"
    assert check.json()["mandate"]["status"] == "ACTIVE"

    # Cancel mandate cleanly
    cancel = await client.post(
        f"/api/v1/payments/mandates/{o['mandate']['id']}/cancel",
        headers={"Authorization": "Bearer tok-user"},
    )
    assert cancel.json()["status"] == "CANCELLED"
