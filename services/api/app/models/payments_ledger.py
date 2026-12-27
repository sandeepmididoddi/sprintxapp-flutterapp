"""SQLAlchemy ORM models for Phase 7B AutoPay Mandates & Real-Time Payment Ledger (INR Rupees)."""

import enum
import uuid
from datetime import datetime

from sqlalchemy import (
    JSON,
    Boolean,
    CheckConstraint,
    DateTime,
    Enum,
    ForeignKey,
    Integer,
    String,
    Uuid,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base
from app.models.identity import utc_now


class MandateRail(enum.StrEnum):
    UPI_AUTOPAY = "UPI_AUTOPAY"
    CARD_SI = "CARD_SI"


class MandateStatus(enum.StrEnum):
    CREATED = "CREATED"
    PENDING = "PENDING"
    ACTIVE = "ACTIVE"
    PAUSED = "PAUSED"
    PAST_DUE = "PAST_DUE"
    CANCELLED = "CANCELLED"
    EXPIRED = "EXPIRED"
    FAILED = "FAILED"


class LedgerOrderStatus(enum.StrEnum):
    OPEN = "OPEN"
    IN_PROGRESS = "IN_PROGRESS"
    PENDING = "PENDING"
    COMPLETED = "COMPLETED"
    FAILED = "FAILED"
    CANCELLED = "CANCELLED"
    REFUNDED = "REFUNDED"


class PaymentMandate(Base):
    __tablename__ = "payment_mandates"
    __table_args__ = (
        CheckConstraint("max_amount_inr >= 0", name="mandate_max_amount_non_negative"),
    )

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(
        Uuid(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    provider: Mapped[str] = mapped_column(String(32), nullable=False, default="PREVIEW")
    provider_mandate_id: Mapped[str | None] = mapped_column(String(128), nullable=True, index=True)
    rail: Mapped[MandateRail] = mapped_column(
        Enum(MandateRail, name="mandate_rail", native_enum=False),
        nullable=False,
        default=MandateRail.UPI_AUTOPAY,
    )
    app_or_brand: Mapped[str] = mapped_column(String(32), nullable=False, default="GPAY")
    max_amount_inr: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    frequency: Mapped[str] = mapped_column(String(16), nullable=False, default="MONTHLY")
    status: Mapped[MandateStatus] = mapped_column(
        Enum(MandateStatus, name="mandate_status", native_enum=False),
        nullable=False,
        default=MandateStatus.CREATED,
        index=True,
    )
    next_charge_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    retry_count: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=utc_now
    )
    cancelled_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)


class PaymentOrderLedger(Base):
    __tablename__ = "payment_orders_ledger"
    __table_args__ = (
        CheckConstraint("total_inr >= 0", name="ledger_total_non_negative"),
    )

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    idempotency_key: Mapped[str] = mapped_column(
        String(128), nullable=False, unique=True, index=True
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        Uuid(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    mandate_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid(as_uuid=True), ForeignKey("payment_mandates.id", ondelete="SET NULL"), nullable=True
    )
    purpose: Mapped[str] = mapped_column(String(32), nullable=False, default="MEMBERSHIP")
    reference_code: Mapped[str] = mapped_column(String(64), nullable=False, default="pro")
    base_amount_inr: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    discount_inr: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    gst_inr: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    total_inr: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    is_autopay: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    status: Mapped[LedgerOrderStatus] = mapped_column(
        Enum(LedgerOrderStatus, name="ledger_order_status", native_enum=False),
        nullable=False,
        default=LedgerOrderStatus.OPEN,
        index=True,
    )
    provider: Mapped[str] = mapped_column(String(32), nullable=False, default="PREVIEW")
    provider_order_id: Mapped[str | None] = mapped_column(String(128), nullable=True)
    failure_code: Mapped[str | None] = mapped_column(String(64), nullable=True)
    failure_reason: Mapped[str | None] = mapped_column(String(240), nullable=True)
    latency_ms: Mapped[int | None] = mapped_column(Integer, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=utc_now
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=utc_now, onupdate=utc_now
    )


class PaymentWebhookLog(Base):
    __tablename__ = "payment_webhook_logs"

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    event_id: Mapped[str] = mapped_column(String(128), nullable=False, unique=True, index=True)
    provider: Mapped[str] = mapped_column(String(32), nullable=False, default="RAZORPAY")
    event_type: Mapped[str] = mapped_column(String(64), nullable=False)
    signature_valid: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    raw_payload_json: Mapped[dict] = mapped_column(JSON, nullable=False, default=dict)
    processed_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=utc_now
    )
