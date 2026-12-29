"""Additive migration 0013: RBI-compliant tokenized payment methods, billing profiles & audit logs."""

import sqlalchemy as sa
from alembic import op

revision = "0013_rbi_payment_methods"
down_revision = "0012_ticket_invoice_and_map"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "user_billing_profiles",
        sa.Column("id", sa.Uuid(as_uuid=True), primary_key=True),
        sa.Column("owner_key", sa.String(length=128), nullable=False),
        sa.Column("country_code", sa.String(length=8), nullable=False, server_default="IN"),
        sa.Column("country_name", sa.String(length=80), nullable=False, server_default="India"),
        sa.Column("currency_code", sa.String(length=8), nullable=False, server_default="INR"),
        sa.Column(
            "billing_name", sa.String(length=160), nullable=False, server_default="SprintX Guest"
        ),
        sa.Column("billing_email", sa.String(length=220), nullable=False, server_default=""),
        sa.Column("gstin_optional", sa.String(length=32), nullable=True),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        op.f("ix_user_billing_profiles_owner_key"),
        "user_billing_profiles",
        ["owner_key"],
        unique=True,
    )

    op.create_table(
        "saved_payment_methods",
        sa.Column("id", sa.Uuid(as_uuid=True), primary_key=True),
        sa.Column("owner_key", sa.String(length=128), nullable=False),
        sa.Column("method_type", sa.String(length=16), nullable=False, server_default="CARD"),
        sa.Column("provider", sa.String(length=24), nullable=False, server_default="PREVIEW"),
        sa.Column("token_ref", sa.String(length=128), nullable=False),
        sa.Column("network_brand", sa.String(length=32), nullable=False, server_default="VISA"),
        sa.Column("card_type", sa.String(length=16), nullable=True),
        sa.Column("masked_identifier", sa.String(length=80), nullable=False),
        sa.Column("last4", sa.String(length=4), nullable=True),
        sa.Column("holder_name", sa.String(length=160), nullable=False, server_default=""),
        sa.Column("expiry_month", sa.Integer(), nullable=True),
        sa.Column("expiry_year", sa.Integer(), nullable=True),
        sa.Column("is_default", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("status", sa.String(length=16), nullable=False, server_default="ACTIVE"),
        sa.Column("rbi_consent_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column(
            "consent_version", sa.String(length=24), nullable=False, server_default="RBI-CoFT-v1"
        ),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("revoked_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.create_index(
        op.f("ix_saved_payment_methods_owner_key"),
        "saved_payment_methods",
        ["owner_key"],
        unique=False,
    )
    op.create_index(
        op.f("ix_saved_payment_methods_token_ref"),
        "saved_payment_methods",
        ["token_ref"],
        unique=True,
    )
    op.create_index(
        op.f("ix_saved_payment_methods_status"),
        "saved_payment_methods",
        ["status"],
        unique=False,
    )

    op.create_table(
        "payment_method_audit_logs",
        sa.Column("id", sa.Uuid(as_uuid=True), primary_key=True),
        sa.Column("owner_key", sa.String(length=128), nullable=False),
        sa.Column("method_id", sa.String(length=64), nullable=True),
        sa.Column("action", sa.String(length=32), nullable=False),
        sa.Column("metadata_json", sa.JSON(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        op.f("ix_payment_method_audit_logs_owner_key"),
        "payment_method_audit_logs",
        ["owner_key"],
        unique=False,
    )
    op.create_index(
        op.f("ix_payment_method_audit_logs_method_id"),
        "payment_method_audit_logs",
        ["method_id"],
        unique=False,
    )
    op.create_index(
        op.f("ix_payment_method_audit_logs_action"),
        "payment_method_audit_logs",
        ["action"],
        unique=False,
    )


def downgrade() -> None:
    op.drop_table("payment_method_audit_logs")
    op.drop_table("saved_payment_methods")
    op.drop_table("user_billing_profiles")

