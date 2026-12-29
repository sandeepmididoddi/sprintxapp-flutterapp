"""Additive migration 0012: Event/Cohort ticket invoice metadata, email timestamp & map coords."""

import sqlalchemy as sa
from alembic import op

revision = "0012_ticket_invoice_and_map"
down_revision = "0011_tracking_sync"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column(
        "event_ticket_passes",
        sa.Column("booking_kind", sa.String(length=24), nullable=False, server_default="EVENT"),
    )
    op.add_column(
        "event_ticket_passes",
        sa.Column("invoice_number", sa.String(length=48), nullable=False, server_default=""),
    )
    op.add_column(
        "event_ticket_passes",
        sa.Column(
            "attendee_name",
            sa.String(length=160),
            nullable=False,
            server_default="SprintX Guest",
        ),
    )
    op.add_column(
        "event_ticket_passes",
        sa.Column("attendee_email", sa.String(length=220), nullable=False, server_default=""),
    )
    op.add_column(
        "event_ticket_passes",
        sa.Column("latitude", sa.Float(), nullable=False, server_default="17.4348"),
    )
    op.add_column(
        "event_ticket_passes",
        sa.Column("longitude", sa.Float(), nullable=False, server_default="78.3845"),
    )
    op.add_column(
        "event_ticket_passes",
        sa.Column("invoice_emailed_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.create_index(
        op.f("ix_event_ticket_passes_invoice_number"),
        "event_ticket_passes",
        ["invoice_number"],
        unique=False,
    )


def downgrade() -> None:
    op.drop_index(op.f("ix_event_ticket_passes_invoice_number"), table_name="event_ticket_passes")
    op.drop_column("event_ticket_passes", "invoice_emailed_at")
    op.drop_column("event_ticket_passes", "longitude")
    op.drop_column("event_ticket_passes", "latitude")
    op.drop_column("event_ticket_passes", "attendee_email")
    op.drop_column("event_ticket_passes", "attendee_name")
    op.drop_column("event_ticket_passes", "invoice_number")
    op.drop_column("event_ticket_passes", "booking_kind")
