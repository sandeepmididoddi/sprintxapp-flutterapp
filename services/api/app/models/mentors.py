"""SQLAlchemy ORM models for Phase 6B Mentors Marketplace, Booking & Integrations."""

import enum
import uuid
from datetime import date, datetime

from sqlalchemy import (
    JSON,
    Boolean,
    CheckConstraint,
    Date,
    DateTime,
    Enum,
    Float,
    ForeignKey,
    Integer,
    String,
    Text,
    UniqueConstraint,
    Uuid,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base
from app.models.identity import utc_now


class SlotType(enum.StrEnum):
    HOURLY = "HOURLY"
    FULL_DAY = "FULL_DAY"


class SlotStatus(enum.StrEnum):
    OPEN = "OPEN"
    HELD = "HELD"
    BOOKED = "BOOKED"
    BLOCKED = "BLOCKED"


class MentorBookingStatus(enum.StrEnum):
    PENDING_PAYMENT = "PENDING_PAYMENT"
    CONFIRMED = "CONFIRMED"
    CANCELLED = "CANCELLED"
    COMPLETED = "COMPLETED"
    REFUNDED = "REFUNDED"


class IntegrationProvider(enum.StrEnum):
    GOOGLE_CALENDAR = "google_calendar"
    GOOGLE_MEET = "google_meet"
    NOTION = "notion"


class IntegrationStatus(enum.StrEnum):
    CONNECTED = "CONNECTED"
    NOT_CONNECTED = "NOT_CONNECTED"
    ERROR = "ERROR"


class SyncJobStatus(enum.StrEnum):
    NOT_REQUIRED = "NOT_REQUIRED"
    PENDING = "PENDING"
    SYNCED = "SYNCED"
    READY = "READY"
    FAILED = "FAILED"


class MentorProfile(Base):
    __tablename__ = "mentor_profiles"
    __table_args__ = (
        CheckConstraint(
            "hourly_rate_paise IS NULL OR hourly_rate_paise >= 0",
            name="mentor_hourly_rate_non_negative",
        ),
        CheckConstraint(
            "daily_rate_paise IS NULL OR daily_rate_paise >= 0",
            name="mentor_daily_rate_non_negative",
        ),
    )

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(
        Uuid(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        unique=True,
        index=True,
    )
    display_name: Mapped[str] = mapped_column(String(160), nullable=False)
    tagline: Mapped[str] = mapped_column(String(180), nullable=False)
    bio: Mapped[str | None] = mapped_column(Text, nullable=True)
    company_role: Mapped[str] = mapped_column(String(120), nullable=False)
    availability_label: Mapped[str] = mapped_column(
        String(120), nullable=False, default="Open for mentorship"
    )
    specialties: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    tools_badges: Mapped[list[str]] = mapped_column(
        JSON, nullable=False, default=lambda: ["google_meet", "google_calendar"]
    )
    cover_image_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    avatar_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    is_verified: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False, index=True)
    verified_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    hourly_rate_paise: Mapped[int | None] = mapped_column(Integer, nullable=True)
    daily_rate_paise: Mapped[int | None] = mapped_column(Integer, nullable=True)
    default_duration_label: Mapped[str] = mapped_column(
        String(32), nullable=False, default="60 min"
    )
    rating_avg: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    reviews_count: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    sessions_count: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    is_featured_famous: Mapped[bool] = mapped_column(
        Boolean, nullable=False, default=False, index=True
    )
    is_known: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    city: Mapped[str] = mapped_column(String(120), nullable=False, default="Hyderabad")
    latitude: Mapped[float | None] = mapped_column(Float, nullable=True)
    longitude: Mapped[float | None] = mapped_column(Float, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=utc_now
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=utc_now, onupdate=utc_now
    )


class MentorAvailabilitySlot(Base):
    __tablename__ = "mentor_availability_slots"
    __table_args__ = (
        UniqueConstraint(
            "mentor_profile_id",
            "slot_date",
            "start_time",
            "slot_type",
            name="uq_mentor_slot_window",
        ),
    )

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    mentor_profile_id: Mapped[uuid.UUID] = mapped_column(
        Uuid(as_uuid=True),
        ForeignKey("mentor_profiles.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    slot_date: Mapped[date] = mapped_column(Date, nullable=False, index=True)
    start_time: Mapped[str] = mapped_column(String(16), nullable=False)
    end_time: Mapped[str] = mapped_column(String(16), nullable=False)
    slot_type: Mapped[SlotType] = mapped_column(
        Enum(SlotType, name="mentor_slot_type", native_enum=False),
        nullable=False,
        default=SlotType.HOURLY,
    )
    status: Mapped[SlotStatus] = mapped_column(
        Enum(SlotStatus, name="mentor_slot_status", native_enum=False),
        nullable=False,
        default=SlotStatus.OPEN,
        index=True,
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=utc_now
    )


class MentorBooking(Base):
    __tablename__ = "mentor_bookings"
    __table_args__ = (
        CheckConstraint("amount_paise >= 0", name="mentor_booking_amount_non_negative"),
        CheckConstraint("platform_fee_paise >= 0", name="mentor_booking_fee_non_negative"),
    )

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    mentor_profile_id: Mapped[uuid.UUID] = mapped_column(
        Uuid(as_uuid=True),
        ForeignKey("mentor_profiles.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    mentee_user_id: Mapped[uuid.UUID] = mapped_column(
        Uuid(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    slot_id: Mapped[uuid.UUID] = mapped_column(
        Uuid(as_uuid=True),
        ForeignKey("mentor_availability_slots.id", ondelete="RESTRICT"),
        nullable=False,
        index=True,
    )
    booking_type: Mapped[SlotType] = mapped_column(
        Enum(SlotType, name="mentor_booking_type", native_enum=False),
        nullable=False,
        default=SlotType.HOURLY,
    )
    topic: Mapped[str] = mapped_column(String(160), nullable=False)
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)
    amount_paise: Mapped[int] = mapped_column(Integer, nullable=False)
    platform_fee_percent: Mapped[int] = mapped_column(Integer, nullable=False, default=10)
    platform_fee_paise: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    mentor_payout_paise: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    currency: Mapped[str] = mapped_column(String(3), nullable=False, default="INR")
    idempotency_key: Mapped[str] = mapped_column(
        String(128), nullable=False, unique=True, index=True
    )
    razorpay_order_id: Mapped[str | None] = mapped_column(String(128), nullable=True)
    razorpay_payment_id: Mapped[str | None] = mapped_column(String(128), nullable=True)
    status: Mapped[MentorBookingStatus] = mapped_column(
        Enum(MentorBookingStatus, name="mentor_booking_status", native_enum=False),
        nullable=False,
        default=MentorBookingStatus.PENDING_PAYMENT,
        index=True,
    )
    remind_one_hour_before: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)

    # Decoupled third-party integration sync statuses (payment never rolls back on hiccups)
    calendar_status: Mapped[SyncJobStatus] = mapped_column(
        Enum(SyncJobStatus, name="mentor_calendar_status", native_enum=False),
        nullable=False,
        default=SyncJobStatus.PENDING,
    )
    meet_status: Mapped[SyncJobStatus] = mapped_column(
        Enum(SyncJobStatus, name="mentor_meet_status", native_enum=False),
        nullable=False,
        default=SyncJobStatus.PENDING,
    )
    notion_status: Mapped[SyncJobStatus] = mapped_column(
        Enum(SyncJobStatus, name="mentor_notion_status", native_enum=False),
        nullable=False,
        default=SyncJobStatus.PENDING,
    )
    google_event_id: Mapped[str | None] = mapped_column(String(200), nullable=True)
    meet_link: Mapped[str | None] = mapped_column(String(500), nullable=True)
    notion_page_id: Mapped[str | None] = mapped_column(String(200), nullable=True)
    notion_page_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    is_preview_links: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    retry_count: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    last_integration_error: Mapped[str | None] = mapped_column(Text, nullable=True)
    refund_status: Mapped[str | None] = mapped_column(String(32), nullable=True)
    refund_amount_paise: Mapped[int | None] = mapped_column(Integer, nullable=True)
    cancelled_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=utc_now, index=True
    )


class UserAppIntegration(Base):
    __tablename__ = "user_app_integrations"
    __table_args__ = (
        UniqueConstraint("user_id", "provider", name="uq_user_app_integration_provider"),
    )

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(
        Uuid(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    provider: Mapped[IntegrationProvider] = mapped_column(
        Enum(IntegrationProvider, name="integration_provider", native_enum=False),
        nullable=False,
    )
    status: Mapped[IntegrationStatus] = mapped_column(
        Enum(IntegrationStatus, name="integration_status", native_enum=False),
        nullable=False,
        default=IntegrationStatus.NOT_CONNECTED,
    )
    account_label: Mapped[str | None] = mapped_column(String(200), nullable=True)
    encrypted_token_ref: Mapped[str | None] = mapped_column(String(500), nullable=True)
    is_preview_mode: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    last_synced_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=utc_now, onupdate=utc_now
    )
