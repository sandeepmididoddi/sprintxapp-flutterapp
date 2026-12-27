"""Phase 6C: Offers/Discounts, Policy Documents, Moderation Audit & 90-day hidden snapshots.

Revision ID: 0007_phase6c_admin_ops
Revises: 0006_phase6b_mentors_integrations
Create Date: 2026-12-27
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "0007_phase6c_admin_ops"
down_revision: str | None = "0006_phase6b_mentors_integrations"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "offers_discounts",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("title", sa.String(length=160), nullable=False),
        sa.Column("promo_code", sa.String(length=64), nullable=False),
        sa.Column("scope", sa.String(length=32), nullable=False),
        sa.Column("discount_kind", sa.String(length=16), nullable=False),
        sa.Column("value", sa.Integer(), nullable=False),
        sa.Column("max_uses", sa.Integer(), nullable=True),
        sa.Column("used_count", sa.Integer(), nullable=False),
        sa.Column("is_active", sa.Boolean(), nullable=False),
        sa.Column("valid_until", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.CheckConstraint("value >= 0", name="offer_value_non_negative"),
        sa.PrimaryKeyConstraint("id", name="pk_offers_discounts"),
        sa.UniqueConstraint("promo_code", name="uq_offers_discounts_promo_code"),
    )
    op.create_index("ix_offers_discounts_promo_code", "offers_discounts", ["promo_code"])
    op.create_index("ix_offers_discounts_scope", "offers_discounts", ["scope"])
    op.create_index("ix_offers_discounts_is_active", "offers_discounts", ["is_active"])

    op.create_table(
        "policy_documents",
        sa.Column("key", sa.String(length=64), nullable=False),
        sa.Column("title", sa.String(length=160), nullable=False),
        sa.Column("content", sa.Text(), nullable=False),
        sa.Column("version", sa.String(length=32), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.PrimaryKeyConstraint("key", name="pk_policy_documents"),
    )

    op.create_table(
        "user_moderation_audit",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("target_user_id", sa.Uuid(), nullable=False),
        sa.Column("actor_admin_id", sa.Uuid(), nullable=True),
        sa.Column("action", sa.String(length=24), nullable=False),
        sa.Column("reason", sa.Text(), nullable=False),
        sa.Column("report_ref", sa.String(length=128), nullable=True),
        sa.Column("suspend_days", sa.Integer(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(
            ["target_user_id"],
            ["users.id"],
            name="fk_user_mod_audit_target_user_id",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["actor_admin_id"],
            ["users.id"],
            name="fk_user_mod_audit_actor_admin_id",
            ondelete="SET NULL",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_user_moderation_audit"),
    )
    op.create_index(
        "ix_user_moderation_audit_target_user_id", "user_moderation_audit", ["target_user_id"]
    )
    op.create_index("ix_user_moderation_audit_action", "user_moderation_audit", ["action"])
    op.create_index("ix_user_moderation_audit_created_at", "user_moderation_audit", ["created_at"])

    op.create_table(
        "archived_user_snapshots",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("action", sa.String(length=24), nullable=False),
        sa.Column("reason", sa.Text(), nullable=False),
        sa.Column("last_state_json", sa.JSON(), nullable=False),
        sa.Column("retention_until", sa.DateTime(timezone=True), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.PrimaryKeyConstraint("id", name="pk_archived_user_snapshots"),
    )
    op.create_index(
        "ix_archived_user_snapshots_user_id", "archived_user_snapshots", ["user_id"]
    )
    op.create_index(
        "ix_archived_user_snapshots_retention_until",
        "archived_user_snapshots",
        ["retention_until"],
    )


def downgrade() -> None:
    op.drop_index(
        "ix_archived_user_snapshots_retention_until", table_name="archived_user_snapshots"
    )
    op.drop_index("ix_archived_user_snapshots_user_id", table_name="archived_user_snapshots")
    op.drop_table("archived_user_snapshots")
    op.drop_index("ix_user_moderation_audit_created_at", table_name="user_moderation_audit")
    op.drop_index("ix_user_moderation_audit_action", table_name="user_moderation_audit")
    op.drop_index("ix_user_moderation_audit_target_user_id", table_name="user_moderation_audit")
    op.drop_table("user_moderation_audit")
    op.drop_table("policy_documents")
    op.drop_index("ix_offers_discounts_is_active", table_name="offers_discounts")
    op.drop_index("ix_offers_discounts_scope", table_name="offers_discounts")
    op.drop_index("ix_offers_discounts_promo_code", table_name="offers_discounts")
    op.drop_table("offers_discounts")
