"""Phase 6 tests: Razorpay HMAC verification, webhook deduplication, & atomic QR check-in."""

import hashlib
import hmac
import json
from collections.abc import AsyncIterator
from datetime import UTC, datetime, timedelta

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
            "tok-org": VerifiedIdentity(provider_uid="org", email="org@sprintx.test"),
            "tok-user": VerifiedIdentity(provider_uid="usr", email="user@sprintx.test"),
        }

    async def verify_id_token(self, token: str) -> VerifiedIdentity:
        if token not in self._users:
            raise TokenVerificationError("Invalid token")
        return self._users[token]


@pytest.fixture
async def client(monkeypatch: pytest.MonkeyPatch) -> AsyncIterator[AsyncClient]:
    monkeypatch.setenv("RAZORPAY_KEY_SECRET", "test_key_secret_123")
    monkeypatch.setenv("RAZORPAY_WEBHOOK_SECRET", "test_wh_secret_456")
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


async def test_paid_booking_hmac_verify_and_atomic_qr_checkin(client: AsyncClient) -> None:
    ho = {"Authorization": "Bearer tok-org"}
    hu = {"Authorization": "Bearer tok-user"}
    await client.post("/api/v1/auth/session", headers=ho)
    await client.post("/api/v1/auth/session", headers=hu)

    starts = (datetime.now(UTC) + timedelta(days=7)).isoformat()
    ev = await client.post(
        "/api/v1/events",
        headers=ho,
        json={
            "title": "AI & Robotics Innovation @T-Hub",
            "venue": "T-Hub, Hyderabad",
            "city": "Hyderabad",
            "starts_at": starts,
            "tiers": [{"name": "Standard", "price_paise": 19250, "capacity": 50}],
        },
    )
    assert ev.status_code == 201
    event_id = ev.json()["id"]
    tier_id = ev.json()["tiers"][0]["id"]

    # Paid booking creates PENDING reservation with zero tickets before payment verification
    booking = await client.post(
        f"/api/v1/events/{event_id}/bookings",
        headers={**hu, "Idempotency-Key": "bk-key-1"},
        json={"tier_id": tier_id, "quantity": 1},
    )
    assert booking.status_code == 201
    bk = booking.json()
    assert bk["status"] == "PENDING"
    assert bk["amount_paise"] == 19250
    assert bk["tickets"] == []

    # Invalid signature rejected
    bad = await client.post(
        "/api/v1/payments/razorpay/verify",
        headers=hu,
        json={
            "booking_id": bk["id"],
            "razorpay_order_id": bk["razorpay_order_id"],
            "razorpay_payment_id": "pay_test_1",
            "razorpay_signature": "bad_sig",
        },
    )
    assert bad.status_code == 400

    # Valid HMAC signature confirms booking and issues opaque QR ticket
    msg = f"{bk['razorpay_order_id']}|pay_test_1".encode()
    valid_sig = hmac.new(b"test_key_secret_123", msg, hashlib.sha256).hexdigest()
    verified = await client.post(
        "/api/v1/payments/razorpay/verify",
        headers=hu,
        json={
            "booking_id": bk["id"],
            "razorpay_order_id": bk["razorpay_order_id"],
            "razorpay_payment_id": "pay_test_1",
            "razorpay_signature": valid_sig,
        },
    )
    assert verified.status_code == 200
    assert verified.json()["status"] == "CONFIRMED"
    qr_token = verified.json()["tickets"][0]["qr_token"]
    assert qr_token.startswith("spx_tkt_")

    # Non-organizer cannot check in ticket
    assert (
        await client.post("/api/v1/tickets/check-in", headers=hu, json={"qr_token": qr_token})
    ).status_code == 403

    # Atomic one-time check-in: first succeeds, second rejected with 409 Conflict
    c1 = await client.post("/api/v1/tickets/check-in", headers=ho, json={"qr_token": qr_token})
    assert c1.status_code == 200
    assert c1.json()["status"] == "CHECKED_IN"
    c2 = await client.post("/api/v1/tickets/check-in", headers=ho, json={"qr_token": qr_token})
    assert c2.status_code == 409

    # Refund confirmed booking
    ref = await client.post(
        f"/api/v1/bookings/{bk['id']}/refund", headers=hu, json={"reason": "Schedule conflict"}
    )
    assert ref.status_code == 200
    assert ref.json()["status"] == "REFUNDED"


async def test_webhook_deduplication(client: AsyncClient) -> None:
    raw = json.dumps({"event": "payment.captured", "payload": {}}).encode("utf-8")
    sig = hmac.new(b"test_wh_secret_456", raw, hashlib.sha256).hexdigest()
    headers = {
        "Content-Type": "application/json",
        "X-Razorpay-Signature": sig,
        "X-Razorpay-Event-Id": "evt_dedupe_001",
    }

    r1 = await client.post("/api/v1/webhooks/razorpay", content=raw, headers=headers)
    assert r1.status_code == 200
    assert r1.json()["deduplicated"] is False

    r2 = await client.post("/api/v1/webhooks/razorpay", content=raw, headers=headers)
    assert r2.status_code == 200
    assert r2.json()["deduplicated"] is True
