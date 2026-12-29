"""Add account-scoped expense tracking.

Revision ID: 8fa2c6e3b101
Revises: 6060e95e1ee7
"""
from alembic import op
import sqlalchemy as sa

revision = "8fa2c6e3b101"
down_revision = "6060e95e1ee7"
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        "expenses",
        sa.Column("user_id", sa.Uuid(), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("amount_paise", sa.Integer(), nullable=False),
        sa.Column("category", sa.String(30), nullable=False),
        sa.Column("spent_on", sa.Date(), nullable=False),
        sa.Column("note", sa.String(120), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.PrimaryKeyConstraint("user_id", "id"),
        sa.CheckConstraint("amount_paise > 0 AND amount_paise <= 100000000", name="valid_expense_amount"),
        sa.CheckConstraint("category IN ('food', 'transport', 'housing', 'shopping', 'health', 'education', 'other')",
                           name="valid_expense_category"),
    )
    op.create_index("ix_expenses_user_date", "expenses", ["user_id", "spent_on"])


def downgrade():
    op.drop_index("ix_expenses_user_date", table_name="expenses")
    op.drop_table("expenses")
