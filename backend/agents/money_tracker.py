"""Account-scoped manually entered expenses. No bank access and no AI calls."""
from calendar import monthrange
from datetime import date, datetime, timedelta, timezone
from typing import Annotated, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, ConfigDict, Field, field_validator
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from auth import get_current_user
from database import get_db
from models import Expense, User

router = APIRouter(prefix="/api/v1/money", tags=["Money"])
Category = Literal["food", "transport", "housing", "shopping", "health", "education", "other"]
IST = timezone(timedelta(hours=5, minutes=30))


def today():
    return datetime.now(IST).date()


class ExpenseCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    id: UUID
    amount_paise: Annotated[int, Field(strict=True, gt=0, le=100_000_000)]
    category: Category
    spent_on: date
    note: str = Field(default="", max_length=120)

    @field_validator("spent_on")
    @classmethod
    def valid_date(cls, value):
        if value < date(2000, 1, 1) or value > today():
            raise ValueError("Expense date must be between 2000 and today (IST)")
        return value


def month_bounds(value: str):
    try:
        if len(value) != 7 or value[4] != "-":
            raise ValueError
        start = date.fromisoformat(value + "-01")
        current = today().replace(day=1)
        if not date(2000, 1, 1) <= start <= current:
            raise ValueError
        end = date(start.year + (start.month == 12), start.month % 12 + 1, 1)
        previous = (start - timedelta(days=1)).replace(day=1)
        return start, end, previous
    except (ValueError, OverflowError):
        raise HTTPException(422, "Month must be YYYY-MM, from 2000 to the current month")


def row_json(row):
    return {"id": str(row.id), "amount_paise": row.amount_paise,
            "category": row.category, "spent_on": row.spent_on.isoformat(), "note": row.note}


@router.get("/dashboard")
def dashboard(month: str = Query(pattern=r"^\d{4}-\d{2}$"),
              offset: int = Query(0, ge=0, le=100_000),
              user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    start, end, previous = month_bounds(month)
    base = (Expense.user_id == user.id, Expense.spent_on >= start, Expense.spent_on < end)
    groups = db.execute(select(Expense.spent_on, Expense.category, func.sum(Expense.amount_paise),
                              func.count()).where(*base).group_by(Expense.spent_on, Expense.category)).all()
    days = [0] * monthrange(start.year, start.month)[1]
    categories = {}
    count = 0
    for spent_on, category, amount, records in groups:
        days[spent_on.day - 1] += int(amount)
        categories[category] = categories.get(category, 0) + int(amount)
        count += records
    previous_total = db.scalar(select(func.coalesce(func.sum(Expense.amount_paise), 0)).where(
        Expense.user_id == user.id, Expense.spent_on >= previous, Expense.spent_on < start))
    rows = db.scalars(select(Expense).where(*base).order_by(
        Expense.spent_on.desc(), Expense.created_at.desc(), Expense.id.desc()).offset(offset).limit(50)).all()
    return {"month": month, "total_paise": sum(days), "previous_total_paise": int(previous_total),
            "daily_paise": days, "categories": [{"category": key, "amount_paise": value}
                for key, value in sorted(categories.items(), key=lambda item: (-item[1], item[0]))],
            "expenses": [row_json(row) for row in rows], "count": count, "offset": offset, "limit": 50}


@router.post("/expenses", status_code=201)
def create_expense(payload: ExpenseCreate, user: User = Depends(get_current_user),
                   db: Session = Depends(get_db)):
    owner = user.id
    # Same client-generated UUID means a retry cannot record an expense twice.
    existing = db.get(Expense, (owner, payload.id))
    if existing is None:
        row = Expense(user_id=owner, **payload.model_dump())
        db.add(row)
        try:
            db.commit()
            db.refresh(row)
            return row_json(row)
        except IntegrityError:
            db.rollback()
            existing = db.get(Expense, (owner, payload.id))
            if existing is None:
                raise HTTPException(409, "Unable to record expense")
    if any(getattr(existing, field) != value for field, value in payload.model_dump().items()):
        raise HTTPException(409, "Expense identifier already used with different details")
    return row_json(existing)


@router.delete("/expenses/{expense_id}")
def remove_expense(expense_id: UUID, user: User = Depends(get_current_user),
                   db: Session = Depends(get_db)):
    row = db.get(Expense, (user.id, expense_id))
    if row is None:
        raise HTTPException(404, "Expense not found")
    db.delete(row)
    db.commit()
    return {"deleted": True}
