"""Phase 9 API routes: Cross-Platform Event Tickets, Mentor Bookings, Slot Config & Admin KPIs."""

import html as html_lib
import secrets
from datetime import datetime, timedelta, timezone
from typing import Any

from fastapi import APIRouter, HTTPException, Query, status
from fastapi.responses import HTMLResponse
from pydantic import BaseModel, Field
from sqlalchemy import asc, desc, func, select

from app.auth.dependencies import DbSessionDep
from app.core.config import get_settings
from app.models.identity import utc_now
from app.models.mentor_kyc import MentorApplication, MentorApplicationStatus
from app.models.tracking_sync import (
    CatalogEvent,
    EventTicketPass,
    MentorBookingSync,
    MentorSlotConfig,
)
from app.services.email_service import dispatch_email
from app.services.live_hub import live_hub

router = APIRouter(tags=["tracking-sync"])

IST = timezone(timedelta(hours=5, minutes=30))


def _ensure_utc(dt: datetime | None) -> datetime | None:
    if dt is None:
        return None
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def _format_date_line(starts_at: datetime, ends_at: datetime | None = None) -> str:
    local_start = _ensure_utc(starts_at).astimezone(IST)
    day_part = f"{local_start.day} {local_start.strftime('%B, %Y')}"
    start_time = local_start.strftime("%I:%M %p").lstrip("0")
    if ends_at is not None:
        local_end = _ensure_utc(ends_at).astimezone(IST)
        end_time = local_end.strftime("%I:%M %p").lstrip("0")
        return f"{day_part} · {start_time} – {end_time}"
    return f"{day_part} · {start_time}"


def _ist(y: int, m: int, d: int, hh: int, mm: int = 0) -> datetime:
    return datetime(y, m, d, hh, mm, tzinfo=IST).astimezone(timezone.utc)


# Idempotent 2027 seed catalog — inserted ONLY when catalog_events is empty.
_SEED_CATALOG_EVENTS: list[dict[str, Any]] = [
    {
        "id": "ev-1",
        "title": "AI & Robotics Innovation @T-Hub Hyd",
        "starts_at": _ist(2027, 1, 16, 16, 0),
        "ends_at": _ist(2027, 1, 16, 21, 0),
        "venue": "T-Hub Amphi Theater, Hyderabad",
        "city": "Hyderabad",
        "latitude": 17.4348,
        "longitude": 78.3845,
        "organizer": "T-Hub",
        "organizer_role": "Verified Innovation Hub",
        "price_inr": 499,
        "about": (
            "Join founders, robotics builders, and deep-tech investors for live autonomous "
            "demos, hardware showcases, and founder pitch clinics at T-Hub Phase 2."
        ),
        "banner_asset": "assets/images/event_ai_robotics.jpg",
        "total_seats": 120,
        "available_seats": 38,
        "attendee_count": 82,
        "tags_json": ["AI / Robotics", "Live Demo", "Networking"],
        "accent_hex": "#7C3AED",
        "booking_kind": "EVENT",
    },
    {
        "id": "ev-2",
        "title": "Healthcare & DeepTech Founders Meet",
        "starts_at": _ist(2027, 1, 30, 10, 0),
        "ends_at": _ist(2027, 1, 30, 14, 0),
        "venue": "Bengaluru Innovation Center",
        "city": "Bengaluru",
        "latitude": 12.9716,
        "longitude": 77.5946,
        "organizer": "SprintX Community",
        "organizer_role": "Verified Ecosystem Host",
        "price_inr": 0,
        "about": (
            "Hands-on mentor clinics, biotech & medtech founder roundtables, and early-stage "
            "pitch reviews designed for first-time builders."
        ),
        "banner_asset": "assets/images/event_healthcare.jpg",
        "total_seats": 80,
        "available_seats": 24,
        "attendee_count": 56,
        "tags_json": ["Healthcare", "DeepTech", "Free Pass"],
        "accent_hex": "#059669",
        "booking_kind": "COHORT",
    },
    {
        "id": "ev-3",
        "title": "SprintX Founder Demo Day 2027",
        "starts_at": _ist(2027, 2, 13, 14, 0),
        "ends_at": _ist(2027, 2, 13, 20, 0),
        "venue": "HICC Novotel Atrium, Hyderabad",
        "city": "Hyderabad",
        "latitude": 17.4718,
        "longitude": 78.3724,
        "organizer": "SprintX Global",
        "organizer_role": "Flagship Summit",
        "price_inr": 999,
        "about": (
            "Watch 18 shortlisted startups pitch live to angels, micro-VCs & corporate innovators. "
            "Includes founder lounge & 1-on-1 investor speed tables."
        ),
        "banner_asset": "assets/images/event_demo_day.jpg",
        "total_seats": 200,
        "available_seats": 64,
        "attendee_count": 136,
        "tags_json": ["Demo Day", "Fundraising", "Pitch"],
        "accent_hex": "#DB2777",
        "booking_kind": "EVENT",
    },
    {
        "id": "ev-4",
        "title": "EV & CleanTech Mobility Summit",
        "starts_at": _ist(2027, 2, 27, 9, 30),
        "ends_at": _ist(2027, 2, 27, 17, 0),
        "venue": "IITM Research Park, Chennai",
        "city": "Chennai",
        "latitude": 12.9915,
        "longitude": 80.2417,
        "organizer": "Horizon Climate",
        "organizer_role": "Verified Partner",
        "price_inr": 349,
        "about": (
            "Battery innovation, charging infra, fleet electrification & green hydrogen founders "
            "share real manufacturing & scale playbooks."
        ),
        "banner_asset": "assets/images/event_ev_cleantech.jpg",
        "total_seats": 150,
        "available_seats": 49,
        "attendee_count": 101,
        "tags_json": ["EV Mobility", "CleanTech", "Summit"],
        "accent_hex": "#0284C7",
        "booking_kind": "COHORT",
    },
    {
        "id": "ev-5",
        "title": "FinTech & SaaS Growth Summit 2027",
        "starts_at": _ist(2027, 3, 14, 10, 0),
        "ends_at": _ist(2027, 3, 14, 17, 30),
        "venue": "T-Hub Phase 2 Courtyard, Hyderabad",
        "city": "Hyderabad",
        "latitude": 17.4342,
        "longitude": 78.3849,
        "organizer": "SprintX FinTech Guild",
        "organizer_role": "Verified Ecosystem Host",
        "price_inr": 699,
        "about": (
            "Deep dives into B2B SaaS distribution, UPI-scale payments infrastructure, compliance "
            "playbooks, and Series A metrics with product leaders."
        ),
        "banner_asset": "assets/images/event_fintech_saas.jpg",
        "total_seats": 160,
        "available_seats": 58,
        "attendee_count": 102,
        "tags_json": ["FinTech", "SaaS", "Growth"],
        "accent_hex": "#2563EB",
        "booking_kind": "EVENT",
    },
    {
        "id": "ev-6",
        "title": "Founder Espresso & Pitch Mixer",
        "starts_at": _ist(2027, 3, 28, 17, 0),
        "ends_at": _ist(2027, 3, 28, 20, 30),
        "venue": "Indiranagar Social Loft, Bengaluru",
        "city": "Bengaluru",
        "latitude": 12.9719,
        "longitude": 77.6412,
        "organizer": "Bay & BLR Founders",
        "organizer_role": "Community Host",
        "price_inr": 0,
        "about": (
            "Casual evening mixer connecting early-stage founders, angels, and designers over "
            "specialty coffee, 60-second lightning pitches, and open Q&A."
        ),
        "banner_asset": "assets/images/event_founder_mixer.jpg",
        "total_seats": 70,
        "available_seats": 19,
        "attendee_count": 51,
        "tags_json": ["Networking", "Founders", "Free Pass"],
        "accent_hex": "#D97706",
        "booking_kind": "EVENT",
    },
    {
        "id": "ev-7",
        "title": "Weekend AI Buildathon & Demo Sprint",
        "starts_at": _ist(2027, 4, 10, 9, 0),
        "ends_at": _ist(2027, 4, 10, 19, 0),
        "venue": "IIIT Hyderabad Innovation Lab",
        "city": "Hyderabad",
        "latitude": 17.4455,
        "longitude": 78.3498,
        "organizer": "SprintX Builders",
        "organizer_role": "Verified Technical Host",
        "price_inr": 0,
        "about": (
            "Ship a working AI agent or hardware prototype in one high-energy sprint with mentor "
            "office hours, GPU credits, and live jury demos."
        ),
        "banner_asset": "assets/images/event_buildathon.jpg",
        "total_seats": 100,
        "available_seats": 27,
        "attendee_count": 73,
        "tags_json": ["Hackathon", "AI Builders", "Free Pass"],
        "accent_hex": "#9333EA",
        "booking_kind": "COHORT",
    },
    {
        "id": "ev-8",
        "title": "D2C & Brand Founders Conclave",
        "starts_at": _ist(2027, 4, 24, 11, 0),
        "ends_at": _ist(2027, 4, 24, 18, 0),
        "venue": "WeWork Galaxy Atrium, Bengaluru",
        "city": "Bengaluru",
        "latitude": 12.9718,
        "longitude": 77.6015,
        "organizer": "Crafted India",
        "organizer_role": "Verified Partner",
        "price_inr": 549,
        "about": (
            "Consumer brand showcase featuring product pop-ups, retention teardowns, omnichannel "
            "retail scaling, and live angel buyer walk-throughs."
        ),
        "banner_asset": "assets/images/event_d2c_conclave.jpg",
        "total_seats": 140,
        "available_seats": 46,
        "attendee_count": 94,
        "tags_json": ["D2C", "Branding", "Consumer"],
        "accent_hex": "#E11D48",
        "booking_kind": "EVENT",
    },
    {
        "id": "ev-9",
        "title": "Women in Tech & Leadership Circle",
        "starts_at": _ist(2027, 5, 8, 10, 30),
        "ends_at": _ist(2027, 5, 8, 15, 30),
        "venue": "Madras Innovation Studio, Chennai",
        "city": "Chennai",
        "latitude": 13.0475,
        "longitude": 80.2508,
        "organizer": "SprintX Rise",
        "organizer_role": "Verified Ecosystem Host",
        "price_inr": 299,
        "about": (
            "Intimate fireside conversations, executive mentorship circles, and fundraising "
            "readiness workshops led by women founders and CTOs."
        ),
        "banner_asset": "assets/images/event_women_in_tech.jpg",
        "total_seats": 90,
        "available_seats": 31,
        "attendee_count": 59,
        "tags_json": ["Women in Tech", "Leadership", "Workshop"],
        "accent_hex": "#0D9488",
        "booking_kind": "COHORT",
    },
]


async def _ensure_catalog_seeded(session: DbSessionDep) -> None:
    count = (await session.execute(select(func.count()).select_from(CatalogEvent))).scalar_one()
    if count and count > 0:
        return
    for item in _SEED_CATALOG_EVENTS:
        starts_at = item["starts_at"]
        ends_at = item["ends_at"]
        session.add(
            CatalogEvent(
                id=item["id"],
                title=item["title"],
                date_line=_format_date_line(starts_at, ends_at),
                starts_at=starts_at,
                ends_at=ends_at,
                venue=item["venue"],
                city=item["city"],
                latitude=item["latitude"],
                longitude=item["longitude"],
                organizer=item["organizer"],
                organizer_role=item["organizer_role"],
                price_inr=item["price_inr"],
                about=item["about"],
                banner_asset=item["banner_asset"],
                total_seats=item["total_seats"],
                available_seats=item["available_seats"],
                attendee_count=item["attendee_count"],
                tags_json=item["tags_json"],
                accent_hex=item["accent_hex"],
                booking_kind=item["booking_kind"],
                status="PUBLISHED",
            )
        )
    await session.commit()


def _serialize_catalog_event(e: CatalogEvent, stats: dict[str, int] | None = None) -> dict[str, Any]:
    local_dt = _ensure_utc(e.starts_at).astimezone(IST)
    payload: dict[str, Any] = {
        "id": e.id,
        "day_label": str(local_dt.day),
        "month_label": local_dt.strftime("%b").upper(),
        "title": e.title,
        "date_line": e.date_line or _format_date_line(e.starts_at, e.ends_at),
        "starts_at": _ensure_utc(e.starts_at).isoformat(),
        "ends_at": _ensure_utc(e.ends_at).isoformat() if e.ends_at else None,
        "venue": e.venue,
        "city": e.city,
        "latitude": e.latitude,
        "longitude": e.longitude,
        "organizer": e.organizer,
        "organizer_role": e.organizer_role,
        "price_inr": e.price_inr,
        "about": e.about,
        "banner_asset": e.banner_asset,
        "custom_cover_url": e.custom_cover_url,
        "total_seats": e.total_seats,
        "available_seats": e.available_seats,
        "attendee_count": e.attendee_count,
        "tags": e.tags_json or [],
        "accent_hex": e.accent_hex or "#7C3AED",
        "booking_kind": e.booking_kind,
        "status": e.status,
        "cancellation_reason": e.cancellation_reason,
        "cancelled_at": _ensure_utc(e.cancelled_at).isoformat() if e.cancelled_at else None,
        "updated_at": _ensure_utc(e.updated_at).isoformat() if e.updated_at else "",
    }
    if stats is not None:
        payload["prebooked_seats"] = stats.get("seats", 0)
        payload["ticket_orders"] = stats.get("orders", 0)
        payload["revenue_inr"] = stats.get("revenue", 0)
        payload["checked_in_attendees"] = stats.get("checked_in_qty", 0)
        payload["checked_in_revenue_inr"] = stats.get("checked_in_rev", 0)
    return payload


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


class CancelTicketRequest(BaseModel):
    reason: str | None = Field(default=None, max_length=300)


class AdminEventUpsertRequest(BaseModel):
    title: str = Field(min_length=2, max_length=200)
    starts_at: datetime
    ends_at: datetime | None = None
    venue: str = Field(min_length=2, max_length=220)
    city: str = Field(default="Hyderabad", max_length=120)
    latitude: float = Field(default=17.4348, ge=-90.0, le=90.0)
    longitude: float = Field(default=78.3845, ge=-180.0, le=180.0)
    organizer: str = Field(default="SprintX Global", max_length=160)
    organizer_role: str = Field(default="Verified Ecosystem Host", max_length=160)
    price_inr: int = Field(default=0, ge=0)
    about: str = Field(default="", max_length=2000)
    banner_asset: str = Field(default="assets/images/event_ai_robotics.jpg", max_length=240)
    custom_cover_url: str | None = Field(default=None, max_length=500)
    total_seats: int = Field(default=100, ge=1, le=50000)
    tags: list[str] = Field(default_factory=lambda: ["Startup", "Networking"])
    accent_hex: str = Field(default="#7C3AED", max_length=16)
    booking_kind: str = Field(default="EVENT", pattern="^(EVENT|COHORT)$")
    status: str = Field(default="PUBLISHED", pattern="^(PUBLISHED|PAUSED|CLOSED)$")


class AdminEventPatchRequest(BaseModel):
    title: str | None = Field(default=None, min_length=2, max_length=200)
    starts_at: datetime | None = None
    ends_at: datetime | None = None
    venue: str | None = Field(default=None, min_length=2, max_length=220)
    city: str | None = Field(default=None, max_length=120)
    latitude: float | None = Field(default=None, ge=-90.0, le=90.0)
    longitude: float | None = Field(default=None, ge=-180.0, le=180.0)
    organizer: str | None = Field(default=None, max_length=160)
    organizer_role: str | None = Field(default=None, max_length=160)
    price_inr: int | None = Field(default=None, ge=0)
    about: str | None = Field(default=None, max_length=2000)
    banner_asset: str | None = Field(default=None, max_length=240)
    custom_cover_url: str | None = Field(default=None, max_length=500)
    total_seats: int | None = Field(default=None, ge=1, le=50000)
    tags: list[str] | None = None
    accent_hex: str | None = Field(default=None, max_length=16)
    booking_kind: str | None = Field(default=None, pattern="^(EVENT|COHORT)$")
    status: str | None = Field(default=None, pattern="^(PUBLISHED|PAUSED|CLOSED)$")


class AdminEventCancelRequest(BaseModel):
    reason: str = Field(
        default="Event cancelled by host/admin. Full 100% refund initiated.",
        max_length=300,
    )


class PublicAdminCheckInRequest(BaseModel):
    passcode: str = Field(min_length=1, max_length=120)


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


def _build_qr_verify_url(ticket_code: str) -> str:
    base = get_settings().public_verify_base_url.rstrip("/")
    return f"{base}/api/v1/tickets/verify/{ticket_code.strip().upper()}"


def _serialize_ticket(t: EventTicketPass) -> dict[str, Any]:
    return {
        "id": str(t.id),
        "ticket_code": t.ticket_code,
        "qr_verify_url": _build_qr_verify_url(t.ticket_code),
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
        "event_starts_at": _ensure_utc(t.event_starts_at).isoformat() if t.event_starts_at else None,
        "cancelled_at": _ensure_utc(t.cancelled_at).isoformat() if t.cancelled_at else None,
        "refund_pct": int(t.refund_pct or 0),
        "refund_amount_inr": int(t.refund_amount_inr or 0),
        "cancellation_reason": t.cancellation_reason,
        "cancelled_by": t.cancelled_by,
        "checked_in_at": _ensure_utc(t.checked_in_at).isoformat() if t.checked_in_at else None,
        "invoice_emailed_at": _ensure_utc(t.invoice_emailed_at).isoformat()
        if t.invoice_emailed_at
        else None,
        "created_at": _ensure_utc(t.created_at).isoformat() if t.created_at else "",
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
# Live Events Catalog (Admin CRUD + Instant Mobile Sync)
# ---------------------------------------------------------------------------


@router.get("/events/catalog")
async def list_public_events_catalog(
    session: DbSessionDep,
    include_paused: bool = Query(default=False),
) -> dict[str, Any]:
    _require_local_mode()
    await _ensure_catalog_seeded(session)
    stmt = select(CatalogEvent).order_by(asc(CatalogEvent.starts_at))
    if not include_paused:
        stmt = stmt.where(CatalogEvent.status.in_(("PUBLISHED", "CLOSED", "CANCELLED")))
    rows = (await session.execute(stmt)).scalars().all()
    return {
        "server_now": utc_now().isoformat(),
        "events": [_serialize_catalog_event(r) for r in rows],
    }


@router.get("/admin/events")
async def list_admin_events(session: DbSessionDep) -> dict[str, Any]:
    _require_local_mode()
    await _ensure_catalog_seeded(session)
    events = (
        await session.execute(select(CatalogEvent).order_by(asc(CatalogEvent.starts_at)))
    ).scalars().all()
    tickets = (await session.execute(select(EventTicketPass))).scalars().all()

    stats_by_ev: dict[str, dict[str, int]] = {}
    for t in tickets:
        if t.status in ("VALID", "CHECKED_IN"):
            bucket = stats_by_ev.setdefault(
                t.event_id,
                {"seats": 0, "orders": 0, "revenue": 0, "checked_in_qty": 0, "checked_in_rev": 0},
            )
            bucket["seats"] += int(t.qty or 1)
            bucket["orders"] += 1
            bucket["revenue"] += int(t.total_inr or 0)
            if t.status == "CHECKED_IN":
                bucket["checked_in_qty"] += int(t.qty or 1)
                bucket["checked_in_rev"] += int(t.total_inr or 0)

    return {
        "server_now": utc_now().isoformat(),
        "events": [_serialize_catalog_event(e, stats_by_ev.get(e.id, {})) for e in events],
    }


@router.post("/admin/events", status_code=status.HTTP_201_CREATED)
async def create_admin_event(
    payload: AdminEventUpsertRequest, session: DbSessionDep
) -> dict[str, Any]:
    _require_local_mode()
    await _ensure_catalog_seeded(session)
    starts = _ensure_utc(payload.starts_at)
    ends = _ensure_utc(payload.ends_at)
    ev_id = f"ev-{secrets.token_hex(4)}"
    row = CatalogEvent(
        id=ev_id,
        title=payload.title.strip(),
        date_line=_format_date_line(starts, ends),
        starts_at=starts,
        ends_at=ends,
        venue=payload.venue.strip(),
        city=payload.city.strip() or "Hyderabad",
        latitude=payload.latitude,
        longitude=payload.longitude,
        organizer=payload.organizer.strip() or "SprintX Global",
        organizer_role=payload.organizer_role.strip() or "Verified Ecosystem Host",
        price_inr=payload.price_inr,
        about=payload.about.strip(),
        banner_asset=payload.banner_asset.strip() or "assets/images/event_ai_robotics.jpg",
        custom_cover_url=(payload.custom_cover_url or "").strip() or None,
        total_seats=payload.total_seats,
        available_seats=payload.total_seats,
        attendee_count=0,
        tags_json=[t.strip() for t in payload.tags if t.strip()][:5] or ["Startup"],
        accent_hex=payload.accent_hex.strip() or "#7C3AED",
        booking_kind=payload.booking_kind,
        status=payload.status,
    )
    session.add(row)
    await session.commit()
    await session.refresh(row)

    data = _serialize_catalog_event(
        row,
        {"seats": 0, "orders": 0, "revenue": 0, "checked_in_qty": 0, "checked_in_rev": 0},
    )
    await live_hub.broadcast("event.catalog.updated", data)
    if row.status == "PUBLISHED":
        await live_hub.broadcast(
            "event.published",
            {
                "event_id": row.id,
                "title": row.title,
                "date_line": row.date_line,
                "venue": row.venue,
                "city": row.city,
                "price_inr": row.price_inr,
            },
        )
    return {"event": data}


@router.patch("/admin/events/{event_id}")
async def update_admin_event(
    event_id: str, payload: AdminEventPatchRequest, session: DbSessionDep
) -> dict[str, Any]:
    _require_local_mode()
    await _ensure_catalog_seeded(session)
    row = await session.get(CatalogEvent, event_id.strip())
    if row is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Event not found.")

    if payload.title is not None:
        row.title = payload.title.strip()
    if payload.starts_at is not None:
        row.starts_at = _ensure_utc(payload.starts_at)
    if payload.ends_at is not None:
        row.ends_at = _ensure_utc(payload.ends_at)
    if payload.starts_at is not None or payload.ends_at is not None:
        row.date_line = _format_date_line(row.starts_at, row.ends_at)
    if payload.venue is not None:
        row.venue = payload.venue.strip()
    if payload.city is not None:
        row.city = payload.city.strip()
    if payload.latitude is not None:
        row.latitude = payload.latitude
    if payload.longitude is not None:
        row.longitude = payload.longitude
    if payload.organizer is not None:
        row.organizer = payload.organizer.strip()
    if payload.organizer_role is not None:
        row.organizer_role = payload.organizer_role.strip()
    if payload.price_inr is not None:
        row.price_inr = payload.price_inr
    if payload.about is not None:
        row.about = payload.about.strip()
    if payload.banner_asset is not None:
        row.banner_asset = payload.banner_asset.strip()
    if payload.custom_cover_url is not None:
        row.custom_cover_url = payload.custom_cover_url.strip() or None
    if payload.total_seats is not None:
        delta = payload.total_seats - row.total_seats
        row.total_seats = payload.total_seats
        row.available_seats = max(0, row.available_seats + delta)
    if payload.tags is not None:
        row.tags_json = [t.strip() for t in payload.tags if t.strip()][:5] or ["Startup"]
    if payload.accent_hex is not None:
        row.accent_hex = payload.accent_hex.strip() or "#7C3AED"
    if payload.booking_kind is not None:
        row.booking_kind = payload.booking_kind
    if payload.status is not None and row.status != "CANCELLED":
        row.status = payload.status

    row.updated_at = utc_now()
    await session.commit()
    await session.refresh(row)

    tickets = (
        await session.execute(
            select(EventTicketPass).where(
                EventTicketPass.event_id == row.id,
                EventTicketPass.status.in_(("VALID", "CHECKED_IN")),
            )
        )
    ).scalars().all()
    stats = {
        "seats": sum(int(t.qty or 1) for t in tickets),
        "orders": len(tickets),
        "revenue": sum(int(t.total_inr or 0) for t in tickets),
        "checked_in_qty": sum(int(t.qty or 1) for t in tickets if t.status == "CHECKED_IN"),
        "checked_in_rev": sum(int(t.total_inr or 0) for t in tickets if t.status == "CHECKED_IN"),
    }
    data = _serialize_catalog_event(row, stats)
    await live_hub.broadcast("event.catalog.updated", data)
    return {"event": data}


@router.post("/admin/events/{event_id}/send-reminder")
async def send_admin_event_reminder(event_id: str, session: DbSessionDep) -> dict[str, Any]:
    """Broadcasts an in-app 1-hour reminder alert to all connected devices & attendees."""
    _require_local_mode()
    await _ensure_catalog_seeded(session)
    row = await session.get(CatalogEvent, event_id.strip())
    if row is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Event not found.")
    payload = {
        "event_id": row.id,
        "title": row.title,
        "date_line": row.date_line or _format_date_line(row.starts_at, row.ends_at),
        "venue": row.venue,
        "city": row.city,
        "starts_at": _ensure_utc(row.starts_at).isoformat(),
        "message": f"Starts soon at {row.venue} ({row.city}) — open your QR pass for entry!",
    }
    await live_hub.broadcast("event.reminder.1h", payload)
    return {"sent": True, "reminder": payload}


@router.post("/admin/events/{event_id}/cancel")
async def cancel_admin_event(
    event_id: str,
    payload: AdminEventCancelRequest,
    session: DbSessionDep,
) -> dict[str, Any]:
    """Host/Admin cancels an entire event -> 100% refund initiated for all VALID tickets."""
    _require_local_mode()
    await _ensure_catalog_seeded(session)
    row = await session.get(CatalogEvent, event_id.strip())
    if row is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Event not found.")
    if row.status == "CANCELLED":
        return {"event": _serialize_catalog_event(row), "refunded_tickets": 0}

    now = utc_now()
    reason = payload.reason.strip() or "Event cancelled by host/admin. Full 100% refund initiated."
    row.status = "CANCELLED"
    row.cancelled_at = now
    row.cancellation_reason = reason
    row.updated_at = now

    valid_tickets = (
        await session.execute(
            select(EventTicketPass).where(
                EventTicketPass.event_id == row.id,
                EventTicketPass.status == "VALID",
            )
        )
    ).scalars().all()

    refunded_payloads: list[dict[str, Any]] = []
    for t in valid_tickets:
        if t.total_inr > 0:
            t.status = "REFUND_100"
            t.refund_pct = 100
            t.refund_amount_inr = int(t.total_inr)
        else:
            t.status = "CANCELLED"
            t.refund_pct = 0
            t.refund_amount_inr = 0
        t.cancelled_at = now
        t.cancelled_by = "ADMIN"
        t.cancellation_reason = reason
        t.updated_at = now
        row.available_seats = min(row.total_seats, row.available_seats + int(t.qty or 1))
        row.attendee_count = max(0, row.attendee_count - int(t.qty or 1))
        refunded_payloads.append(_serialize_ticket(t))

    await session.commit()
    await session.refresh(row)

    ev_data = _serialize_catalog_event(row, {"seats": 0, "orders": 0, "revenue": 0})
    await live_hub.broadcast("event.catalog.updated", ev_data)
    await live_hub.broadcast(
        "event.cancelled",
        {
            "event_id": row.id,
            "title": row.title,
            "reason": reason,
            "refunded_tickets": len(refunded_payloads),
        },
    )
    for tp in refunded_payloads:
        await live_hub.broadcast("event.ticket.updated", tp)

    return {
        "event": ev_data,
        "refunded_tickets": len(refunded_payloads),
        "tickets": refunded_payloads,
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
    await _ensure_catalog_seeded(session)
    code = (payload.ticket_code or f"SPX-TKT-{secrets.token_hex(4).upper()}").strip().upper()
    existing = (
        await session.execute(select(EventTicketPass).where(EventTicketPass.ticket_code == code))
    ).scalar_one_or_none()
    if existing:
        return {"ticket": _serialize_ticket(existing), "idempotent_replay": True}

    cat_event = await session.get(CatalogEvent, payload.event_id)
    if cat_event is not None:
        if cat_event.status in ("CANCELLED", "CLOSED", "PAUSED"):
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail=f"Event bookings are currently {cat_event.status}.",
            )
        if cat_event.available_seats < payload.qty:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Insufficient seats remaining for this event.",
            )
        cat_event.available_seats -= payload.qty
        cat_event.attendee_count += payload.qty
        cat_event.updated_at = utc_now()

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
        event_starts_at=_ensure_utc(cat_event.starts_at) if cat_event else None,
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
    if cat_event is not None:
        await session.refresh(cat_event)
        await live_hub.broadcast("event.catalog.updated", _serialize_catalog_event(cat_event))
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
async def cancel_event_ticket(
    ticket_code: str,
    session: DbSessionDep,
    payload: CancelTicketRequest | None = None,
) -> dict[str, Any]:
    """BookMyShow-style cancellation & instant seat release:
    - Free pass: CANCELLED (₹0 refund)
    - Paid >24h before event start: REFUND_50 (50% of base_inr excl. GST, rounded)
    - Paid <=24h before start (last minute): CANCELLED (₹0 — No Refund)
    """
    _require_local_mode()
    await _ensure_catalog_seeded(session)
    row = (
        await session.execute(
            select(EventTicketPass).where(EventTicketPass.ticket_code == ticket_code.strip().upper())
        )
    ).scalar_one_or_none()
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Ticket not found.")
    if row.status != "VALID":
        return {"ticket": _serialize_ticket(row), "already_processed": True}

    now = utc_now()
    cat_event = await session.get(CatalogEvent, row.event_id)
    starts_at = _ensure_utc(row.event_starts_at) or (
        _ensure_utc(cat_event.starts_at) if cat_event else None
    )
    hours_left = (starts_at - now).total_seconds() / 3600.0 if starts_at else -1.0

    # 50% of base ticket amount (excluding GST/platform fee), rounded half-up to nearest ₹
    effective_base = (
        int(row.base_inr)
        if int(row.base_inr or 0) > 0
        else max(0, int(row.total_inr or 0) - int(row.gst_inr or 0))
    )
    if int(row.total_inr or 0) <= 0:
        row.status = "CANCELLED"
        row.refund_pct = 0
        row.refund_amount_inr = 0
        policy_note = "Free pass cancelled. Seats released immediately."
    elif hours_left > 24.0:
        refund_inr = int(effective_base * 0.5 + 0.5)
        row.status = "REFUND_50"
        row.refund_pct = 50
        row.refund_amount_inr = refund_inr
        policy_note = (
            f"Cancelled {int(hours_left)}h ahead (>24h). "
            f"50% base refund (₹{refund_inr}) initiated; seats released."
        )
    else:
        row.status = "CANCELLED"
        row.refund_pct = 0
        row.refund_amount_inr = 0
        policy_note = "Last-minute cancellation (≤24h): No refund. Seats released immediately."

    row.cancelled_at = now
    row.cancelled_by = "USER"
    row.cancellation_reason = (
        (payload.reason.strip() if payload and payload.reason else "") or policy_note
    )
    row.updated_at = now

    if cat_event is not None:
        cat_event.available_seats = min(
            cat_event.total_seats, cat_event.available_seats + int(row.qty or 1)
        )
        cat_event.attendee_count = max(0, cat_event.attendee_count - int(row.qty or 1))
        cat_event.updated_at = now

    await session.commit()
    await session.refresh(row)

    data = _serialize_ticket(row)
    await live_hub.broadcast("event.ticket.updated", data)
    if cat_event is not None:
        await session.refresh(cat_event)
        await live_hub.broadcast("event.catalog.updated", _serialize_catalog_event(cat_event))
    return {"ticket": data, "policy_note": policy_note}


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
# Universal QR Scanner Verification Page & Admin Check-In (Any Device Camera)
# ---------------------------------------------------------------------------


@router.get("/tickets/verify/{ticket_code}", response_class=HTMLResponse)
async def universal_verify_ticket_page(ticket_code: str, session: DbSessionDep) -> HTMLResponse:
    """Public mobile-friendly verification page opened by ANY phone/QR scanner.
    Shows ZERO raw PII (no email/phone/card). Admins can unlock & mark attended with passcode.
    """
    code = ticket_code.strip().upper()
    row = (
        await session.execute(select(EventTicketPass).where(EventTicketPass.ticket_code == code))
    ).scalar_one_or_none()
    if not row:
        not_found_html = f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8"/>
<meta name="viewport" content="width=device-width,initial-scale=1"/>
<title>Ticket Not Found · SprintX</title>
<style>body{{margin:0;min-height:100vh;display:grid;place-items:center;font-family:-apple-system,Inter,sans-serif;background:#090814;color:#f8fafc;padding:24px}}
.card{{max-width:420px;width:100%;background:rgba(255,255,255,.07);border:1px solid rgba(255,255,255,.18);border-radius:24px;padding:28px;text-align:center}}</style></head>
<body><div class="card"><h1 style="margin:0 0 8px">Invalid Pass</h1>
<p style="opacity:.7;margin:0">No SprintX pass found for <strong>{html_lib.escape(code)}</strong>.</p></div></body></html>"""
        return HTMLResponse(content=not_found_html, status_code=404)

    status_colors = {
        "VALID": ("#10b981", "VALID PASS"),
        "CHECKED_IN": ("#0ea5e9", "CHECKED IN ✓"),
        "CANCELLED": ("#ef4444", "CANCELLED · NO REFUND"),
        "REFUND_50": ("#f59e0b", "CANCELLED · 50% REFUND"),
        "REFUND_100": ("#f59e0b", "HOST CANCELLED · 100% REFUND"),
        "REFUNDED": ("#f59e0b", "REFUNDED"),
    }
    badge_bg, badge_label = status_colors.get(row.status, ("#64748b", row.status))
    checked_in_str = (
        _ensure_utc(row.checked_in_at).astimezone(IST).strftime("%d %b %Y, %I:%M %p IST")
        if row.checked_in_at
        else ""
    )
    paid_label = "Free RSVP" if int(row.total_inr or 0) == 0 else f"₹{row.total_inr} Paid (One-Time)"
    can_check_in = row.status == "VALID"
    page_html = f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8"/>
<meta name="viewport" content="width=device-width,initial-scale=1"/>
<title>{html_lib.escape(row.event_title)} · Pass Verification</title>
<style>
*{{box-sizing:border-box}}
body{{margin:0;min-height:100vh;font-family:-apple-system,BlinkMacSystemFont,"Inter",sans-serif;
background:radial-gradient(circle at 18% 12%,rgba(124,58,237,.35),transparent 45%),
radial-gradient(circle at 86% 18%,rgba(14,165,233,.25),transparent 45%),
radial-gradient(circle at 50% 90%,rgba(236,72,153,.20),transparent 45%),#090814;
color:#f8fafc;display:grid;place-items:center;padding:20px}}
.card{{max-width:440px;width:100%;background:rgba(16,14,30,.82);backdrop-filter:blur(22px);
border:1px solid rgba(255,255,255,.18);border-radius:26px;overflow:hidden;
box-shadow:0 24px 60px rgba(0,0,0,.45)}}
.head{{padding:22px 22px 16px;background:linear-gradient(135deg,rgba(124,58,237,.35),rgba(14,165,233,.22));border-bottom:1px dashed rgba(255,255,255,.22)}}
.badge{{display:inline-block;padding:5px 12px;border-radius:999px;font-size:11px;font-weight:800;letter-spacing:.05em;background:{badge_bg};color:#fff}}
.kind{{display:inline-block;margin-left:6px;padding:5px 10px;border-radius:999px;font-size:10px;font-weight:800;background:rgba(255,255,255,.14);color:#e2e8f0}}
h1{{margin:12px 0 4px;font-size:20px;line-height:1.25}}
.code{{font-family:ui-monospace,monospace;font-size:13px;letter-spacing:.09em;opacity:.85}}
.body{{padding:18px 22px 22px}}
.row{{display:flex;justify-content:space-between;gap:12px;padding:9px 0;border-bottom:1px solid rgba(255,255,255,.08);font-size:13px}}
.k{{opacity:.62}} .v{{font-weight:700;text-align:right}}
.admin-box{{margin-top:16px;padding:14px;border-radius:18px;background:rgba(255,255,255,.06);border:1px solid rgba(255,255,255,.14)}}
.admin-box label{{display:block;font-size:11.5px;font-weight:700;margin-bottom:6px;color:#c4b5fd}}
input{{width:100%;padding:10px 12px;border-radius:12px;border:1px solid rgba(255,255,255,.2);background:rgba(0,0,0,.35);color:#fff;font-size:13px;margin-bottom:10px}}
button{{width:100%;padding:12px;border:none;border-radius:14px;background:linear-gradient(135deg,#10b981,#059669);color:#fff;font-weight:800;font-size:13.5px;cursor:pointer}}
button:disabled{{opacity:.5;cursor:not-allowed}}
.msg{{margin-top:8px;font-size:12px;font-weight:600;text-align:center}}
.foot{{margin-top:12px;text-align:center;font-size:10.5px;opacity:.55}}
</style></head><body>
<div class="card">
  <div class="head">
    <span class="badge" id="status-badge">{html_lib.escape(badge_label)}</span>
    <span class="kind">{html_lib.escape(row.booking_kind)}</span>
    <h1>{html_lib.escape(row.event_title)}</h1>
    <div class="code">{html_lib.escape(row.ticket_code)}</div>
  </div>
  <div class="body">
    <div class="row"><span class="k">Attendee</span><span class="v">{html_lib.escape(row.attendee_name)}</span></div>
    <div class="row"><span class="k">Seats</span><span class="v">{row.qty} Pass(es)</span></div>
    <div class="row"><span class="k">Date &amp; Time</span><span class="v">{html_lib.escape(row.date_line or "TBA")}</span></div>
    <div class="row"><span class="k">Venue</span><span class="v">{html_lib.escape(row.venue)} ({html_lib.escape(row.city)})</span></div>
    <div class="row"><span class="k">Payment</span><span class="v">{html_lib.escape(paid_label)}</span></div>
    {f'<div class="row"><span class="k">Checked In At</span><span class="v" style="color:#38bdf8">{html_lib.escape(checked_in_str)}</span></div>' if checked_in_str else ''}
    <div class="admin-box" id="admin-box">
      <label>Admin / Host Door Check-In</label>
      {'<input id="pin" type="password" placeholder="Enter admin passcode to mark attended" /><button id="checkin-btn" onclick="markAttended()">✓ Mark Attended (Check-In)</button>' if can_check_in else f'<div class="msg" style="color:{badge_bg}">Check-in closed — current status: {html_lib.escape(row.status)}</div>'}
      <div class="msg" id="msg"></div>
    </div>
    <div class="foot">SprintX Global Systems · Verified Pass (Zero email/phone/card PII exposed)</div>
  </div>
</div>
<script>
async function markAttended() {{
  const pin = document.getElementById('pin')?.value?.trim();
  const msg = document.getElementById('msg');
  const btn = document.getElementById('checkin-btn');
  if (!pin) {{ msg.textContent = 'Enter admin passcode first.'; msg.style.color = '#f59e0b'; return; }}
  btn.disabled = true; btn.textContent = 'Verifying…';
  try {{
    const r = await fetch('/api/v1/tickets/verify/{html_lib.escape(row.ticket_code)}/check-in', {{
      method: 'POST', headers: {{ 'Content-Type': 'application/json' }},
      body: JSON.stringify({{ passcode: pin }})
    }});
    const d = await r.json();
    if (!r.ok) {{ msg.textContent = d.detail || 'Check-in failed'; msg.style.color = '#f87171'; btn.disabled = false; btn.textContent = '✓ Mark Attended (Check-In)'; return; }}
    document.getElementById('status-badge').textContent = 'CHECKED IN ✓';
    document.getElementById('status-badge').style.background = '#0ea5e9';
    msg.textContent = 'Marked Attended! Admin revenue & attendee count updated live.';
    msg.style.color = '#34d399';
    btn.textContent = '✓ Attended & Synced';
  }} catch (_) {{
    msg.textContent = 'Network error. Retry.'; msg.style.color = '#f87171';
    btn.disabled = false; btn.textContent = '✓ Mark Attended (Check-In)';
  }}
}}
</script></body></html>"""
    return HTMLResponse(content=page_html)


@router.post("/tickets/verify/{ticket_code}/check-in")
async def universal_admin_check_in(
    ticket_code: str,
    payload: PublicAdminCheckInRequest,
    session: DbSessionDep,
) -> dict[str, Any]:
    """Allows an event host/admin scanning the QR from ANY device to mark attended live."""
    expected = get_settings().admin_checkin_passcode
    if not secrets.compare_digest(payload.passcode.strip(), expected):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Invalid admin passcode. Only authorized hosts can mark attendance.",
        )
    row = (
        await session.execute(
            select(EventTicketPass).where(EventTicketPass.ticket_code == ticket_code.strip().upper())
        )
    ).scalar_one_or_none()
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Ticket not found.")
    if row.status != "VALID":
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Cannot mark attended — pass status is {row.status}.",
        )
    row.status = "CHECKED_IN"
    row.checked_in_at = utc_now()
    row.updated_at = utc_now()
    await session.commit()
    await session.refresh(row)

    data = _serialize_ticket(row)
    await live_hub.broadcast("event.ticket.updated", data)

    # Also broadcast refreshed catalog stats so Admin Events & Analytics update instantly!
    cat_event = await session.get(CatalogEvent, row.event_id)
    if cat_event is not None:
        ev_tickets = (
            await session.execute(
                select(EventTicketPass).where(
                    EventTicketPass.event_id == cat_event.id,
                    EventTicketPass.status.in_(("VALID", "CHECKED_IN")),
                )
            )
        ).scalars().all()
        stats = {
            "seats": sum(int(t.qty or 1) for t in ev_tickets),
            "orders": len(ev_tickets),
            "revenue": sum(int(t.total_inr or 0) for t in ev_tickets),
            "checked_in_qty": sum(int(t.qty or 1) for t in ev_tickets if t.status == "CHECKED_IN"),
            "checked_in_rev": sum(
                int(t.total_inr or 0) for t in ev_tickets if t.status == "CHECKED_IN"
            ),
        }
        await live_hub.broadcast(
            "event.catalog.updated", _serialize_catalog_event(cat_event, stats)
        )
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
    await _ensure_catalog_seeded(session)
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
    events = (await session.execute(select(CatalogEvent))).scalars().all()

    event_rev = sum(t.total_inr for t in tickets if t.status in ("VALID", "CHECKED_IN"))
    checked_in_rev = sum(t.total_inr for t in tickets if t.status == "CHECKED_IN")
    checked_in_attendees = sum(t.qty for t in tickets if t.status == "CHECKED_IN")
    refund_total = sum(int(t.refund_amount_inr or 0) for t in tickets)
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
            "checked_in_revenue_inr": checked_in_rev,
            "checked_in_attendees": checked_in_attendees,
            "event_refunds_inr": refund_total,
            "mentor_revenue_inr": mentor_rev,
            "total_revenue_inr": event_rev + mentor_rev,
            "valid_event_tickets": valid_tickets,
            "live_events_count": sum(1 for e in events if e.status == "PUBLISHED"),
            "mentor_bookings_count": sum(1 for b in bookings if b.status == "CONFIRMED"),
            "pending_kyc_count": pending_kyc,
        },
        "tickets": [_serialize_ticket(t) for t in tickets],
        "bookings": [_serialize_booking(b) for b in bookings],
    }
