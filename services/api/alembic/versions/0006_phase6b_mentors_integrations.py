"""Phase 6B: Mentors marketplace, availability slots, bookings, and app integrations.

Revision ID: 0006_phase6b_mentors_integrations
Revises: 0005_phase6_events_payments
Create Date: 2026-12-25
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0006_phase6b_mentors_integrations"
down_revision: str | None = "0005_phase6_events_payments"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "mentor_profiles",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("display_name", sa.String(length=160), nullable=False),
        sa.Column("tagline", sa.String(length=180), nullable=False),
        sa.Column("bio", sa.Text(), nullable=True),
        sa.Column("company_role", sa.String(length=120), nullable=False),
        sa.Column("availability_label", sa.String(length=120), nullable=False),
        sa.Column("specialties", sa.JSON(), nullable=False),
        sa.Column("tools_badges", sa.JSON(), nullable=False),
        sa.Column("cover_image_url", sa.String(length=500), nullable=True),
        sa.Column("avatar_url", sa.String(length=500), nullable=True),
        sa.Column("is_verified", sa.Boolean(), nullable=False),
        sa.Column("verified_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("hourly_rate_paise", sa.Integer(), nullable=True),
        sa.Column("daily_rate_paise", sa.Integer(), nullable=True),
        sa.Column("default_duration_label", sa.String(length=32), nullable=False),
        sa.Column("rating_avg", sa.Float(), nullable=False),
        sa.Column("reviews_count", sa.Integer(), nullable=False),
        sa.Column("sessions_count", sa.Integer(), nullable=False),
        sa.Column("is_featured_famous", sa.Boolean(), nullable=False),
        sa.Column("is_known", sa.Boolean(), nullable=False),
        sa.Column("city", sa.String(length=120), nullable=False),
        sa.Column("latitude", sa.Float(), nullable=True),
        sa.Column("longitude", sa.Float(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint(
            "hourly_rate_paise IS NULL OR hourly_rate_paise >= 0",
            name="mentor_hourly_rate_non_negative",
        ),
        sa.CheckConstraint(
            "daily_rate_paise IS NULL OR daily_rate_paise >= 0",
            name="mentor_daily_rate_non_negative",
        ),
        sa.ForeignKeyConstraint(
            ["user_id"], ["users.id"], name="fk_mentor_profiles_user_id_users", ondelete="CASCADE"
        ),
        sa.PrimaryKeyConstraint("id", name="pk_mentor_profiles"),
        sa.UniqueConstraint("user_id", name="uq_mentor_profiles_user_id"),
    )
    op.create_index("ix_mentor_profiles_user_id", "mentor_profiles", ["user_id"])
    op.create_index("ix_mentor_profiles_is_verified", "mentor_profiles", ["is_verified"])
    op.create_index(
        "ix_mentor_profiles_is_featured_famous", "mentor_profiles", ["is_featured_famous"]
    )

    op.create_table(
        "mentor_availability_slots",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("mentor_profile_id", sa.Uuid(), nullable=False),
        sa.Column("slot_date", sa.Date(), nullable=False),
        sa.Column("start_time", sa.String(length=16), nullable=False),
        sa.Column("end_time", sa.String(length=16), nullable=False),
        sa.Column("slot_type", sa.String(length=16), nullable=False),
        sa.Column("status", sa.String(length=16), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(
            ["mentor_profile_id"],
            ["mentor_profiles.id"],
            name="fk_mentor_slots_mentor_profile_id",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_mentor_availability_slots"),
        sa.UniqueConstraint(
            "mentor_profile_id",
            "slot_date",
            "start_time",
            "slot_type",
            name="uq_mentor_slot_window",
        ),
    )
    op.create_index(
        "ix_mentor_availability_slots_mentor_profile_id",
        "mentor_availability_slots",
        ["mentor_profile_id"],
    )
    op.create_index(
        "ix_mentor_availability_slots_slot_date", "mentor_availability_slots", ["slot_date"]
    )
    op.create_index("ix_mentor_availability_slots_status", "mentor_availability_slots", ["status"])

    op.create_table(
        "mentor_bookings",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("mentor_profile_id", sa.Uuid(), nullable=False),
        sa.Column("mentee_user_id", sa.Uuid(), nullable=False),
        sa.Column("slot_id", sa.Uuid(), nullable=False),
        sa.Column("booking_type", sa.String(length=16), nullable=False),
        sa.Column("topic", sa.String(length=160), nullable=False),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column("amount_paise", sa.Integer(), nullable=False),
        sa.Column("platform_fee_percent", sa.Integer(), nullable=False),
        sa.Column("platform_fee_paise", sa.Integer(), nullable=False),
        sa.Column("mentor_payout_paise", sa.Integer(), nullable=False),
        sa.Column("currency", sa.String(length=3), nullable=False),
        sa.Column("idempotency_key", sa.String(length=128), nullable=False),
        sa.Column("razorpay_order_id", sa.String(length=128), nullable=True),
        sa.Column("razorpay_payment_id", sa.String(length=128), nullable=True),
        sa.Column("status", sa.String(length=24), nullable=False),
        sa.Column("remind_one_hour_before", sa.Boolean(), nullable=False),
        sa.Column("calendar_status", sa.String(length=16), nullable=False),
        sa.Column("meet_status", sa.String(length=16), nullable=False),
        sa.Column("notion_status", sa.String(length=16), nullable=False),
        sa.Column("google_event_id", sa.String(length=200), nullable=True),
        sa.Column("meet_link", sa.String(length=500), nullable=True),
        sa.Column("notion_page_id", sa.String(length=200), nullable=True),
        sa.Column("notion_page_url", sa.String(length=500), nullable=True),
        sa.Column("is_preview_links", sa.Boolean(), nullable=False),
        sa.Column("retry_count", sa.Integer(), nullable=False),
        sa.Column("last_integration_error", sa.Text(), nullable=True),
        sa.Column("refund_status", sa.String(length=32), nullable=True),
        sa.Column("refund_amount_paise", sa.Integer(), nullable=True),
        sa.Column("cancelled_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint("amount_paise >= 0", name="mentor_booking_amount_non_negative"),
        sa.CheckConstraint("platform_fee_paise >= 0", name="mentor_booking_fee_non_negative"),
        sa.ForeignKeyConstraint(
            ["mentor_profile_id"],
            ["mentor_profiles.id"],
            name="fk_mentor_bookings_mentor_profile_id",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["mentee_user_id"],
            ["users.id"],
            name="fk_mentor_bookings_mentee_user_id",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["slot_id"],
            ["mentor_availability_slots.id"],
            name="fk_mentor_bookings_slot_id",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_mentor_bookings"),
        sa.UniqueConstraint("idempotency_key", name="uq_mentor_bookings_idempotency_key"),
    )
    op.create_index(
        "ix_mentor_bookings_mentor_profile_id", "mentor_bookings", ["mentor_profile_id"]
    )
    op.create_index("ix_mentor_bookings_mentee_user_id", "mentor_bookings", ["mentee_user_id"])
    op.create_index("ix_mentor_bookings_slot_id", "mentor_bookings", ["slot_id"])
    op.create_index("ix_mentor_bookings_idempotency_key", "mentor_bookings", ["idempotency_key"])
    op.create_index("ix_mentor_bookings_status", "mentor_bookings", ["status"])
    op.create_index("ix_mentor_bookings_created_at", "mentor_bookings", ["created_at"])

    op.create_table(
        "user_app_integrations",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("provider", sa.String(length=32), nullable=False),
        sa.Column("status", sa.String(length=20), nullable=False),
        sa.Column("account_label", sa.String(length=200), nullable=True),
        sa.Column("encrypted_token_ref", sa.String(length=500), nullable=True),
        sa.Column("is_preview_mode", sa.Boolean(), nullable=False),
        sa.Column("last_synced_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["users.id"],
            name="fk_user_app_integrations_user_id",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_user_app_integrations"),
        sa.UniqueConstraint("user_id", "provider", name="uq_user_app_integration_provider"),
    )
    op.create_index("ix_user_app_integrations_user_id", "user_app_integrations", ["user_id"])


def downgrade() -> None:
    op.drop_index("ix_user_app_integrations_user_id", table_name="user_app_integrations")
    op.drop_table("user_app_integrations")
    op.drop_index("ix_mentor_bookings_created_at", table_name="mentor_bookings")
    op.drop_index("ix_mentor_bookings_status", table_name="mentor_bookings")
    op.drop_index("ix_mentor_bookings_idempotency_key", table_name="mentor_bookings")
    op.drop_index("ix_mentor_bookings_slot_id", table_name="mentor_bookings")
    op.drop_index("ix_mentor_bookings_mentee_user_id", table_name="mentor_bookings")
    op.drop_index("ix_mentor_bookings_mentor_profile_id", table_name="mentor_bookings")
    op.drop_table("mentor_bookings")
    op.drop_index("ix_mentor_availability_slots_status", table_name="mentor_availability_slots")
    op.drop_index("ix_mentor_availability_slots_slot_date", table_name="mentor_availability_slots")
    op.drop_index(
        "ix_mentor_availability_slots_mentor_profile_id", table_name="mentor_availability_slots"
    )
    op.drop_table("mentor_availability_slots")
    op.drop_index("ix_mentor_profiles_is_featured_famous", table_name="mentor_profiles")
    op.drop_index("ix_mentor_profiles_is_verified", table_name="mentor_profiles")
    op.drop_index("ix_mentor_profiles_user_id", table_name="mentor_profiles")
    op.drop_table("mentor_profiles")
