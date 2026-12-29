"""Deterministic, private, opt-in learning recommendations."""
from typing import Literal

from fastapi import APIRouter, Depends
from pydantic import BaseModel, ConfigDict
from sqlalchemy import select
from sqlalchemy.orm import Session

from agents.education_coach import LESSONS
from agents.scheme_navigator import SCHEMES
from auth import get_current_user
from database import get_db
from models import FinancialProfile, LearningProgress, User

router = APIRouter(prefix="/api/v1/account/personalization", tags=["Personalization"])


class ProfileInput(BaseModel):
    model_config = ConfigDict(extra="forbid")
    life_stage: Literal["student", "salaried", "farmer", "self_employed", "retired", "other"]
    focus: Literal["basics", "budget", "saving", "safe_borrowing", "fraud_safety", "schemes"]


FOCUS_LESSONS = {
    "basics": ["budget_basics", "needs_wants", "simple_interest"],
    "budget": ["budget_basics", "needs_wants", "unexpected_expense"],
    "saving": ["savings_goals", "compound_interest", "unexpected_expense"],
    "safe_borrowing": ["loan_cost", "loan_comparison", "simple_interest"],
    "fraud_safety": ["fraud_red_flags", "safe_upi"],
    "schemes": ["verify_scheme"],
}
ROLE_LESSONS = {
    "student": ["needs_wants", "safe_upi"],
    "salaried": ["budget_basics", "savings_goals", "unexpected_expense"],
    "farmer": ["irregular_income", "verify_scheme", "loan_comparison"],
    "self_employed": ["irregular_income", "loan_comparison"],
    "retired": ["safe_upi", "fraud_red_flags"],
    "other": ["budget_basics", "safe_upi"],
}
ROLE_SCHEMES = {
    "student": ["pmjdy", "pmsby"],
    "salaried": ["pmsby", "pmjjby"],
    "farmer": ["pm_kisan", "pmjdy"],
    "self_employed": ["pmsym", "pmjdy"],
    "retired": ["ignoaps", "pmjdy"],
    "other": ["pmjdy", "pmsby"],
}
FOCUS_TOPICS = {
    "basics": ["banking", "fraud"], "budget": ["banking"],
    "saving": ["banking"], "safe_borrowing": ["loans", "fraud"],
    "fraud_safety": ["fraud", "banking"], "schemes": ["schemes"],
}


def recommend(life_stage: str, focus: str, completed: set[str]) -> dict:
    lessons = {item["id"]: item for item in LESSONS}
    preferred = list(dict.fromkeys(FOCUS_LESSONS[focus] + ROLE_LESSONS[life_stage] + list(lessons)))
    preferred = [item for item in preferred if item in lessons]
    next_id = next((item for item in preferred if item not in completed), None)
    review = next_id is None
    lesson = lessons[next_id or preferred[0]] if preferred else None
    schemes = {item["id"]: item for item in SCHEMES}
    return {
        "profile": {"life_stage": life_stage, "focus": focus},
        "lesson": {"id": lesson["id"], "title": lesson["title"], "review": review} if lesson else None,
        # Discovery only. No eligibility inferred from a role or preference.
        "schemes": [{"id": sid, "name": schemes[sid]["name"]} for sid in ROLE_SCHEMES[life_stage] if sid in schemes],
        "topics": list(dict.fromkeys(FOCUS_TOPICS[focus] + (["schemes"] if life_stage == "farmer" else []))),
    }


def empty_profile():
    return {"profile": None, "lesson": None, "schemes": [], "topics": []}


def read_profile(db, owner):
    profile = db.get(FinancialProfile, owner)
    if profile is None:
        return empty_profile()
    completed = set(db.scalars(select(LearningProgress.lesson_id).where(
        LearningProgress.user_id == owner, LearningProgress.completed.is_(True))).all())
    return recommend(profile.life_stage, profile.focus, completed)


@router.get("")
def get_profile(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    return read_profile(db, user.id)


@router.patch("")
def save_profile(payload: ProfileInput, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    owner = user.id
    db.scalar(select(User.id).where(User.id == owner).with_for_update())
    row = db.get(FinancialProfile, owner)
    if row is None:
        db.add(FinancialProfile(user_id=owner, **payload.model_dump()))
    else:
        row.life_stage, row.focus = payload.life_stage, payload.focus
    db.commit()
    return read_profile(db, owner)


@router.delete("")
def clear_profile(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    owner = user.id
    db.scalar(select(User.id).where(User.id == owner).with_for_update())
    row = db.get(FinancialProfile, owner)
    if row is not None:
        db.delete(row)
    db.commit()
    return empty_profile()
