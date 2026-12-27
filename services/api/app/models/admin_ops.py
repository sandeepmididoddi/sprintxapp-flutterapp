"""SQLAlchemy ORM models for Phase 6C Admin Operations.

Includes:
- Discounts & Offers with 2 explicit scopes (`MEMBERSHIP` vs `MENTORS_EVENTS_OTHER`)
- Editable versioned Policy Documents (Privacy Policy, Terms, Safety & Abuse)
- User Moderation Audit Trail & Hidden 90-Day Snapshot Archive (admin-internal only)
"""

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
    Text,
    Uuid,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base
from app.models.identity import utc_now


class OfferScope(enum.StrEnum):
    MEMBERSHIP = "MEMBERSHIP"
    MENTORS_EVENTS_OTHER = "MENTORS_EVENTS_OTHER"


class DiscountKind(enum.StrEnum):
    PERCENT = "PERCENT"
    FLAT_PAISE = "FLAT_PAISE"


class ModerationAction(enum.StrEnum):
    WARN = "WARN"
    SUSPEND = "SUSPEND"
    FORCE_REMOVE = "FORCE_REMOVE"
    DELETE_ACCOUNT = "DELETE_ACCOUNT"
    RESTORE = "RESTORE"


class OfferDiscount(Base):
    __tablename__ = "offers_discounts"
    __table_args__ = (
        CheckConstraint("value >= 0", name="offer_value_non_negative"),
    )

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    title: Mapped[str] = mapped_column(String(160), nullable=False)
    promo_code: Mapped[str] = mapped_column(String(64), nullable=False, unique=True, index=True)
    scope: Mapped[OfferScope] = mapped_column(
        Enum(OfferScope, name="offer_scope", native_enum=False),
        nullable=False,
        default=OfferScope.MEMBERSHIP,
        index=True,
    )
    discount_kind: Mapped[DiscountKind] = mapped_column(
        Enum(DiscountKind, name="discount_kind", native_enum=False),
        nullable=False,
        default=DiscountKind.PERCENT,
    )
    # Percentage (e.g. 20 => 20%) or integer paise (e.g. 20000 => ₹200)
    value: Mapped[int] = mapped_column(Integer, nullable=False)
    max_uses: Mapped[int | None] = mapped_column(Integer, nullable=True)
    used_count: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True, index=True)
    valid_until: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=utc_now
    )


class PolicyDocument(Base):
    __tablename__ = "policy_documents"

    key: Mapped[str] = mapped_column(String(64), primary_key=True)
    title: Mapped[str] = mapped_column(String(160), nullable=False)
    content: Mapped[str] = mapped_column(Text, nullable=False)
    version: Mapped[str] = mapped_column(String(32), nullable=False, default="1.0")
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=utc_now, onupdate=utc_now
    )


class UserModerationAudit(Base):
    __tablename__ = "user_moderation_audit"

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    target_user_id: Mapped[uuid.UUID] = mapped_column(
        Uuid(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    actor_admin_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid(as_uuid=True),
        ForeignKey("users.id", ondelete="SET NULL"),
        nullable=True,
    )
    action: Mapped[ModerationAction] = mapped_column(
        Enum(ModerationAction, name="moderation_action", native_enum=False),
        nullable=False,
        index=True,
    )
    reason: Mapped[str] = mapped_column(Text, nullable=False)
    report_ref: Mapped[str | None] = mapped_column(String(128), nullable=True)
    suspend_days: Mapped[int | None] = mapped_column(Integer, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=utc_now, index=True
    )


class ArchivedUserSnapshot(Base):
    """Hidden immutable snapshot retained for 90 days after enforcement actions."""

    __tablename__ = "archived_user_snapshots"

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), nullable=False, index=True)
    action: Mapped[ModerationAction] = mapped_column(
        Enum(ModerationAction, name="archived_snapshot_action", native_enum=False),
        nullable=False,
    )
    reason: Mapped[str] = mapped_column(Text, nullable=False)
    last_state_json: Mapped[dict[str, object]] = mapped_column(JSON, nullable=False, default=dict)
    retention_until: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, index=True
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=utc_now
    )
