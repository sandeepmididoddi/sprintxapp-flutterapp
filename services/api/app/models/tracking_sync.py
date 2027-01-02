"""SQLAlchemy ORM models for Phase 9 Cross-Platform Tracking Sync & Mentor Slot Config."""

import uuid
from datetime import datetime

from sqlalchemy import (
    JSON,
    Boolean,
    CheckConstraint,
    DateTime,
    Float,
    Integer,
    String,
    Text,
    Uuid,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base
from app.models.identity import utc_now


class CatalogEvent(Base):
    """Live source-of-truth SprintX Event / Cohort catalog synced across Admin & Mobile."""

    __tablename__ = "catalog_events"
    __table_args__ = (
        CheckConstraint("price_inr >= 0", name="cat_evt_price_non_negative"),
        CheckConstraint("total_seats >= 1", name="cat_evt_total_seats_positive"),
        CheckConstraint("available_seats >= 0", name="cat_evt_avail_seats_non_negative"),
    )

    id: Mapped[str] = mapped_column(String(64), primary_key=True)
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    date_line: Mapped[str] = mapped_column(String(160), nullable=False, default="")
    starts_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, index=True)
    ends_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    venue: Mapped[str] = mapped_column(String(220), nullable=False, default="")
    city: Mapped[str] = mapped_column(String(120), nullable=False, default="Hyderabad", index=True)
    latitude: Mapped[float] = mapped_column(Float, nullable=False, default=17.4348)
    longitude: Mapped[float] = mapped_column(Float, nullable=False, default=78.3845)
    organizer: Mapped[str] = mapped_column(String(160), nullable=False, default="SprintX")
    organizer_role: Mapped[str] = mapped_column(
        String(160), nullable=False, default="Verified Ecosystem Host"
    )
    price_inr: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    about: Mapped[str] = mapped_column(Text, nullable=False, default="")
    banner_asset: Mapped[str] = mapped_column(
        String(240), nullable=False, default="assets/images/event_ai_robotics.jpg"
    )
    custom_cover_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    total_seats: Mapped[int] = mapped_column(Integer, nullable=False, default=100)
    available_seats: Mapped[int] = mapped_column(Integer, nullable=False, default=100)
    attendee_count: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    tags_json: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    accent_hex: Mapped[str] = mapped_column(String(16), nullable=False, default="#7C3AED")
    # EVENT | COHORT
    booking_kind: Mapped[str] = mapped_column(String(24), nullable=False, default="EVENT")
    # PUBLISHED | PAUSED | CLOSED | CANCELLED
    status: Mapped[str] = mapped_column(String(24), nullable=False, default="PUBLISHED", index=True)
    cancellation_reason: Mapped[str | None] = mapped_column(String(300), nullable=True)
    cancelled_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class EventTicketPass(Base):
    """Persisted opaque QR Event Ticket Pass (zero PII inside QR) synced live to Admin."""

    __tablename__ = "event_ticket_passes"
    __table_args__ = (
        CheckConstraint("qty >= 1", name="evt_pass_qty_positive"),
        CheckConstraint("total_inr >= 0", name="evt_pass_total_non_negative"),
    )

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    ticket_code: Mapped[str] = mapped_column(String(48), nullable=False, unique=True, index=True)
    # EVENT | COHORT
    booking_kind: Mapped[str] = mapped_column(String(24), nullable=False, default="EVENT")
    invoice_number: Mapped[str] = mapped_column(String(48), nullable=False, default="", index=True)
    attendee_name: Mapped[str] = mapped_column(String(160), nullable=False, default="SprintX Guest")
    attendee_email: Mapped[str] = mapped_column(String(220), nullable=False, default="")
    event_id: Mapped[str] = mapped_column(String(64), nullable=False, index=True)
    event_title: Mapped[str] = mapped_column(String(200), nullable=False)
    city: Mapped[str] = mapped_column(String(120), nullable=False, default="Hyderabad")
    venue: Mapped[str] = mapped_column(String(220), nullable=False, default="")
    latitude: Mapped[float] = mapped_column(Float, nullable=False, default=17.4348)
    longitude: Mapped[float] = mapped_column(Float, nullable=False, default=78.3845)
    organizer: Mapped[str] = mapped_column(String(160), nullable=False, default="SprintX")
    date_line: Mapped[str] = mapped_column(String(160), nullable=False, default="")
    banner_asset: Mapped[str] = mapped_column(String(240), nullable=False, default="")
    qty: Mapped[int] = mapped_column(Integer, nullable=False, default=1)
    base_inr: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    discount_inr: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    gst_inr: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    total_inr: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    promo_code: Mapped[str | None] = mapped_column(String(40), nullable=True)
    payment_method: Mapped[str] = mapped_column(String(80), nullable=False, default="Free RSVP")
    order_id: Mapped[str | None] = mapped_column(String(80), nullable=True)
    # VALID | CHECKED_IN | REFUND_50 | REFUND_100 | REFUNDED | CANCELLED
    status: Mapped[str] = mapped_column(String(24), nullable=False, default="VALID", index=True)
    event_starts_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    cancelled_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    refund_pct: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    refund_amount_inr: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    cancellation_reason: Mapped[str | None] = mapped_column(String(300), nullable=True)
    cancelled_by: Mapped[str | None] = mapped_column(String(24), nullable=True)
    checked_in_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    invoice_emailed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class MentorBookingSync(Base):
    """Persisted 1-on-1 Mentor Booking tracking row synced between Mobile & Admin Portal."""

    __tablename__ = "mentor_booking_sync"
    __table_args__ = (
        CheckConstraint("amount_inr >= 0", name="mnt_bk_amount_non_negative"),
    )

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    booking_ref: Mapped[str] = mapped_column(String(48), nullable=False, unique=True, index=True)
    mentor_id: Mapped[str] = mapped_column(String(64), nullable=False, index=True)
    mentor_name: Mapped[str] = mapped_column(String(160), nullable=False)
    mentor_role: Mapped[str] = mapped_column(String(160), nullable=False, default="")
    mentee_name: Mapped[str] = mapped_column(String(160), nullable=False, default="SprintX User")
    topic: Mapped[str] = mapped_column(String(160), nullable=False, default="Strategy Session")
    slot_date: Mapped[str] = mapped_column(String(32), nullable=False)
    time_label: Mapped[str] = mapped_column(String(40), nullable=False)
    booking_type: Mapped[str] = mapped_column(String(24), nullable=False, default="HOURLY")
    base_inr: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    discount_inr: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    gst_inr: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    amount_inr: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    fee_pct: Mapped[int] = mapped_column(Integer, nullable=False, default=10)
    promo_code: Mapped[str | None] = mapped_column(String(40), nullable=True)
    payment_method: Mapped[str] = mapped_column(String(80), nullable=False, default="UPI (One-Time)")
    meet_link: Mapped[str] = mapped_column(String(300), nullable=False, default="")
    notion_url: Mapped[str] = mapped_column(String(300), nullable=False, default="")
    # CONFIRMED | REFUNDED | CANCELLED
    status: Mapped[str] = mapped_column(String(24), nullable=False, default="CONFIRMED", index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class MentorSlotConfig(Base):
    """Persisted weekly availability configuration for approved & live mentors."""

    __tablename__ = "mentor_slot_configs"

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    mentor_key: Mapped[str] = mapped_column(String(80), nullable=False, unique=True, index=True)
    available_days_json: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    hourly_slots_json: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    full_day_enabled: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )
