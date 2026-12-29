"""Tests for Phase 6B Mentors Marketplace, Booking, Commission & Integrations."""

from collections.abc import AsyncIterator
from datetime import date, timedelta

import uuid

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
            "tok-mentor": VerifiedIdentity(provider_uid="mentor1", email="mentor@sprintx.test"),
            "tok-mentee": VerifiedIdentity(provider_uid="mentee1", email="mentee@sprintx.test"),
            "tok-admin": VerifiedIdentity(provider_uid="admin1", email="admin@sprintx.test"),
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
    app.state.test_sf = session_factory

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as ac:
        yield ac

    await engine.dispose()
    get_settings.cache_clear()


async def test_mentors_full_booking_and_commission_flow(client: AsyncClient) -> None:
    hm = {"Authorization": "Bearer tok-mentor"}
    hu = {"Authorization": "Bearer tok-mentee"}
    await client.post("/api/v1/auth/session", headers=hm)
    await client.post("/api/v1/auth/session", headers=hu)

    # 1. Mentor applies with ₹1,000/hr and ₹3,000/day (stored as integer paise)
    apply_resp = await client.post(
        "/api/v1/mentors/apply",
        headers=hm,
        json={
            "display_name": "Arjun Mehta",
            "tagline": "Seed & Series A pitch strategist",
            "company_role": "Partner · Deccan Ventures",
            "specialties": ["Pitch Deck", "Investor Talk"],
            "hourly_rate_paise": 100000,
            "daily_rate_paise": 300000,
            "city": "Hyderabad",
            "latitude": 17.4486,
            "longitude": 78.3908,
        },
    )
    assert apply_resp.status_code == 201, apply_resp.text
    mentor = apply_resp.json()
    mentor_id = mentor["id"]
    assert mentor["is_verified"] is False
    assert mentor["commission_percent"] == 10

    # 2a. Non-admin MUST be denied (strict AdminUserDep RBAC!)
    denied = await client.patch(
        f"/api/v1/admin/mentors/{mentor_id}/verify",
        headers=hm,
        json={"is_verified": True, "is_featured_famous": True},
    )
    assert denied.status_code == 403

    # 2b. Real Admin verifies and marks as Top/Featured -> commission becomes 15%
    ha = {"Authorization": "Bearer tok-admin"}
    admin_sess = await client.post("/api/v1/auth/session", headers=ha)
    admin_uid = admin_sess.json()["user"]["id"]
    async with client._transport.app.state.test_sf() as db:  # type: ignore[attr-defined]
        admin_user = await db.get(User, uuid.UUID(admin_uid))
        admin_role = (
            await db.execute(select(Role).where(Role.name == "admin"))
        ).scalar_one_or_none()
        if admin_role is None:
            admin_role = Role(name="admin", description="Admin")
            db.add(admin_role)
            await db.flush()
        db.add(UserRole(user_id=admin_user.id, role_id=admin_role.id))
        await db.commit()

    verify_resp = await client.patch(
        f"/api/v1/admin/mentors/{mentor_id}/verify",
        headers=ha,
        json={"is_verified": True, "is_featured_famous": True},
    )
    assert verify_resp.status_code == 200
    assert verify_resp.json()["is_verified"] is True
    assert verify_resp.json()["commission_percent"] == 15

    # 3. Mentor updates pricing freely via admin pricing endpoint
    price_resp = await client.patch(
        f"/api/v1/mentors/{mentor_id}/pricing",
        headers=hm,
        json={"hourly_rate_paise": 200000},
    )
    assert price_resp.status_code == 200
    assert price_resp.json()["hourly_rate_paise"] == 200000

    # 4. Mentor creates an availability slot 3 days ahead (eligible for 24h full refund)
    slot_day = (date.today() + timedelta(days=3)).isoformat()
    slots_resp = await client.post(
        "/api/v1/mentors/slots",
        headers=hm,
        json={
            "slots": [
                {
                    "slot_date": slot_day,
                    "start_time": "10:00 AM",
                    "end_time": "11:00 AM",
                    "slot_type": "HOURLY",
                }
            ]
        },
    )
    assert slots_resp.status_code == 201, slots_resp.text
    slot_id = slots_resp.json()[0]["id"]

    # 5. Mentee books slot with Idempotency-Key
    book_resp = await client.post(
        "/api/v1/mentors/bookings",
        headers={**hu, "Idempotency-Key": "idem-mentor-test-001"},
        json={
            "mentor_profile_id": mentor_id,
            "slot_id": slot_id,
            "booking_type": "HOURLY",
            "topic": "Pitch Deck Review",
            "remind_one_hour_before": True,
        },
    )
    assert book_resp.status_code == 201, book_resp.text
    booking = book_resp.json()
    assert booking["amount_paise"] == 200000
    assert booking["platform_fee_percent"] == 15
    assert booking["platform_fee_paise"] == 30000
    assert booking["mentor_payout_paise"] == 170000
    booking_id = booking["id"]

    # 6. Verify payment -> CONFIRMED + preview Meet & Notion links
    pay_resp = await client.post(
        f"/api/v1/mentors/bookings/{booking_id}/verify",
        headers=hu,
        json={},
    )
    assert pay_resp.status_code == 200
    confirmed = pay_resp.json()
    assert confirmed["status"] == "CONFIRMED"
    assert confirmed["meet_link"] and "preview-" in confirmed["meet_link"]
    assert confirmed["notion_page_url"] and "preview-session-" in confirmed["notion_page_url"]

    # 7. Cancel >24h before slot -> FULL_REFUND_INITIATED + slot released
    cancel_resp = await client.post(
        f"/api/v1/mentors/bookings/{booking_id}/cancel",
        headers=hu,
    )
    assert cancel_resp.status_code == 200
    cancelled = cancel_resp.json()
    assert cancelled["status"] == "REFUNDED"
    assert cancelled["refund_status"] == "FULL_REFUND_INITIATED"
    assert cancelled["refund_amount_paise"] == 200000

    # Slot is OPEN again
    recheck_slots = await client.get(
        f"/api/v1/mentors/{mentor_id}/slots?date={slot_day}&type=HOURLY",
        headers=hu,
    )
    assert recheck_slots.status_code == 200
    assert recheck_slots.json()[0]["status"] == "OPEN"


async def test_integrations_preview_connect_and_disconnect(client: AsyncClient) -> None:
    hu = {"Authorization": "Bearer tok-mentee"}
    await client.post("/api/v1/auth/session", headers=hu)

    list_resp = await client.get("/api/v1/integrations", headers=hu)
    assert list_resp.status_code == 200
    assert len(list_resp.json()) == 3

    conn_resp = await client.post(
        "/api/v1/integrations/notion/connect",
        headers=hu,
        json={"account_label": "SprintX Demo Workspace"},
    )
    assert conn_resp.status_code == 200
    assert conn_resp.json()["status"] == "CONNECTED"
    assert conn_resp.json()["is_preview_mode"] is True

    sync_resp = await client.post("/api/v1/integrations/notion/sync", headers=hu)
    assert sync_resp.status_code == 200

    del_resp = await client.delete("/api/v1/integrations/notion", headers=hu)
    assert del_resp.status_code == 200
    assert del_resp.json()["status"] == "NOT_CONNECTED"
