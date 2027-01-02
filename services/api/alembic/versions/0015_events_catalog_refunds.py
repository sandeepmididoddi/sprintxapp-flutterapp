"""Additive migration 0015: live catalog_events table & BookMyShow refund policy columns."""

import sqlalchemy as sa
from alembic import op

revision = "0015_events_catalog_refunds"
down_revision = "0014_social_feed_cursor"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "catalog_events",
        sa.Column("id", sa.String(length=64), primary_key=True, nullable=False),
        sa.Column("title", sa.String(length=200), nullable=False),
        sa.Column("date_line", sa.String(length=160), nullable=False, server_default=""),
        sa.Column("starts_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("ends_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("venue", sa.String(length=220), nullable=False, server_default=""),
        sa.Column("city", sa.String(length=120), nullable=False, server_default="Hyderabad"),
        sa.Column("latitude", sa.Float(), nullable=False, server_default="17.4348"),
        sa.Column("longitude", sa.Float(), nullable=False, server_default="78.3845"),
        sa.Column("organizer", sa.String(length=160), nullable=False, server_default="SprintX"),
        sa.Column(
            "organizer_role",
            sa.String(length=160),
            nullable=False,
            server_default="Verified Ecosystem Host",
        ),
        sa.Column("price_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("about", sa.Text(), nullable=False, server_default=""),
        sa.Column(
            "banner_asset",
            sa.String(length=240),
            nullable=False,
            server_default="assets/images/event_ai_robotics.jpg",
        ),
        sa.Column("custom_cover_url", sa.String(length=500), nullable=True),
        sa.Column("total_seats", sa.Integer(), nullable=False, server_default="100"),
        sa.Column("available_seats", sa.Integer(), nullable=False, server_default="100"),
        sa.Column("attendee_count", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("tags_json", sa.JSON(), nullable=False, server_default="[]"),
        sa.Column("accent_hex", sa.String(length=16), nullable=False, server_default="#7C3AED"),
        sa.Column("booking_kind", sa.String(length=24), nullable=False, server_default="EVENT"),
        sa.Column("status", sa.String(length=24), nullable=False, server_default="PUBLISHED"),
        sa.Column("cancellation_reason", sa.String(length=300), nullable=True),
        sa.Column("cancelled_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.CheckConstraint("price_inr >= 0", name="cat_evt_price_non_negative"),
        sa.CheckConstraint("total_seats >= 1", name="cat_evt_total_seats_positive"),
        sa.CheckConstraint("available_seats >= 0", name="cat_evt_avail_seats_non_negative"),
    )
    op.create_index("ix_catalog_events_starts_at", "catalog_events", ["starts_at"])
    op.create_index("ix_catalog_events_city", "catalog_events", ["city"])
    op.create_index("ix_catalog_events_status", "catalog_events", ["status"])

    # Additive refund-tracking columns on event_ticket_passes (cloud Postgres safe)
    op.add_column(
        "event_ticket_passes",
        sa.Column("event_starts_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.add_column(
        "event_ticket_passes",
        sa.Column("cancelled_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.add_column(
        "event_ticket_passes",
        sa.Column("refund_pct", sa.Integer(), nullable=False, server_default="0"),
    )
    op.add_column(
        "event_ticket_passes",
        sa.Column("refund_amount_inr", sa.Integer(), nullable=False, server_default="0"),
    )
    op.add_column(
        "event_ticket_passes",
        sa.Column("cancellation_reason", sa.String(length=300), nullable=True),
    )
    op.add_column(
        "event_ticket_passes",
        sa.Column("cancelled_by", sa.String(length=24), nullable=True),
    )


def downgrade() -> None:
    op.drop_column("event_ticket_passes", "cancelled_by")
    op.drop_column("event_ticket_passes", "cancellation_reason")
    op.drop_column("event_ticket_passes", "refund_amount_inr")
    op.drop_column("event_ticket_passes", "refund_pct")
    op.drop_column("event_ticket_passes", "cancelled_at")
    op.drop_column("event_ticket_passes", "event_starts_at")
    op.drop_index("ix_catalog_events_status", table_name="catalog_events")
    op.drop_index("ix_catalog_events_city", table_name="catalog_events")
    op.drop_index("ix_catalog_events_starts_at", table_name="catalog_events")
    op.drop_table("catalog_events")
