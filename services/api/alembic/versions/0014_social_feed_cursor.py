"""Additive migration 0014: composite index for cursor-based infinite social feeds.

Note: Reaction.kind uses native_enum=False (VARCHAR), so adding ReactionKind.REPOST
requires no Postgres enum ALTER TYPE statement.
"""

from alembic import op

revision = "0014_social_feed_cursor"
down_revision = "0013_rbi_payment_methods"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_index("ix_posts_created_at_id", "posts", ["created_at", "id"], unique=False)


def downgrade() -> None:
    op.drop_index("ix_posts_created_at_id", table_name="posts")
