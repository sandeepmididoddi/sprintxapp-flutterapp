"""Phase 10 tests: RBI-Compliant Tokenized Payment Methods, PAN/CVV Rejection & Audit Trail."""

from collections.abc import AsyncIterator

import pytest
from httpx import ASGITransport, AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.core.config import get_settings
from app.db.base import Base
from app.db.session import get_db_session
from app.main import create_app


@pytest.fixture
async def client() -> AsyncIterator[AsyncClient]:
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
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as c:
        yield c
    await engine.dispose()


@pytest.mark.anyio
async def test_rbi_rejects_raw_pan_and_cvv_and_enforces_consent(client: AsyncClient) -> None:
    # 1. Raw card number MUST be rejected (400)
    r1 = await client.post(
        "/api/v1/payments/methods",
        json={"card_number": "4242424242424242", "cvv": "123", "network_brand": "VISA"},
    )
    assert r1.status_code == 400
    assert "RBI CoFT violation" in r1.text

    # 2. Missing explicit consent MUST be rejected (400)
    r2 = await client.post(
        "/api/v1/payments/methods",
        json={
            "method_type": "CARD",
            "network_brand": "VISA",
            "last4": "7258",
            "expiry_month": 1,
            "expiry_year": 2032,
            "rbi_consent": False,
        },
    )
    assert r2.status_code == 400

    # 3. Valid tokenized card succeeds & becomes default
    ok = await client.post(
        "/api/v1/payments/methods",
        json={
            "method_type": "CARD",
            "network_brand": "VISA",
            "card_type": "DEBIT",
            "last4": "7258",
            "holder_name": "Sandeep Mididoddi",
            "expiry_month": 1,
            "expiry_year": 2032,
            "rbi_consent": True,
        },
    )
    assert ok.status_code == 201, ok.text
    m1 = ok.json()["method"]
    assert m1["masked_identifier"] == "**** 7258"
    assert m1["is_default"] is True
    assert "card_number" not in m1 and "cvv" not in m1

    # 4. Add second card & switch default + edit label
    ok2 = await client.post(
        "/api/v1/payments/methods",
        json={
            "method_type": "CARD",
            "network_brand": "AMEX",
            "card_type": "CREDIT",
            "last4": "7865",
            "holder_name": "Work Card",
            "expiry_month": 8,
            "expiry_year": 2029,
            "rbi_consent": True,
        },
    )
    m2_id = ok2.json()["method"]["id"]
    sw = await client.post(f"/api/v1/payments/methods/{m2_id}/default")
    assert sw.status_code == 200
    assert sw.json()["method"]["is_default"] is True

    ed = await client.patch(f"/api/v1/payments/methods/{m2_id}", json={"holder_name": "Company Amex"})
    assert ed.status_code == 200
    assert ed.json()["method"]["holder_name"] == "Company Amex"

    # 5. Update billing country & currency
    bp = await client.put(
        "/api/v1/payments/billing-profile",
        json={"country_code": "PH", "country_name": "Philippines", "currency_code": "PHP"},
    )
    assert bp.status_code == 200
    assert bp.json()["billing_profile"]["country_name"] == "Philippines"

    # 6. Delete/Revoke token -> audit log tracks all actions & admin summary is zero-PAN
    dl = await client.delete(f"/api/v1/payments/methods/{m2_id}")
    assert dl.status_code == 200
    assert dl.json()["status"] == "REVOKED"

    summary = await client.get("/api/v1/admin/payment-methods/summary")
    assert summary.status_code == 200
    assert summary.json()["active_tokens"] == 1
    assert summary.json()["revoked_tokens"] == 1
    assert len(summary.json()["recent_audit"]) >= 4
