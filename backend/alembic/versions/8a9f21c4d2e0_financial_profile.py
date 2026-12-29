"""Add optional financial learning profile."""
from alembic import op
import sqlalchemy as sa

revision = "8a9f21c4d2e0"
down_revision = "9cb7d43f102a"
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        "financial_profiles",
        sa.Column("user_id", sa.Uuid(), sa.ForeignKey("users.id", ondelete="CASCADE"), primary_key=True),
        sa.Column("life_stage", sa.String(24), nullable=False),
        sa.Column("focus", sa.String(24), nullable=False),
        sa.CheckConstraint("life_stage IN ('student','salaried','farmer','self_employed','retired','other')",
                           name="valid_profile_life_stage"),
        sa.CheckConstraint("focus IN ('basics','budget','saving','safe_borrowing','fraud_safety','schemes')",
                           name="valid_profile_focus"),
    )


def downgrade():
    op.drop_table("financial_profiles")
