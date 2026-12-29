"""SQLAlchemy ORM models for Phase 10: RBI-Compliant Tokenized Payment Methods & Billing Hub.

STRICT RBI CoFT GUARANTEE:
- NO full card numbers (PAN) or CVV columns exist anywhere in this schema!
- Only gateway token references (`token_ref`), network brand, `last4`, expiry & explicit consent timestamps.
"""

import uuid
from datetime import datetime

from sqlalchemy import JSON, Boolean, DateTime, Integer, String, Uuid
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base
from app.models.identity import utc_now


class UserBillingProfile(Base):
    """Per-user billing country, currency preference & optional GSTIN."""

    __tablename__ = "user_billing_profiles"

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    owner_key: Mapped[str] = mapped_column(String(128), nullable=False, unique=True, index=True)
    country_code: Mapped[str] = mapped_column(String(8), nullable=False, default="IN")
    country_name: Mapped[str] = mapped_column(String(80), nullable=False, default="India")
    currency_code: Mapped[str] = mapped_column(String(8), nullable=False, default="INR")
    billing_name: Mapped[str] = mapped_column(String(160), nullable=False, default="SprintX Guest")
    billing_email: Mapped[str] = mapped_column(String(220), nullable=False, default="")
    gstin_optional: Mapped[str | None] = mapped_column(String(32), nullable=True)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class SavedPaymentMethod(Base):
    """Tokenized payment instrument metadata ONLY — zero raw PAN/CVV ever stored."""

    __tablename__ = "saved_payment_methods"

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    owner_key: Mapped[str] = mapped_column(String(128), nullable=False, index=True)
    # CARD | UPI | WALLET
    method_type: Mapped[str] = mapped_column(String(16), nullable=False, default="CARD")
    # PREVIEW | RAZORPAY
    provider: Mapped[str] = mapped_column(String(24), nullable=False, default="PREVIEW")
    token_ref: Mapped[str] = mapped_column(String(128), nullable=False, unique=True, index=True)
    # VISA | MASTERCARD | RUPAY | AMEX | GPAY | PHONEPE | PAYTM | BHIM | AMAZON_PAY | MOBIKWIK
    network_brand: Mapped[str] = mapped_column(String(32), nullable=False, default="VISA")
    # DEBIT | CREDIT | NULL
    card_type: Mapped[str | None] = mapped_column(String(16), nullable=True)
    # Masked display only, e.g. "**** 7258" or "founder@okaxis"
    masked_identifier: Mapped[str] = mapped_column(String(80), nullable=False)
    last4: Mapped[str | None] = mapped_column(String(4), nullable=True)
    holder_name: Mapped[str] = mapped_column(String(160), nullable=False, default="")
    expiry_month: Mapped[int | None] = mapped_column(Integer, nullable=True)
    expiry_year: Mapped[int | None] = mapped_column(Integer, nullable=True)
    is_default: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    # ACTIVE | REVOKED
    status: Mapped[str] = mapped_column(String(16), nullable=False, default="ACTIVE", index=True)
    rbi_consent_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    consent_version: Mapped[str] = mapped_column(String(24), nullable=False, default="RBI-CoFT-v1")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    revoked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)


class PaymentMethodAuditLog(Base):
    """Immutable compliance trail for card token creation, default switch & revocation."""

    __tablename__ = "payment_method_audit_logs"

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    owner_key: Mapped[str] = mapped_column(String(128), nullable=False, index=True)
    method_id: Mapped[str | None] = mapped_column(String(64), nullable=True, index=True)
    # TOKEN_CREATED | SET_DEFAULT | LABEL_EDITED | TOKEN_REVOKED | BILLING_UPDATED
    action: Mapped[str] = mapped_column(String(32), nullable=False, index=True)
    metadata_json: Mapped[dict] = mapped_column(JSON, nullable=False, default=dict)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)

