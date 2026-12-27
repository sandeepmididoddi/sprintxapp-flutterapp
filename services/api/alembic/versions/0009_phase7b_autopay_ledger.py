"""Phase 7B: AutoPay Mandates, Real-Time Payment Ledger & Webhook Dedupe Logs.

Revision ID: 0009_phase7b_autopay_ledger
Revises: 0008_phase7_membership_plans
Create Date: 2026-12-28
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0009_phase7b_autopay_ledger"
down_revision: str | None = "0008_phase7_membership_plans"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "payment_mandates",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("provider", sa.String(length=32), nullable=False, server_default="PREVIEW"),
        sa.Column("provider_mandate_id", sa.String(length=128), nullable=True),
        sa.Column("rail", sa.String(length=24), nullable=False),
        sa.Column("app_or_brand", sa.String(length=32), nullable=False),
        sa.Column("max_amount_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("frequency", sa.String(length=16), nullable=False, server_default="MONTHLY"),
        sa.Column("status", sa.String(length=24), nullable=False),
        sa.Column("next_charge_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("retry_count", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("cancelled_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint("max_amount_inr >= 0", name="mandate_max_amount_non_negative"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_payment_mandates_user_id", "payment_mandates", ["user_id"])
    op.create_index("ix_payment_mandates_status", "payment_mandates", ["status"])
    op.create_index(
        "ix_payment_mandates_provider_mandate_id", "payment_mandates", ["provider_mandate_id"]
    )

    op.create_table(
        "payment_orders_ledger",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("idempotency_key", sa.String(length=128), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("mandate_id", sa.Uuid(), nullable=True),
        sa.Column("purpose", sa.String(length=32), nullable=False, server_default="MEMBERSHIP"),
        sa.Column("reference_code", sa.String(length=64), nullable=False, server_default="pro"),
        sa.Column("base_amount_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("discount_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("gst_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("total_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("is_autopay", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column("status", sa.String(length=24), nullable=False),
        sa.Column("provider", sa.String(length=32), nullable=False, server_default="PREVIEW"),
        sa.Column("provider_order_id", sa.String(length=128), nullable=True),
        sa.Column("failure_code", sa.String(length=64), nullable=True),
        sa.Column("failure_reason", sa.String(length=240), nullable=True),
        sa.Column("latency_ms", sa.Integer(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint("total_inr >= 0", name="ledger_total_non_negative"),
        sa.ForeignKeyConstraint(["mandate_id"], ["payment_mandates.id"], ondelete="SET NULL"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("idempotency_key"),
    )
    op.create_index(
        "ix_payment_orders_ledger_idempotency_key",
        "payment_orders_ledger",
        ["idempotency_key"],
        unique=True,
    )
    op.create_index("ix_payment_orders_ledger_user_id", "payment_orders_ledger", ["user_id"])
    op.create_index("ix_payment_orders_ledger_status", "payment_orders_ledger", ["status"])

    op.create_table(
        "payment_webhook_logs",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("event_id", sa.String(length=128), nullable=False),
        sa.Column("provider", sa.String(length=32), nullable=False, server_default="RAZORPAY"),
        sa.Column("event_type", sa.String(length=64), nullable=False),
        sa.Column("signature_valid", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("raw_payload_json", sa.JSON(), nullable=False),
        sa.Column("processed_at", sa.DateTime(timezone=True), nullable=False),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("event_id"),
    )
    op.create_index(
        "ix_payment_webhook_logs_event_id", "payment_webhook_logs", ["event_id"], unique=True
    )


def downgrade() -> None:
    op.drop_table("payment_webhook_logs")
    op.drop_table("payment_orders_ledger")
    op.drop_table("payment_mandates")
