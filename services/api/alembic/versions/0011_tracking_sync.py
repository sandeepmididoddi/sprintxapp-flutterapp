"""Phase 9: Cross-Platform Tracking Sync (Event Tickets, Mentor Bookings, Mentor Slot Configs).

Revision ID: 0011_tracking_sync
Revises: 0010_mentor_applications_kyc
Create Date: 2026-12-29
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0011_tracking_sync"
down_revision: str | None = "0010_mentor_applications_kyc"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "event_ticket_passes",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("ticket_code", sa.String(length=48), nullable=False),
        sa.Column("event_id", sa.String(length=64), nullable=False),
        sa.Column("event_title", sa.String(length=200), nullable=False),
        sa.Column("city", sa.String(length=120), nullable=False, server_default="Hyderabad"),
        sa.Column("venue", sa.String(length=220), nullable=False, server_default=""),
        sa.Column("organizer", sa.String(length=160), nullable=False, server_default="SprintX"),
        sa.Column("date_line", sa.String(length=160), nullable=False, server_default=""),
        sa.Column("banner_asset", sa.String(length=240), nullable=False, server_default=""),
        sa.Column("qty", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("base_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("discount_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("gst_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("total_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("promo_code", sa.String(length=40), nullable=True),
        sa.Column("payment_method", sa.String(length=80), nullable=False, server_default="Free RSVP"),
        sa.Column("order_id", sa.String(length=80), nullable=True),
        sa.Column("status", sa.String(length=24), nullable=False, server_default="VALID"),
        sa.Column("checked_in_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint("qty >= 1", name="evt_pass_qty_positive"),
        sa.CheckConstraint("total_inr >= 0", name="evt_pass_total_non_negative"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("ticket_code"),
    )
    op.create_index("ix_event_ticket_passes_ticket_code", "event_ticket_passes", ["ticket_code"])
    op.create_index("ix_event_ticket_passes_event_id", "event_ticket_passes", ["event_id"])
    op.create_index("ix_event_ticket_passes_status", "event_ticket_passes", ["status"])

    op.create_table(
        "mentor_booking_sync",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("booking_ref", sa.String(length=48), nullable=False),
        sa.Column("mentor_id", sa.String(length=64), nullable=False),
        sa.Column("mentor_name", sa.String(length=160), nullable=False),
        sa.Column("mentor_role", sa.String(length=160), nullable=False, server_default=""),
        sa.Column("mentee_name", sa.String(length=160), nullable=False, server_default="SprintX User"),
        sa.Column("topic", sa.String(length=160), nullable=False, server_default="Strategy Session"),
        sa.Column("slot_date", sa.String(length=32), nullable=False),
        sa.Column("time_label", sa.String(length=40), nullable=False),
        sa.Column("booking_type", sa.String(length=24), nullable=False, server_default="HOURLY"),
        sa.Column("base_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("discount_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("gst_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("amount_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("fee_pct", sa.Integer(), nullable=False, server_default="10"),
        sa.Column("promo_code", sa.String(length=40), nullable=True),
        sa.Column("payment_method", sa.String(length=80), nullable=False, server_default="UPI (One-Time)"),
        sa.Column("meet_link", sa.String(length=300), nullable=False, server_default=""),
        sa.Column("notion_url", sa.String(length=300), nullable=False, server_default=""),
        sa.Column("status", sa.String(length=24), nullable=False, server_default="CONFIRMED"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint("amount_inr >= 0", name="mnt_bk_amount_non_negative"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("booking_ref"),
    )
    op.create_index("ix_mentor_booking_sync_booking_ref", "mentor_booking_sync", ["booking_ref"])
    op.create_index("ix_mentor_booking_sync_mentor_id", "mentor_booking_sync", ["mentor_id"])
    op.create_index("ix_mentor_booking_sync_status", "mentor_booking_sync", ["status"])

    op.create_table(
        "mentor_slot_configs",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("mentor_key", sa.String(length=80), nullable=False),
        sa.Column("available_days_json", sa.JSON(), nullable=False),
        sa.Column("hourly_slots_json", sa.JSON(), nullable=False),
        sa.Column("full_day_enabled", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("mentor_key"),
    )
    op.create_index("ix_mentor_slot_configs_mentor_key", "mentor_slot_configs", ["mentor_key"])


def downgrade() -> None:
    op.drop_table("mentor_slot_configs")
    op.drop_table("mentor_booking_sync")
    op.drop_table("event_ticket_passes")
