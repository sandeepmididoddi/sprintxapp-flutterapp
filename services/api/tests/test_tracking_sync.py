"""Phase 9 tests: Event Ticket Sync, Check-In, Cancel/Refund, Mentor Bookings, Slots & Strict One-Time Guard."""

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
async def test_tracking_sync_tickets_bookings_slots_and_kpis(client: AsyncClient) -> None:
    # 1. Create Event QR Ticket (with attendee email -> auto invoice + outbox email!)
    tkt = await client.post(
        "/api/v1/events/tickets",
        json={
            "ticket_code": "SPX-TKT-TEST0001",
            "booking_kind": "COHORT",
            "attendee_name": "Sandeep Mididoddi",
            "attendee_email": "sandeep@sprintx.dev",
            "event_id": "ev-1",
            "event_title": "AI & Robotics Innovation @T-Hub Hyd",
            "city": "Hyderabad",
            "venue": "T-Hub",
            "latitude": 17.4348,
            "longitude": 78.3845,
            "qty": 2,
            "base_inr": 998,
            "discount_inr": 150,
            "gst_inr": 153,
            "total_inr": 1001,
            "promo_code": "DEMO15",
            "payment_method": "UPI (GPAY · One-Time)",
        },
    )
    assert tkt.status_code == 201, tkt.text
    created = tkt.json()["ticket"]
    assert created["status"] == "VALID"
    assert created["booking_kind"] == "COHORT"
    assert created["invoice_number"].startswith("INV-CHT-")
    assert created["invoice_emailed_at"] is not None
    assert tkt.json()["email_log"]["template_key"] == "event_ticket_invoice"

    # Fetch structured GST invoice JSON
    inv = await client.get("/api/v1/events/tickets/SPX-TKT-TEST0001/invoice")
    assert inv.status_code == 200
    assert inv.json()["invoice"]["totals"]["is_autopay"] is False
    assert inv.json()["invoice"]["buyer"]["email"] == "sandeep@sprintx.dev"

    # Resend invoice email to updated address
    resend = await client.post(
        "/api/v1/events/tickets/SPX-TKT-TEST0001/send-invoice",
        json={"email": "billing@sprintx.dev"},
    )
    assert resend.status_code == 200
    assert resend.json()["ticket"]["attendee_email"] == "billing@sprintx.dev"

    # Idempotent replay
    replay = await client.post(
        "/api/v1/events/tickets",
        json={
            "ticket_code": "SPX-TKT-TEST0001",
            "event_id": "ev-1",
            "event_title": "AI & Robotics Innovation @T-Hub Hyd",
            "qty": 2,
            "total_inr": 1001,
        },
    )
    assert replay.status_code == 200 or replay.status_code == 201
    assert replay.json().get("idempotent_replay") is True

    # 2. Admin QR Check-In
    checkin = await client.post("/api/v1/admin/tickets/SPX-TKT-TEST0001/check-in")
    assert checkin.status_code == 200
    assert checkin.json()["ticket"]["status"] == "CHECKED_IN"

    # 3. Mentor Booking Sync
    bk = await client.post(
        "/api/v1/mentors/bookings/sync",
        json={
            "booking_ref": "BK-TEST01",
            "mentor_id": "m1",
            "mentor_name": "Arjun Mehta",
            "topic": "Pitch Deck Review",
            "slot_date": "2026-12-30",
            "time_label": "10:30 AM",
            "booking_type": "HOURLY",
            "amount_inr": 1770,
            "fee_pct": 15,
        },
    )
    assert bk.status_code == 201, bk.text

    # 4. Mentor Weekly Availability Slot Config
    slots = await client.patch(
        "/api/v1/mentors/m1/slots-config",
        json={
            "available_days": ["Mon", "Wed", "Fri"],
            "hourly_slots": ["10:00 AM", "04:00 PM"],
            "full_day_enabled": True,
        },
    )
    assert slots.status_code == 200
    assert slots.json()["config"]["available_days"] == ["Mon", "Wed", "Fri"]

    # 5. Admin Tracking Summary KPIs
    summary = await client.get("/api/v1/admin/tracking")
    assert summary.status_code == 200
    kpis = summary.json()["kpis"]
    assert kpis["event_revenue_inr"] == 1001
    assert kpis["mentor_revenue_inr"] == 1770
    assert kpis["valid_event_tickets"] == 2
    assert kpis["mentor_bookings_count"] == 1

    # 6. Cancel/Refund Mentor Booking -> updates KPI live
    refund = await client.post("/api/v1/mentors/bookings/sync/BK-TEST01/cancel")
    assert refund.status_code == 200
    assert refund.json()["booking"]["status"] == "REFUNDED"
    summary2 = await client.get("/api/v1/admin/tracking")
    assert summary2.json()["kpis"]["mentor_bookings_count"] == 0
