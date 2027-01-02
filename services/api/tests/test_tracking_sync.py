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


@pytest.mark.anyio
async def test_catalog_events_admin_crud_and_bookmyshow_refund_policy(
    client: AsyncClient,
) -> None:
    from datetime import UTC, datetime, timedelta

    # 1. Public catalog seeds 9 events cleanly
    cat = await client.get("/api/v1/events/catalog")
    assert cat.status_code == 200
    assert len(cat.json()["events"]) == 9

    # 2. Admin creates an event >24h from now (3 days ahead)
    future_start = (datetime.now(UTC) + timedelta(days=3)).isoformat()
    created_resp = await client.post(
        "/api/v1/admin/events",
        json={
            "title": "Cloud Infra Founders Summit",
            "starts_at": future_start,
            "venue": "T-Hub Phase 2, Hyderabad",
            "city": "Hyderabad",
            "price_inr": 500,
            "total_seats": 10,
            "booking_kind": "EVENT",
            "tags": ["Cloud", "DevOps"],
        },
    )
    assert created_resp.status_code == 201, created_resp.text
    ev_id = created_resp.json()["event"]["id"]
    assert created_resp.json()["event"]["available_seats"] == 10

    # 3. User books 2 seats -> available_seats immediately drops 10 -> 8
    tkt = await client.post(
        "/api/v1/events/tickets",
        json={
            "ticket_code": "SPX-TKT-BMS50",
            "event_id": ev_id,
            "event_title": "Cloud Infra Founders Summit",
            "qty": 2,
            "base_inr": 1000,
            "gst_inr": 180,
            "total_inr": 1180,
            "payment_method": "UPI",
        },
    )
    assert tkt.status_code == 201
    ev_after = await client.get("/api/v1/events/catalog")
    target = next(e for e in ev_after.json()["events"] if e["id"] == ev_id)
    assert target["available_seats"] == 8

    # 4. User cancels >24h ahead -> REFUND_50 (50% of base_inr = ₹500, NOT ₹1180!), seats -> 10
    cancel_50 = await client.post("/api/v1/events/tickets/SPX-TKT-BMS50/cancel")
    assert cancel_50.status_code == 200
    c50 = cancel_50.json()["ticket"]
    assert c50["status"] == "REFUND_50"
    assert c50["refund_pct"] == 50
    assert c50["refund_amount_inr"] == 500
    assert c50["cancelled_by"] == "USER"
    ev_after_c = await client.get("/api/v1/events/catalog")
    target = next(e for e in ev_after_c.json()["events"] if e["id"] == ev_id)
    assert target["available_seats"] == 10

    # 5. Admin edits event start to 6 hours from now (last minute <=24h)
    soon_start = (datetime.now(UTC) + timedelta(hours=6)).isoformat()
    patched = await client.patch(
        f"/api/v1/admin/events/{ev_id}",
        json={"starts_at": soon_start, "price_inr": 600},
    )
    assert patched.status_code == 200
    assert patched.json()["event"]["price_inr"] == 600

    # Book 1 seat & cancel <=24h -> CANCELLED, 0% / ₹0 refund, seats instantly restored!
    tkt_soon = await client.post(
        "/api/v1/events/tickets",
        json={
            "ticket_code": "SPX-TKT-BMS0",
            "event_id": ev_id,
            "event_title": "Cloud Infra Founders Summit",
            "qty": 1,
            "base_inr": 600,
            "gst_inr": 108,
            "total_inr": 708,
            "payment_method": "Card",
        },
    )
    assert tkt_soon.status_code == 201
    cancel_0 = await client.post("/api/v1/events/tickets/SPX-TKT-BMS0/cancel")
    assert cancel_0.status_code == 200
    c0 = cancel_0.json()["ticket"]
    assert c0["status"] == "CANCELLED"
    assert c0["refund_pct"] == 0
    assert c0["refund_amount_inr"] == 0
    ev_after_c0 = await client.get("/api/v1/events/catalog")
    target = next(e for e in ev_after_c0.json()["events"] if e["id"] == ev_id)
    assert target["available_seats"] == 10

    # 6. Admin cancels ENTIRE event -> 100% refund (REFUND_100) for all active VALID holders!
    tkt_admin = await client.post(
        "/api/v1/events/tickets",
        json={
            "ticket_code": "SPX-TKT-ADM100",
            "event_id": ev_id,
            "event_title": "Cloud Infra Founders Summit",
            "qty": 3,
            "base_inr": 1800,
            "gst_inr": 324,
            "total_inr": 2124,
            "payment_method": "UPI",
        },
    )
    assert tkt_admin.status_code == 201
    adm_cancel = await client.post(
        f"/api/v1/admin/events/{ev_id}/cancel",
        json={"reason": "Venue maintenance"},
    )
    assert adm_cancel.status_code == 200
    assert adm_cancel.json()["event"]["status"] == "CANCELLED"
    assert adm_cancel.json()["refunded_tickets"] == 1
    ref100 = adm_cancel.json()["tickets"][0]
    assert ref100["status"] == "REFUND_100"
    assert ref100["refund_pct"] == 100
    assert ref100["refund_amount_inr"] == 2124
    assert ref100["cancelled_by"] == "ADMIN"

    # Cannot book on a CANCELLED event
    blocked = await client.post(
        "/api/v1/events/tickets",
        json={
            "ticket_code": "SPX-TKT-BLOCKED",
            "event_id": ev_id,
            "event_title": "Cloud Infra Founders Summit",
            "qty": 1,
            "total_inr": 708,
        },
    )
    assert blocked.status_code == 409

    # 7. Universal QR Verification Page & Admin PIN Check-In + Checked-In Revenue KPI
    tkt_qr = await client.post(
        "/api/v1/events/tickets",
        json={
            "ticket_code": "SPX-TKT-QRVERIFY",
            "event_id": "ev-1",
            "event_title": "AI & Robotics Innovation @T-Hub Hyd",
            "attendee_name": "Priya Founder",
            "attendee_email": "private-secret@example.com",
            "qty": 2,
            "base_inr": 998,
            "gst_inr": 180,
            "total_inr": 1178,
            "payment_method": "UPI",
        },
    )
    assert tkt_qr.status_code == 201
    assert "/api/v1/tickets/verify/SPX-TKT-QRVERIFY" in tkt_qr.json()["ticket"]["qr_verify_url"]

    page = await client.get("/api/v1/tickets/verify/SPX-TKT-QRVERIFY")
    assert page.status_code == 200
    assert "AI &amp; Robotics Innovation @T-Hub Hyd" in page.text
    assert "Priya Founder" in page.text
    # Zero raw email PII leaked on public verification page!
    assert "private-secret@example.com" not in page.text

    bad_pin = await client.post(
        "/api/v1/tickets/verify/SPX-TKT-QRVERIFY/check-in",
        json={"passcode": "wrong-pin"},
    )
    assert bad_pin.status_code == 403

    ok_pin = await client.post(
        "/api/v1/tickets/verify/SPX-TKT-QRVERIFY/check-in",
        json={"passcode": "sprintx-admin"},
    )
    assert ok_pin.status_code == 200
    assert ok_pin.json()["ticket"]["status"] == "CHECKED_IN"

    # Double check-in rejected atomically
    dup_pin = await client.post(
        "/api/v1/tickets/verify/SPX-TKT-QRVERIFY/check-in",
        json={"passcode": "sprintx-admin"},
    )
    assert dup_pin.status_code == 409

    # Admin tracking KPIs reflect checked_in_attendees & checked_in_revenue_inr
    trk = await client.get("/api/v1/admin/tracking")
    assert trk.status_code == 200
    assert trk.json()["kpis"]["checked_in_attendees"] == 2
    assert trk.json()["kpis"]["checked_in_revenue_inr"] == 1178

    # Admin 1h reminder endpoint broadcasts cleanly
    rem = await client.post("/api/v1/admin/events/ev-1/send-reminder")
    assert rem.status_code == 200
    assert rem.json()["sent"] is True
