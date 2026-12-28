"""SQLAlchemy ORM models for Mentor KYC Applications & Transactional Email Logs."""

import enum
import uuid
from datetime import datetime

from sqlalchemy import (
    JSON,
    CheckConstraint,
    DateTime,
    ForeignKey,
    Integer,
    String,
    Text,
    Uuid,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base
from app.models.identity import utc_now


class MentorApplicationStatus(enum.StrEnum):
    PENDING_REVIEW = "PENDING_REVIEW"
    UNDER_REVIEW = "UNDER_REVIEW"
    CHANGES_REQUESTED = "CHANGES_REQUESTED"
    REJECTED = "REJECTED"
    APPROVED = "APPROVED"
    LIVE = "LIVE"


class GovtIdType(enum.StrEnum):
    AADHAAR = "AADHAAR"
    PAN = "PAN"
    PASSPORT = "PASSPORT"
    DRIVING_LICENSE = "DRIVING_LICENSE"


class MentorApplication(Base):
    """Stores full mentor onboarding submission + masked KYC & education metadata."""

    __tablename__ = "mentor_applications"
    __table_args__ = (
        CheckConstraint("hourly_rate_paise >= 0", name="mentor_app_hourly_non_negative"),
        CheckConstraint("daily_rate_paise >= 0", name="mentor_app_daily_non_negative"),
        CheckConstraint("experience_years >= 0", name="mentor_app_exp_non_negative"),
    )

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    reference_code: Mapped[str] = mapped_column(String(32), nullable=False, unique=True, index=True)
    user_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid(as_uuid=True),
        ForeignKey("users.id", ondelete="SET NULL"),
        nullable=True,
        index=True,
    )

    # Step 1 — Identity & Contact
    full_name: Mapped[str] = mapped_column(String(160), nullable=False)
    email: Mapped[str] = mapped_column(String(200), nullable=False, index=True)
    phone: Mapped[str] = mapped_column(String(32), nullable=False, default="")
    city: Mapped[str] = mapped_column(String(120), nullable=False, default="Hyderabad")
    linkedin_url: Mapped[str | None] = mapped_column(String(500), nullable=True)

    # Step 2 — Expertise & Proposed INR Rates (stored strictly in integer paise)
    company_role: Mapped[str] = mapped_column(String(160), nullable=False)
    experience_years: Mapped[int] = mapped_column(Integer, nullable=False, default=1)
    tagline: Mapped[str] = mapped_column(String(200), nullable=False, default="")
    bio: Mapped[str | None] = mapped_column(Text, nullable=True)
    specialties_json: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    hourly_rate_paise: Mapped[int] = mapped_column(Integer, nullable=False, default=100000)
    daily_rate_paise: Mapped[int] = mapped_column(Integer, nullable=False, default=300000)

    # Step 3 — Govt ID (masked ONLY; raw full ID never stored!) & Education Verification
    govt_id_type: Mapped[str] = mapped_column(String(32), nullable=False, default="AADHAAR")
    govt_id_masked: Mapped[str] = mapped_column(String(64), nullable=False, default="")
    govt_id_doc_key: Mapped[str | None] = mapped_column(String(300), nullable=True)
    govt_id_doc_name: Mapped[str | None] = mapped_column(String(180), nullable=True)

    education_degree: Mapped[str] = mapped_column(String(160), nullable=False, default="")
    education_institution: Mapped[str] = mapped_column(String(200), nullable=False, default="")
    education_year: Mapped[str] = mapped_column(String(16), nullable=False, default="")
    education_doc_key: Mapped[str | None] = mapped_column(String(300), nullable=True)
    education_doc_name: Mapped[str | None] = mapped_column(String(180), nullable=True)

    # Review state & Admin verification checklist
    status: Mapped[str] = mapped_column(
        String(32),
        nullable=False,
        default=MentorApplicationStatus.PENDING_REVIEW.value,
        index=True,
    )
    checks_json: Mapped[dict[str, bool]] = mapped_column(
        JSON,
        nullable=False,
        default=lambda: {
            "id_name_match": False,
            "id_doc_valid": False,
            "edu_verified": False,
            "profile_authentic": False,
        },
    )
    reviewer_notes: Mapped[str | None] = mapped_column(Text, nullable=True)
    reviewed_by: Mapped[str | None] = mapped_column(String(160), nullable=True)
    reviewed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)

    # Post-approval Mentor promotion + setup link token (SHA-256 hash ONLY)
    approved_mentor_id: Mapped[uuid.UUID | None] = mapped_column(
        Uuid(as_uuid=True),
        ForeignKey("mentor_profiles.id", ondelete="SET NULL"),
        nullable=True,
    )
    setup_token_hash: Mapped[str | None] = mapped_column(String(128), nullable=True, index=True)
    setup_token_expires_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )

    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now
    )


class EmailLog(Base):
    """Audit & dev-preview outbox log for transactional Mentor & Admin emails."""

    __tablename__ = "email_logs"

    id: Mapped[uuid.UUID] = mapped_column(Uuid(as_uuid=True), primary_key=True, default=uuid.uuid4)
    recipient_email: Mapped[str] = mapped_column(String(200), nullable=False, index=True)
    recipient_role: Mapped[str] = mapped_column(String(24), nullable=False, default="MENTOR")
    template_key: Mapped[str] = mapped_column(String(80), nullable=False, index=True)
    subject: Mapped[str] = mapped_column(String(260), nullable=False)
    body_preview: Mapped[str] = mapped_column(Text, nullable=False)
    status: Mapped[str] = mapped_column(String(24), nullable=False, default="PREVIEW_ONLY")
    related_ref: Mapped[str | None] = mapped_column(String(64), nullable=True, index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now)
