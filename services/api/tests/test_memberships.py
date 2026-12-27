"""Phase 7 tests: Membership plans, INR promo calculation, GST, checkout, badges & Admin RBAC."""

from collections.abc import AsyncIterator
from datetime import datetime

import pytest
from httpx import ASGITransport, AsyncClient
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.auth.verifier import TokenVerificationError, get_token_verifier
from app.core.config import get_settings
from app.db.base import Base
from app.db.session import get_db_session
from app.main import create_app
from app.models.admin_ops import DiscountKind, OfferDiscount, OfferScope
from app.models.identity import Role, User, UserRole
from app.schemas.identity import VerifiedIdentity


class FakeVerifier:
    def __init__(self) -> None:
        self._users = {
            "tok-admin": VerifiedIdentity(provider_uid="adm1", email="admin@sprintx.test"),
            "tok-user": VerifiedIdentity(provider_uid="usr1", email="founder@sprintx.test"),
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

    async def override_db() -> AsyncIterator[AsyncSession]:
        async with session_factory() as s:
            yield s

    app.dependency_overrides[get_db_session] = override_db
    app.dependency_overrides[get_token_verifier] = FakeVerifier

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        yield client, session_factory

    await engine.dispose()


@pytest.mark.asyncio
async def test_public_plans_auto_seed_three_tiers(
    setup_env: tuple[AsyncClient, async_sessionmaker[AsyncSession]],
) -> None:
    client, _ = setup_env
    resp = await client.get("/api/v1/memberships/plans")
    assert resp.status_code == 200
    plans = resp.json()
    assert [p["code"] for p in plans] == ["free", "pro", "scale"]
    assert plans[1]["price_monthly_inr"] == 299
    assert plans[1]["price_yearly_inr"] == 2499
    assert plans[2]["price_monthly_inr"] == 799


@pytest.mark.asyncio
async def test_membership_promo_gst_checkout_and_cancel(
    setup_env: tuple[AsyncClient, async_sessionmaker[AsyncSession]],
) -> None:
    client, session_factory = setup_env
    async with session_factory() as session:
        session.add(
            OfferDiscount(
                title="Launch 20% Off",
                promo_code="LAUNCH20",
                scope=OfferScope.MEMBERSHIP,
                discount_kind=DiscountKind.PERCENT,
                value=20,
                is_active=True,
            )
        )
        await session.commit()

    headers = {"Authorization": "Bearer tok-user"}
    await client.post("/api/v1/auth/session", headers=headers)

    # 1) Preview price with valid MEMBERSHIP promo
    preview = await client.post(
        "/api/v1/me/membership/preview-price",
        headers=headers,
        json={"plan_code": "pro", "billing_cycle": "MONTHLY", "promo_code": "launch20"},
    )
    assert preview.status_code == 200
    q = preview.json()
    assert q["base_amount_inr"] == 299
    assert q["discount_inr"] == 60
    assert q["subtotal_inr"] == 239
    assert q["gst_inr"] == 43
    assert q["total_inr"] == 282
    assert q["promo_code_applied"] == "LAUNCH20"

    # 2) Checkout activates plan + invoice + badge
    checkout = await client.post(
        "/api/v1/me/membership/checkout",
        headers=headers,
        json={
            "plan_code": "pro",
            "billing_cycle": "MONTHLY",
            "promo_code": "LAUNCH20",
            "payment_method": "UPI",
        },
    )
    assert checkout.status_code == 201
    c = checkout.json()
    assert c["status"] == "activated"
    assert c["invoice"]["total_inr"] == 282
    assert c["invoice"]["invoice_number"].startswith(f"SX-{datetime.now().year}-")

    # 3) Get my membership shows Pro, 1 invoice & Pro badge
    me = await client.get("/api/v1/me/membership", headers=headers)
    assert me.status_code == 200
    data = me.json()
    assert data["plan"]["code"] == "pro"
    assert len(data["invoices"]) == 1
    assert any(b["badge_code"] == "plan_pro" for b in data["badges"])

    # 4) Cancel disables auto-renew
    cancel = await client.post("/api/v1/me/membership/cancel", headers=headers)
    assert cancel.status_code == 200
    assert cancel.json()["status"] == "auto_renew_disabled"


@pytest.mark.asyncio
async def test_admin_rbac_and_plan_update(
    setup_env: tuple[AsyncClient, async_sessionmaker[AsyncSession]],
) -> None:
    client, session_factory = setup_env

    import uuid

    hu = {"Authorization": "Bearer tok-user"}
    ha = {"Authorization": "Bearer tok-admin"}
    await client.post("/api/v1/auth/session", headers=hu)
    admin_sess = await client.post("/api/v1/auth/session", headers=ha)
    admin_user_id = admin_sess.json().get("user", admin_sess.json())["id"]

    # Ensure regular user gets 403 on admin endpoints
    user_try = await client.get("/api/v1/admin/memberships/plans", headers=hu)
    assert user_try.status_code == 403

    # Grant admin role in DB
    async with session_factory() as session:
        role = (await session.execute(select(Role).where(Role.name == "admin"))).scalar_one_or_none()
        if role is None:
            role = Role(name="admin", description="Admin")
            session.add(role)
            await session.flush()
        admin_user = await session.get(User, uuid.UUID(admin_user_id))
        assert admin_user is not None
        session.add(UserRole(user_id=admin_user.id, role_id=role.id))
        await session.commit()

    admin_headers = ha
    plans_resp = await client.get("/api/v1/admin/memberships/plans", headers=admin_headers)
    assert plans_resp.status_code == 200
    pro = next(p for p in plans_resp.json() if p["code"] == "pro")

    upd = await client.patch(
        f"/api/v1/admin/memberships/plans/{pro['id']}",
        headers=admin_headers,
        json={"price_monthly_inr": 349},
    )
    assert upd.status_code == 200
    assert upd.json()["plan"]["price_monthly_inr"] == 349

    subs = await client.get("/api/v1/admin/memberships/subscribers", headers=admin_headers)
    assert subs.status_code == 200
    assert "mrr_inr" in subs.json()
