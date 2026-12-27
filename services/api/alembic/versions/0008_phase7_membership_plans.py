"""Phase 7: Membership plans, user subscriptions, invoices, and user badges.

Revision ID: 0008_phase7_membership_plans
Revises: 0007_phase6c_admin_ops
Create Date: 2026-12-28
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0008_phase7_membership_plans"
down_revision: str | None = "0007_phase6c_admin_ops"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "membership_plans",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("code", sa.String(length=32), nullable=False),
        sa.Column("name", sa.String(length=80), nullable=False),
        sa.Column("tagline", sa.String(length=220), nullable=False, server_default=""),
        sa.Column("price_monthly_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("price_yearly_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("features_json", sa.JSON(), nullable=False),
        sa.Column("mentor_fee_discount_pct", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("badge_label", sa.String(length=32), nullable=True),
        sa.Column("is_active", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column("is_featured", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("sort_order", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint("price_monthly_inr >= 0", name="plan_monthly_non_negative"),
        sa.CheckConstraint("price_yearly_inr >= 0", name="plan_yearly_non_negative"),
        sa.CheckConstraint(
            "mentor_fee_discount_pct >= 0 AND mentor_fee_discount_pct <= 100",
            name="plan_mentor_discount_range",
        ),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("code"),
    )
    op.create_index("ix_membership_plans_code", "membership_plans", ["code"], unique=True)
    op.create_index("ix_membership_plans_is_active", "membership_plans", ["is_active"])

    op.create_table(
        "user_subscriptions",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("plan_id", sa.Uuid(), nullable=False),
        sa.Column("billing_cycle", sa.String(length=16), nullable=False),
        sa.Column("status", sa.String(length=24), nullable=False),
        sa.Column("promo_code_applied", sa.String(length=64), nullable=True),
        sa.Column("amount_paid_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("auto_renew", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("current_period_end", sa.DateTime(timezone=True), nullable=False),
        sa.Column("cancelled_at", sa.DateTime(timezone=True), nullable=True),
        sa.ForeignKeyConstraint(["plan_id"], ["membership_plans.id"], ondelete="RESTRICT"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_user_subscriptions_user_id", "user_subscriptions", ["user_id"])
    op.create_index("ix_user_subscriptions_status", "user_subscriptions", ["status"])

    op.create_table(
        "subscription_invoices",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("subscription_id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("invoice_number", sa.String(length=48), nullable=False),
        sa.Column("base_amount_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("discount_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("gst_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("total_inr", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("payment_method", sa.String(length=32), nullable=False, server_default="UPI"),
        sa.Column("payment_provider", sa.String(length=32), nullable=False, server_default="PREVIEW"),
        sa.Column("provider_ref", sa.String(length=128), nullable=True),
        sa.Column("status", sa.String(length=24), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["subscription_id"], ["user_subscriptions.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("invoice_number"),
    )
    op.create_index(
        "ix_subscription_invoices_invoice_number",
        "subscription_invoices",
        ["invoice_number"],
        unique=True,
    )
    op.create_index(
        "ix_subscription_invoices_subscription_id", "subscription_invoices", ["subscription_id"]
    )
    op.create_index("ix_subscription_invoices_user_id", "subscription_invoices", ["user_id"])

    op.create_table(
        "user_badges",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("badge_code", sa.String(length=64), nullable=False),
        sa.Column("badge_label", sa.String(length=80), nullable=False),
        sa.Column("awarded_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("user_id", "badge_code", name="uq_user_badge"),
    )
    op.create_index("ix_user_badges_user_id", "user_badges", ["user_id"])


def downgrade() -> None:
    op.drop_table("user_badges")
    op.drop_table("subscription_invoices")
    op.drop_table("user_subscriptions")
    op.drop_table("membership_plans")
