"""Phase 9 API routes: Cross-Platform Event Tickets, Mentor Bookings, Slot Config & Admin KPIs."""

import secrets
import uuid
from typing import Any

from fastapi import APIRouter, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import desc, select

from app.auth.dependencies import DbSessionDep
from app.core.config import get_settings
from app.models.identity import utc_now
from app.models.mentor_kyc import MentorApplication, MentorApplicationStatus
from app.models.tracking_sync import EventTicketPass, MentorBookingSync, MentorSlotConfig
from app.services.email_service import dispatch_email
from app.services.live_hub import live_hub

router = APIRouter(tags=["tracking-sync"])


def _require_local_mode() -> None:
    if get_settings().environment != "local":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Authentication required in non-local environments.",
        )


class EventTicketCreateRequest(BaseModel):
    ticket_code: str | None = Field(default=None, max_length=48)
    booking_kind: str = Field(default="EVENT", pattern="^(EVENT|COHORT)$")
    invoice_number: str | None = Field(default=None, max_length=48)
    attendee_name: str = Field(default="SprintX Guest", max_length=160)
    attendee_email: str = Field(default="", max_length=220)
    event_id: str = Field(min_length=1, max_length=64)
    event_title: str = Field(min_length=2, max_length=200)
    city: str = Field(default="Hyderabad", max_length=120)
    venue: str = Field(default="", max_length=220)
    latitude: float = Field(default=17.4348, ge=-90.0, le=90.0)
    longitude: float = Field(default=78.3845, ge=-180.0, le=180.0)
    organizer: str = Field(default="SprintX", max_length=160)
    date_line: str = Field(default="", max_length=160)
    banner_asset: str = Field(default="", max_length=240)
    qty: int = Field(default=1, ge=1, le=10)
    base_inr: int = Field(default=0, ge=0)
    discount_inr: int = Field(default=0, ge=0)
    gst_inr: int = Field(default=0, ge=0)
    total_inr: int = Field(default=0, ge=0)
    promo_code: str | None = Field(default=None, max_length=40)
    payment_method: str = Field(default="Free RSVP", max_length=80)
    order_id: str | None = Field(default=None, max_length=80)


class SendTicketInvoiceRequest(BaseModel):
    email: str | None = Field(default=None, max_length=220)
    attendee_name: str | None = Field(default=None, max_length=160)


class MentorBookingCreateSyncRequest(BaseModel):
    booking_ref: str | None = Field(default=None, max_length=48)
    mentor_id: str = Field(min_length=1, max_length=64)
    mentor_name: str = Field(min_length=2, max_length=160)
    mentor_role: str = Field(default="", max_length=160)
    mentee_name: str = Field(default="SprintX Founder", max_length=160)
    topic: str = Field(default="Strategy Session", max_length=160)
    slot_date: str = Field(min_length=4, max_length=32)
    time_label: str = Field(min_length=2, max_length=40)
    booking_type: str = Field(default="HOURLY", pattern="^(HOURLY|FULL_DAY)$")
    base_inr: int = Field(default=0, ge=0)
    discount_inr: int = Field(default=0, ge=0)
    gst_inr: int = Field(default=0, ge=0)
    amount_inr: int = Field(default=0, ge=0)
    fee_pct: int = Field(default=10, ge=0, le=50)
    promo_code: str | None = Field(default=None, max_length=40)
    payment_method: str = Field(default="UPI (One-Time)", max_length=80)
    meet_link: str = Field(default="", max_length=300)
    notion_url: str = Field(default="", max_length=300)


class MentorSlotConfigRequest(BaseModel):
    available_days: list[str] = Field(default_factory=lambda: ["Mon", "Tue", "Wed", "Thu", "Fri"])
    hourly_slots: list[str] = Field(
        default_factory=lambda: ["10:00 AM", "11:30 AM", "03:00 PM", "05:30 PM"]
    )
    full_day_enabled: bool = True


def _make_invoice_number(booking_kind: str, ticket_code: str) -> str:
    prefix = "CHT" if booking_kind == "COHORT" else "EVT"
    suffix = ticket_code.split("-")[-1][:6] if "-" in ticket_code else secrets.token_hex(3).upper()
    return f"INV-{prefix}-{utc_now().year}-{suffix}"


def _serialize_ticket(t: EventTicketPass) -> dict[str, Any]:
    return {
        "id": str(t.id),
        "ticket_code": t.ticket_code,
        "booking_kind": t.booking_kind,
        "invoice_number": t.invoice_number,
        "attendee_name": t.attendee_name,
        "attendee_email": t.attendee_email,
        "event_id": t.event_id,
        "event_title": t.event_title,
        "city": t.city,
        "venue": t.venue,
        "latitude": t.latitude,
        "longitude": t.longitude,
        "organizer": t.organizer,
        "date_line": t.date_line,
        "banner_asset": t.banner_asset,
        "qty": t.qty,
        "base_inr": t.base_inr,
        "discount_inr": t.discount_inr,
        "gst_inr": t.gst_inr,
        "total_inr": t.total_inr,
        "promo_code": t.promo_code,
        "payment_method": t.payment_method,
        "order_id": t.order_id,
        "status": t.status,
        "checked_in_at": t.checked_in_at.isoformat() if t.checked_in_at else None,
        "invoice_emailed_at": t.invoice_emailed_at.isoformat() if t.invoice_emailed_at else None,
        "created_at": t.created_at.isoformat() if t.created_at else "",
    }


async def _send_ticket_invoice_email(session: DbSessionDep, row: EventTicketPass) -> dict[str, Any]:
    target_email = (row.attendee_email or "").strip() or "guest@sprintx.dev"
    inv_no = row.invoice_number or _make_invoice_number(row.booking_kind, row.ticket_code)
    row.invoice_number = inv_no
    kind_label = "Cohort Pass" if row.booking_kind == "COHORT" else "Event Ticket"
    body = (
        f"Hi {row.attendee_name},\n\n"
        f"Your SprintX {kind_label} is confirmed!\n\n"
        f"• Title: {row.event_title}\n"
        f"• QR Pass Code: {row.ticket_code} (Zero PII inside QR)\n"
        f"• Invoice No.: {inv_no}\n"
        f"• Date & Time: {row.date_line}\n"
        f"• Venue: {row.venue} ({row.city})\n"
        f"• Seats: {row.qty}\n"
        f"• Base: ₹{row.base_inr} | Discount: -₹{row.discount_inr} | GST (18%): ₹{row.gst_inr}\n"
        f"• Total Paid (One-Time): ₹{row.total_inr} via {row.payment_method}\n\n"
        f"Open SprintX App → Events → My Tickets & Passes to display your scannable QR "
        f"or download your PDF invoice anytime.\n\n"
        "— SprintX Global Systems"
    )
    entry = await dispatch_email(
        session,
        recipient_email=target_email,
        recipient_role="USER",
        template_key="event_ticket_invoice",
        subject=f"SprintX {kind_label} & Invoice {inv_no} — {row.event_title}",
        body_preview=body,
        related_ref=row.ticket_code,
    )
    row.invoice_emailed_at = utc_now()
    row.updated_at = utc_now()
    return entry


def _serialize_booking(b: MentorBookingSync) -> dict[str, Any]:
    return {
        "id": str(b.id),
        "booking_ref": b.booking_ref,
        "mentor_id": b.mentor_id,
        "mentor_name": b.mentor_name,
        "mentor_role": b.mentor_role,
        "mentee_name": b.mentee_name,
        "topic": b.topic,
        "slot_date": b.slot_date,
        "time_label": b.time_label,
        "booking_type": b.booking_type,
        "base_inr": b.base_inr,
        "discount_inr": b.discount_inr,
        "gst_inr": b.gst_inr,
        "amount_inr": b.amount_inr,
        "fee_pct": b.fee_pct,
        "promo_code": b.promo_code,
        "payment_method": b.payment_method,
        "meet_link": b.meet_link,
        "notion_url": b.notion_url,
        "status": b.status,
        "created_at": b.created_at.isoformat() if b.created_at else "",
    }


def _serialize_slot_config(c: MentorSlotConfig) -> dict[str, Any]:
    return {
        "mentor_key": c.mentor_key,
        "available_days": c.available_days_json or [],
        "hourly_slots": c.hourly_slots_json or [],
        "full_day_enabled": c.full_day_enabled,
        "updated_at": c.updated_at.isoformat() if c.updated_at else "",
    }


# ---------------------------------------------------------------------------
# Event Tickets Sync (One-Time Only, Opaque QR)
# ---------------------------------------------------------------------------


@router.get("/events/tickets/me")
async def list_event_tickets_me(session: DbSessionDep) -> dict[str, Any]:
    _require_local_mode()
    rows = (
        await session.execute(select(EventTicketPass).order_by(desc(EventTicketPass.created_at)).limit(100))
    ).scalars().all()
    return {"tickets": [_serialize_ticket(r) for r in rows]}


@router.post("/events/tickets", status_code=status.HTTP_201_CREATED)
async def create_event_ticket(
    payload: EventTicketCreateRequest, session: DbSessionDep
) -> dict[str, Any]:
    _require_local_mode()
    code = (payload.ticket_code or f"SPX-TKT-{secrets.token_hex(4).upper()}").strip().upper()
    existing = (
        await session.execute(select(EventTicketPass).where(EventTicketPass.ticket_code == code))
    ).scalar_one_or_none()
    if existing:
        return {"ticket": _serialize_ticket(existing), "idempotent_replay": True}

    inv_no = (payload.invoice_number or "").strip() or _make_invoice_number(payload.booking_kind, code)
    row = EventTicketPass(
        ticket_code=code,
        booking_kind=payload.booking_kind,
        invoice_number=inv_no,
        attendee_name=(payload.attendee_name or "SprintX Guest").strip() or "SprintX Guest",
        attendee_email=(payload.attendee_email or "").strip(),
        event_id=payload.event_id,
        event_title=payload.event_title,
        city=payload.city,
        venue=payload.venue,
        latitude=payload.latitude,
        longitude=payload.longitude,
        organizer=payload.organizer,
        date_line=payload.date_line,
        banner_asset=payload.banner_asset,
        qty=payload.qty,
        base_inr=payload.base_inr,
        discount_inr=payload.discount_inr,
        gst_inr=payload.gst_inr,
        total_inr=payload.total_inr,
        promo_code=payload.promo_code,
        payment_method=payload.payment_method,
        order_id=payload.order_id or f"ord_{secrets.token_hex(4)}",
        status="VALID",
    )
    session.add(row)
    await session.flush()

    email_log = None
    if row.attendee_email:
        email_log = await _send_ticket_invoice_email(session, row)

    await session.commit()
    await session.refresh(row)

    data = _serialize_ticket(row)
    await live_hub.broadcast("event.ticket.updated", data)
    return {"ticket": data, "email_log": email_log}


@router.get("/events/tickets/{ticket_code}/invoice")
async def get_event_ticket_invoice(ticket_code: str, session: DbSessionDep) -> dict[str, Any]:
    _require_local_mode()
    row = (
        await session.execute(
            select(EventTicketPass).where(EventTicketPass.ticket_code == ticket_code.strip().upper())
        )
    ).scalar_one_or_none()
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Ticket not found.")
    inv_no = row.invoice_number or _make_invoice_number(row.booking_kind, row.ticket_code)
    return {
        "invoice": {
            "invoice_number": inv_no,
            "ticket_code": row.ticket_code,
            "booking_kind": row.booking_kind,
            "issued_at": row.created_at.isoformat() if row.created_at else "",
            "seller": {
                "legal_name": "SprintX Global Systems Pvt. Ltd.",
                "city": "Hyderabad, Telangana, India",
                "gstin_placeholder": "36AAECS0000A1Z5 (Preview)",
                "sac_code": "998596",
            },
            "buyer": {
                "name": row.attendee_name,
                "email": row.attendee_email,
            },
            "line_item": {
                "title": row.event_title,
                "date_line": row.date_line,
                "venue": row.venue,
                "city": row.city,
                "qty": row.qty,
                "unit_price_inr": row.base_inr // max(1, row.qty),
            },
            "totals": {
                "base_inr": row.base_inr,
                "discount_inr": row.discount_inr,
                "gst_rate_pct": 18 if row.total_inr > 0 else 0,
                "gst_inr": row.gst_inr,
                "total_inr": row.total_inr,
                "payment_method": row.payment_method,
                "order_id": row.order_id,
                "is_autopay": False,
            },
            "invoice_emailed_at": row.invoice_emailed_at.isoformat()
            if row.invoice_emailed_at
            else None,
        }
    }


@router.post("/events/tickets/{ticket_code}/send-invoice")
async def send_event_ticket_invoice(
    ticket_code: str, payload: SendTicketInvoiceRequest, session: DbSessionDep
) -> dict[str, Any]:
    _require_local_mode()
    row = (
        await session.execute(
            select(EventTicketPass).where(EventTicketPass.ticket_code == ticket_code.strip().upper())
        )
    ).scalar_one_or_none()
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Ticket not found.")
    if payload.email and payload.email.strip():
        row.attendee_email = payload.email.strip()
    if payload.attendee_name and payload.attendee_name.strip():
        row.attendee_name = payload.attendee_name.strip()
    if not row.attendee_email:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Please provide a valid email address for the invoice.",
        )

    email_log = await _send_ticket_invoice_email(session, row)
    await session.commit()
    await session.refresh(row)

    data = _serialize_ticket(row)
    await live_hub.broadcast("event.ticket.updated", data)
    return {"ticket": data, "email_log": email_log}


@router.post("/events/tickets/{ticket_code}/cancel")
async def cancel_event_ticket(ticket_code: str, session: DbSessionDep) -> dict[str, Any]:
    _require_local_mode()
    row = (
        await session.execute(
            select(EventTicketPass).where(EventTicketPass.ticket_code == ticket_code.strip().upper())
        )
    ).scalar_one_or_none()
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Ticket not found.")
    row.status = "REFUNDED" if row.total_inr > 0 else "CANCELLED"
    row.updated_at = utc_now()
    await session.commit()
    await session.refresh(row)

    data = _serialize_ticket(row)
    await live_hub.broadcast("event.ticket.updated", data)
    return {"ticket": data}


@router.post("/admin/tickets/{ticket_code}/check-in")
async def admin_check_in_ticket(ticket_code: str, session: DbSessionDep) -> dict[str, Any]:
    _require_local_mode()
    row = (
        await session.execute(
            select(EventTicketPass).where(EventTicketPass.ticket_code == ticket_code.strip().upper())
        )
    ).scalar_one_or_none()
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Ticket not found.")
    if row.status != "VALID":
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Cannot check in ticket with status {row.status}.",
        )
    row.status = "CHECKED_IN"
    row.checked_in_at = utc_now()
    row.updated_at = utc_now()
    await session.commit()
    await session.refresh(row)

    data = _serialize_ticket(row)
    await live_hub.broadcast("event.ticket.updated", data)
    return {"ticket": data}


# ---------------------------------------------------------------------------
# Mentor Bookings Sync (One-Time Only)
# ---------------------------------------------------------------------------


@router.get("/mentors/bookings/sync")
async def list_mentor_bookings_sync(session: DbSessionDep) -> dict[str, Any]:
    _require_local_mode()
    rows = (
        await session.execute(
            select(MentorBookingSync).order_by(desc(MentorBookingSync.created_at)).limit(100)
        )
    ).scalars().all()
    return {"bookings": [_serialize_booking(r) for r in rows]}


@router.post("/mentors/bookings/sync", status_code=status.HTTP_201_CREATED)
async def create_mentor_booking_sync(
    payload: MentorBookingCreateSyncRequest, session: DbSessionDep
) -> dict[str, Any]:
    _require_local_mode()
    ref = (payload.booking_ref or f"BK-{secrets.token_hex(3).upper()}").strip().upper()
    existing = (
        await session.execute(
            select(MentorBookingSync).where(MentorBookingSync.booking_ref == ref)
        )
    ).scalar_one_or_none()
    if existing:
        return {"booking": _serialize_booking(existing), "idempotent_replay": True}

    short = secrets.token_hex(3)
    row = MentorBookingSync(
        booking_ref=ref,
        mentor_id=payload.mentor_id,
        mentor_name=payload.mentor_name,
        mentor_role=payload.mentor_role,
        mentee_name=payload.mentee_name,
        topic=payload.topic,
        slot_date=payload.slot_date,
        time_label=payload.time_label,
        booking_type=payload.booking_type,
        base_inr=payload.base_inr,
        discount_inr=payload.discount_inr,
        gst_inr=payload.gst_inr,
        amount_inr=payload.amount_inr,
        fee_pct=payload.fee_pct,
        promo_code=payload.promo_code,
        payment_method=payload.payment_method,
        meet_link=payload.meet_link or f"https://meet.google.com/spx-{short}",
        notion_url=payload.notion_url or f"https://www.notion.so/spx-session-{short}",
        status="CONFIRMED",
    )
    session.add(row)
    await session.commit()
    await session.refresh(row)

    data = _serialize_booking(row)
    await live_hub.broadcast("mentor.booking.updated", data)
    return {"booking": data}


@router.post("/mentors/bookings/sync/{booking_ref}/cancel")
async def cancel_mentor_booking_sync(booking_ref: str, session: DbSessionDep) -> dict[str, Any]:
    _require_local_mode()
    row = (
        await session.execute(
            select(MentorBookingSync).where(
                MentorBookingSync.booking_ref == booking_ref.strip().upper()
            )
        )
    ).scalar_one_or_none()
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found.")
    row.status = "REFUNDED"
    row.updated_at = utc_now()
    await session.commit()
    await session.refresh(row)

    data = _serialize_booking(row)
    await live_hub.broadcast("mentor.booking.updated", data)
    await live_hub.broadcast("booking.refunded", {"booking_id": row.booking_ref})
    return {"booking": data}


# ---------------------------------------------------------------------------
# Mentor Weekly Availability Slots Config
# ---------------------------------------------------------------------------


@router.get("/mentors/{mentor_key}/slots-config")
async def get_mentor_slot_config(mentor_key: str, session: DbSessionDep) -> dict[str, Any]:
    _require_local_mode()
    row = (
        await session.execute(
            select(MentorSlotConfig).where(MentorSlotConfig.mentor_key == mentor_key.strip())
        )
    ).scalar_one_or_none()
    if not row:
        return {
            "config": {
                "mentor_key": mentor_key.strip(),
                "available_days": ["Mon", "Tue", "Wed", "Thu", "Fri"],
                "hourly_slots": ["10:00 AM", "11:30 AM", "03:00 PM", "05:30 PM"],
                "full_day_enabled": True,
            }
        }
    return {"config": _serialize_slot_config(row)}


@router.patch("/mentors/{mentor_key}/slots-config")
async def save_mentor_slot_config(
    mentor_key: str, payload: MentorSlotConfigRequest, session: DbSessionDep
) -> dict[str, Any]:
    _require_local_mode()
    key = mentor_key.strip()
    row = (
        await session.execute(select(MentorSlotConfig).where(MentorSlotConfig.mentor_key == key))
    ).scalar_one_or_none()
    if not row:
        row = MentorSlotConfig(
            mentor_key=key,
            available_days_json=payload.available_days,
            hourly_slots_json=payload.hourly_slots,
            full_day_enabled=payload.full_day_enabled,
        )
        session.add(row)
    else:
        row.available_days_json = payload.available_days
        row.hourly_slots_json = payload.hourly_slots
        row.full_day_enabled = payload.full_day_enabled
        row.updated_at = utc_now()
    await session.commit()
    await session.refresh(row)

    data = _serialize_slot_config(row)
    await live_hub.broadcast("mentor.slots.updated", data)
    return {"config": data}


# ---------------------------------------------------------------------------
# Admin Unified Live Tracking Feed (Bookings + Event Tickets + KPIs)
# ---------------------------------------------------------------------------


@router.get("/admin/tracking")
async def admin_tracking_summary(session: DbSessionDep) -> dict[str, Any]:
    _require_local_mode()
    tickets = (
        await session.execute(
            select(EventTicketPass).order_by(desc(EventTicketPass.created_at)).limit(100)
        )
    ).scalars().all()
    bookings = (
        await session.execute(
            select(MentorBookingSync).order_by(desc(MentorBookingSync.created_at)).limit(100)
        )
    ).scalars().all()
    apps = (await session.execute(select(MentorApplication))).scalars().all()

    event_rev = sum(t.total_inr for t in tickets if t.status in ("VALID", "CHECKED_IN"))
    mentor_rev = sum(b.amount_inr for b in bookings if b.status == "CONFIRMED")
    valid_tickets = sum(t.qty for t in tickets if t.status in ("VALID", "CHECKED_IN"))
    pending_kyc = sum(
        1
        for a in apps
        if a.status
        in (MentorApplicationStatus.PENDING_REVIEW.value, MentorApplicationStatus.UNDER_REVIEW.value)
    )
    return {
        "kpis": {
            "event_revenue_inr": event_rev,
            "mentor_revenue_inr": mentor_rev,
            "total_revenue_inr": event_rev + mentor_rev,
            "valid_event_tickets": valid_tickets,
            "mentor_bookings_count": sum(1 for b in bookings if b.status == "CONFIRMED"),
            "pending_kyc_count": pending_kyc,
        },
        "tickets": [_serialize_ticket(t) for t in tickets],
        "bookings": [_serialize_booking(b) for b in bookings],
    }
