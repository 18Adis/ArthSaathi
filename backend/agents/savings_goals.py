"""Private, manually maintained savings goals. No actual money movement."""
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, ConfigDict, Field, model_validator
from sqlalchemy import func, select, update
from sqlalchemy.orm import Session

from auth import get_current_user
from database import get_db
from models import SavingsGoal, User

router = APIRouter(prefix="/api/v1/money/goals", tags=["Savings Goals"])
MAX_AMOUNT = 1_000_000_000  # Rs 1 crore, expressed in integer paise
MAX_GOALS = 50
Amount = Annotated[int, Field(strict=True, ge=0, le=MAX_AMOUNT)]
Target = Annotated[int, Field(strict=True, gt=0, le=MAX_AMOUNT)]


class GoalCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    id: UUID
    name: Annotated[str, Field(min_length=1, max_length=80)]
    target_paise: Target
    saved_paise: Amount = 0

    @model_validator(mode="after")
    def check_amount(self):
        if self.saved_paise > self.target_paise:
            raise ValueError("Saved amount cannot exceed target")
        return self


class GoalProgress(BaseModel):
    model_config = ConfigDict(extra="forbid")
    expected_version: Annotated[int, Field(strict=True, ge=1, lt=2_147_483_647)]
    saved_paise: Amount


def goal_json(row):
    return {"id": str(row.id), "name": row.name, "target_paise": row.target_paise,
            "saved_paise": row.saved_paise, "version": row.version}


@router.get("")
def list_goals(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    rows = db.scalars(select(SavingsGoal).where(SavingsGoal.user_id == user.id).order_by(
        SavingsGoal.created_at.desc(), SavingsGoal.id.desc()).limit(MAX_GOALS)).all()
    return {"goals": [goal_json(row) for row in rows], "limit": MAX_GOALS}


@router.post("", status_code=201)
def create_goal(payload: GoalCreate, user: User = Depends(get_current_user),
                db: Session = Depends(get_db)):
    owner = user.id
    # Serialize goal creation for this account; cap rows and ensure retries are idempotent.
    db.scalar(select(User.id).where(User.id == owner).with_for_update())
    existing = db.get(SavingsGoal, (owner, payload.id))
    if existing is not None:
        if any(getattr(existing, field) != value for field, value in payload.model_dump().items()):
            raise HTTPException(409, "Goal identifier already used with different values")
        return goal_json(existing)
    count = db.scalar(select(func.count()).select_from(SavingsGoal).where(SavingsGoal.user_id == owner))
    if count >= MAX_GOALS:
        raise HTTPException(409, "Goal limit reached")
    row = SavingsGoal(user_id=owner, **payload.model_dump())
    db.add(row)
    db.commit()
    db.refresh(row)
    return goal_json(row)


@router.patch("/{goal_id}")
def update_progress(goal_id: UUID, payload: GoalProgress, user: User = Depends(get_current_user),
                    db: Session = Depends(get_db)):
    owner = user.id
    row = db.get(SavingsGoal, (owner, goal_id))
    if row is None:
        raise HTTPException(404, "Goal not found")
    if payload.saved_paise > row.target_paise:
        raise HTTPException(422, "Saved amount cannot exceed target")
    # Absolute saved balance plus optimistic version checking prevents lost updates.
    if (row.version == payload.expected_version + 1
            and row.saved_paise == payload.saved_paise):
        return goal_json(row)  # Retry after a successful but unacknowledged update.
    if row.version != payload.expected_version:
        raise HTTPException(409, "Goal changed; refresh it")
    result = db.execute(update(SavingsGoal).where(
        SavingsGoal.user_id == owner, SavingsGoal.id == goal_id,
        SavingsGoal.version == payload.expected_version).values(
            saved_paise=payload.saved_paise, version=SavingsGoal.version + 1))
    if result.rowcount != 1:
        db.rollback()
        raise HTTPException(409, "Goal changed; refresh it")
    db.commit()
    db.refresh(row)
    return goal_json(row)


@router.delete("/{goal_id}")
def delete_goal(goal_id: UUID, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    row = db.get(SavingsGoal, (user.id, goal_id))
    if row is None:
        raise HTTPException(404, "Goal not found")
    db.delete(row)
    db.commit()
    return {"deleted": True}
