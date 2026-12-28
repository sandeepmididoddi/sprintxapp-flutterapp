"""Phase 8: Mentor KYC Verification Applications & Email Outbox Logs.

Revision ID: 0010_mentor_applications_kyc
Revises: 0009_phase7b_autopay_ledger
Create Date: 2026-12-28
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0010_mentor_applications_kyc"
down_revision: str | None = "0009_phase7b_autopay_ledger"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "mentor_applications",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("reference_code", sa.String(length=32), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=True),
        sa.Column("full_name", sa.String(length=160), nullable=False),
        sa.Column("email", sa.String(length=200), nullable=False),
        sa.Column("phone", sa.String(length=32), nullable=False, server_default=""),
        sa.Column("city", sa.String(length=120), nullable=False, server_default="Hyderabad"),
        sa.Column("linkedin_url", sa.String(length=500), nullable=True),
        sa.Column("company_role", sa.String(length=160), nullable=False),
        sa.Column("experience_years", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("tagline", sa.String(length=200), nullable=False, server_default=""),
        sa.Column("bio", sa.Text(), nullable=True),
        sa.Column("specialties_json", sa.JSON(), nullable=False),
        sa.Column("hourly_rate_paise", sa.Integer(), nullable=False, server_default="100000"),
        sa.Column("daily_rate_paise", sa.Integer(), nullable=False, server_default="300000"),
        sa.Column("govt_id_type", sa.String(length=32), nullable=False, server_default="AADHAAR"),
        sa.Column("govt_id_masked", sa.String(length=64), nullable=False, server_default=""),
        sa.Column("govt_id_doc_key", sa.String(length=300), nullable=True),
        sa.Column("govt_id_doc_name", sa.String(length=180), nullable=True),
        sa.Column("education_degree", sa.String(length=160), nullable=False, server_default=""),
        sa.Column("education_institution", sa.String(length=200), nullable=False, server_default=""),
        sa.Column("education_year", sa.String(length=16), nullable=False, server_default=""),
        sa.Column("education_doc_key", sa.String(length=300), nullable=True),
        sa.Column("education_doc_name", sa.String(length=180), nullable=True),
        sa.Column(
            "status",
            sa.String(length=32),
            nullable=False,
            server_default="PENDING_REVIEW",
        ),
        sa.Column("checks_json", sa.JSON(), nullable=False),
        sa.Column("reviewer_notes", sa.Text(), nullable=True),
        sa.Column("reviewed_by", sa.String(length=160), nullable=True),
        sa.Column("reviewed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("approved_mentor_id", sa.Uuid(), nullable=True),
        sa.Column("setup_token_hash", sa.String(length=128), nullable=True),
        sa.Column("setup_token_expires_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint("hourly_rate_paise >= 0", name="mentor_app_hourly_non_negative"),
        sa.CheckConstraint("daily_rate_paise >= 0", name="mentor_app_daily_non_negative"),
        sa.CheckConstraint("experience_years >= 0", name="mentor_app_exp_non_negative"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="SET NULL"),
        sa.ForeignKeyConstraint(["approved_mentor_id"], ["mentor_profiles.id"], ondelete="SET NULL"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("reference_code"),
    )
    op.create_index(
        "ix_mentor_applications_reference_code", "mentor_applications", ["reference_code"]
    )
    op.create_index("ix_mentor_applications_user_id", "mentor_applications", ["user_id"])
    op.create_index("ix_mentor_applications_email", "mentor_applications", ["email"])
    op.create_index("ix_mentor_applications_status", "mentor_applications", ["status"])
    op.create_index(
        "ix_mentor_applications_setup_token_hash", "mentor_applications", ["setup_token_hash"]
    )

    op.create_table(
        "email_logs",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("recipient_email", sa.String(length=200), nullable=False),
        sa.Column("recipient_role", sa.String(length=24), nullable=False, server_default="MENTOR"),
        sa.Column("template_key", sa.String(length=80), nullable=False),
        sa.Column("subject", sa.String(length=260), nullable=False),
        sa.Column("body_preview", sa.Text(), nullable=False),
        sa.Column("status", sa.String(length=24), nullable=False, server_default="PREVIEW_ONLY"),
        sa.Column("related_ref", sa.String(length=64), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_email_logs_recipient_email", "email_logs", ["recipient_email"])
    op.create_index("ix_email_logs_template_key", "email_logs", ["template_key"])
    op.create_index("ix_email_logs_related_ref", "email_logs", ["related_ref"])


def downgrade() -> None:
    op.drop_table("email_logs")
    op.drop_table("mentor_applications")
