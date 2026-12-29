from uuid import uuid4

from sqlalchemy import (
    Column, String, Text, Boolean, Integer,
    DateTime, ForeignKey, Uuid, CheckConstraint,
    func, false, Date, Index
)

from database import Base


class User(Base):
    __tablename__ = "users"

    id = Column(Uuid, primary_key=True, default=uuid4)
    name = Column(String(100), nullable=False)
    email = Column(String(254), unique=True, nullable=False)
    password_hash = Column(String(255), nullable=False)
    created_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False
    )


class UserPreference(Base):
    __tablename__ = "user_preferences"

    user_id = Column(
        Uuid,
        ForeignKey("users.id", ondelete="CASCADE"),
        primary_key=True
    )

    preferred_language = Column(
        String(10), default="en-IN", nullable=False
    )

    large_text = Column(Boolean, server_default=false(), nullable=False)
    high_contrast = Column(Boolean, server_default=false(), nullable=False)
    voice_responses = Column(Boolean, server_default=false(), nullable=False)
    simple_language = Column(Boolean, server_default=false(), nullable=False)
    save_chat_history = Column(Boolean, server_default=false(), nullable=False)


class ChatSession(Base):
    __tablename__ = "chat_sessions"

    id = Column(Uuid, primary_key=True, default=uuid4)

    user_id = Column(
        Uuid,
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )

    title = Column(String(150))
    created_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False
    )


class ChatMessage(Base):
    __tablename__ = "chat_messages"

    id = Column(Uuid, primary_key=True, default=uuid4)

    session_id = Column(
        Uuid,
        ForeignKey("chat_sessions.id", ondelete="CASCADE"),
        nullable=False,
        index=True
    )

    role = Column(String(20), nullable=False)
    content = Column(Text, nullable=False)

    created_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False
    )

    __table_args__ = (
        CheckConstraint(
            "role IN ('user', 'assistant')",
            name="valid_message_role"
        ),
    )


class LearningProgress(Base):
    __tablename__ = "learning_progress"

    user_id = Column(
        Uuid,
        ForeignKey("users.id", ondelete="CASCADE"),
        primary_key=True
    )

    lesson_id = Column(String(100), primary_key=True)

    completed = Column(
        Boolean, server_default=false(), nullable=False
    )

    attempts = Column(Integer, server_default="0", nullable=False)

    updated_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now(),
        nullable=False
    )

    __table_args__ = (
        CheckConstraint(
            "attempts >= 0",
            name="valid_attempt_count"
        ),
    )

class Expense(Base):
    """One manually recorded INR expense. Money is stored in integer paise."""
    __tablename__ = "expenses"

    user_id = Column(Uuid, ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    id = Column(Uuid, primary_key=True)
    amount_paise = Column(Integer, nullable=False)
    category = Column(String(30), nullable=False)
    spent_on = Column(Date, nullable=False)
    note = Column(String(120), nullable=False, default="")
    created_at = Column(DateTime(timezone=True), server_default=func.now(), nullable=False)

    __table_args__ = (
        CheckConstraint("amount_paise > 0 AND amount_paise <= 100000000", name="valid_expense_amount"),
        CheckConstraint("category IN ('food', 'transport', 'housing', 'shopping', 'health', 'education', 'other')",
                        name="valid_expense_category"),
        Index("ix_expenses_user_date", "user_id", "spent_on"),
    )

class SavingsGoal(Base):
    """A manually maintained savings target; this does not move any money."""
    __tablename__ = "savings_goals"

    user_id = Column(Uuid, ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    id = Column(Uuid, primary_key=True)
    name = Column(String(80), nullable=False)
    target_paise = Column(Integer, nullable=False)
    saved_paise = Column(Integer, nullable=False, server_default="0")
    version = Column(Integer, nullable=False, server_default="1")
    created_at = Column(DateTime(timezone=True), server_default=func.now(), nullable=False)

    __table_args__ = (
        CheckConstraint("length(trim(name)) > 0", name="valid_goal_name"),
        CheckConstraint("target_paise > 0 AND target_paise <= 1000000000", name="valid_goal_target"),
        CheckConstraint("saved_paise >= 0 AND saved_paise <= target_paise", name="valid_goal_saved"),
        CheckConstraint("version >= 1", name="valid_goal_version"),
        Index("ix_goals_user_created", "user_id", "created_at"),
    )


class FinancialProfile(Base):
    """Opt-in educational preferences, not a financial or eligibility assessment."""
    __tablename__ = "financial_profiles"
    user_id = Column(Uuid, ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    life_stage = Column(String(24), nullable=False)
    focus = Column(String(24), nullable=False)
    __table_args__ = (
        CheckConstraint("life_stage IN ('student','salaried','farmer','self_employed','retired','other')",
                        name="valid_profile_life_stage"),
        CheckConstraint("focus IN ('basics','budget','saving','safe_borrowing','fraud_safety','schemes')",
                        name="valid_profile_focus"),
    )
