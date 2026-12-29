"""Add manually maintained savings goals.

Revision ID: 9cb7d43f102a
Revises: 8fa2c6e3b101
"""
from alembic import op
import sqlalchemy as sa

revision = "9cb7d43f102a"
down_revision = "8fa2c6e3b101"
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        "savings_goals",
        sa.Column("user_id", sa.Uuid(), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("name", sa.String(80), nullable=False),
        sa.Column("target_paise", sa.Integer(), nullable=False),
        sa.Column("saved_paise", sa.Integer(), server_default="0", nullable=False),
        sa.Column("version", sa.Integer(), server_default="1", nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.PrimaryKeyConstraint("user_id", "id"),
        sa.CheckConstraint("length(trim(name)) > 0", name="valid_goal_name"),
        sa.CheckConstraint("target_paise > 0 AND target_paise <= 1000000000", name="valid_goal_target"),
        sa.CheckConstraint("saved_paise >= 0 AND saved_paise <= target_paise", name="valid_goal_saved"),
        sa.CheckConstraint("version >= 1", name="valid_goal_version"),
    )
    op.create_index("ix_goals_user_created", "savings_goals", ["user_id", "created_at"])


def downgrade():
    op.drop_index("ix_goals_user_created", table_name="savings_goals")
    op.drop_table("savings_goals")
