from typing import Literal
from uuid import UUID

import jwt
from fastapi import APIRouter, Depends, HTTPException, Query, Request
from fastapi.security import HTTPAuthorizationCredentials
from pydantic import BaseModel, ConfigDict, StrictBool, model_validator
from sqlalchemy import case, delete, func, or_, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.orm import Session

from auth import (ALGORITHM, AUDIENCE, ISSUER, SECRET_KEY, bearer_scheme,
                  get_current_user)
from database import SessionLocal, get_db
from models import ChatMessage, ChatSession, LearningProgress, User, UserPreference


router = APIRouter(prefix="/api/v1/account", tags=["Account Data"])
Language = Literal["en-IN", "hi-IN", "gu-IN", "mr-IN", "ta-IN", "ml-IN"]


class PreferenceUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")
    preferred_language: Language | None = None
    large_text: StrictBool | None = None
    high_contrast: StrictBool | None = None
    voice_responses: StrictBool | None = None
    simple_language: StrictBool | None = None
    save_chat_history: StrictBool | None = None

    @model_validator(mode="after")
    def reject_explicit_null(self):
        for key in self.model_fields_set:
            if getattr(self, key) is None:
                raise ValueError("Preference values cannot be null")
        return self


def optional_user_id(
    request: Request,
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
) -> UUID | None:
    """Guests have no header. Invalid or expired credentials are not guest access."""
    if credentials is None and "authorization" not in request.headers:
        return None
    error = HTTPException(status_code=401, detail="Invalid or expired access token",
                          headers={"WWW-Authenticate": "Bearer"})
    if credentials is None:
        raise error
    try:
        payload = jwt.decode(credentials.credentials, SECRET_KEY, algorithms=[ALGORITHM],
                             issuer=ISSUER, audience=AUDIENCE,
                             options={"require": ["sub", "iat", "exp"]})
        return UUID(payload["sub"])
    except (jwt.InvalidTokenError, ValueError, TypeError, KeyError):
        raise error


def preference_record(db: Session, user_id: UUID, lock: bool = False):
    query = select(UserPreference).where(UserPreference.user_id == user_id)
    if lock:
        query = query.with_for_update()
    return db.scalar(query)


def preference_json(pref: UserPreference):
    return {key: getattr(pref, key) for key in (
        "preferred_language", "large_text", "high_contrast", "voice_responses",
        "simple_language", "save_chat_history")}


@router.get("/preferences")
def get_preferences(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    pref = preference_record(db, user.id)
    if pref is None:
        raise HTTPException(status_code=404, detail="Preferences not found")
    return preference_json(pref)


@router.patch("/preferences")
def update_preferences(payload: PreferenceUpdate, user: User = Depends(get_current_user),
                       db: Session = Depends(get_db)):
    pref = preference_record(db, user.id, lock=True)
    if pref is None:
        raise HTTPException(status_code=404, detail="Preferences not found")
    for key, value in payload.model_dump(exclude_unset=True).items():
        setattr(pref, key, value)
    db.commit()
    db.refresh(pref)
    return preference_json(pref)


def save_chat_turn(user_id: UUID | None, session_id: UUID | None,
                   question: str, answer: str):
    """Persist a successful answer only while this user's consent is enabled."""
    if user_id is None:
        return {"history_status": "guest", "session_id": None}
    with SessionLocal() as db:
        with db.begin():
            pref = preference_record(db, user_id, lock=True)
            if pref is None or not pref.save_chat_history:
                return {"history_status": "disabled", "session_id": None}
            if session_id is not None:
                session = db.scalar(select(ChatSession).where(
                    ChatSession.id == session_id, ChatSession.user_id == user_id))
                if session is None:
                    raise HTTPException(status_code=404, detail="Conversation not found")
            else:
                # Avoid persisting sensitive question text in a separate title field.
                session = ChatSession(user_id=user_id)
                db.add(session)
                db.flush()
            saved_id = session.id
            db.add_all([ChatMessage(session_id=saved_id, role="user", content=question),
                        ChatMessage(session_id=saved_id, role="assistant", content=answer)])
        return {"history_status": "saved", "session_id": str(saved_id)}


@router.get("/history")
def list_history(limit: int = Query(30, ge=1, le=100), offset: int = Query(0, ge=0),
                 user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    rows = db.scalars(select(ChatSession).where(ChatSession.user_id == user.id)
                      .order_by(ChatSession.created_at.desc(), ChatSession.id.desc())
                      .offset(offset).limit(limit)).all()
    return {"sessions": [{"id": str(row.id), "created_at": row.created_at}
                         for row in rows], "limit": limit, "offset": offset}


@router.get("/history/{session_id}")
def get_history(session_id: UUID, limit: int = Query(100, ge=1, le=200),
                offset: int = Query(0, ge=0), user: User = Depends(get_current_user),
                db: Session = Depends(get_db)):
    session = db.scalar(select(ChatSession).where(
        ChatSession.id == session_id, ChatSession.user_id == user.id))
    if session is None:
        raise HTTPException(status_code=404, detail="Conversation not found")
    rows = db.scalars(select(ChatMessage).where(ChatMessage.session_id == session.id)
                     .order_by(ChatMessage.created_at, case((ChatMessage.role == "user", 0), else_=1),
                               ChatMessage.id).offset(offset).limit(limit)).all()
    return {"session_id": str(session.id), "messages": [
        {"id": str(row.id), "role": row.role, "content": row.content,
         "created_at": row.created_at} for row in rows], "limit": limit, "offset": offset}


@router.delete("/history")
def clear_history(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    # Serialize deletion, consent changes and chat writes for this account.
    if preference_record(db, user.id, lock=True) is None:
        raise HTTPException(status_code=404, detail="Preferences not found")
    result = db.execute(delete(ChatSession).where(ChatSession.user_id == user.id))
    deleted = result.rowcount
    db.commit()
    return {"deleted_sessions": deleted}


def record_quiz_attempt(user_id: UUID | None, lesson_id: str, correct: bool) -> bool:
    if user_id is None:
        return False
    with SessionLocal() as db:
        with db.begin():
            stmt = insert(LearningProgress).values(user_id=user_id, lesson_id=lesson_id,
                                                   completed=correct, attempts=1)
            stmt = stmt.on_conflict_do_update(
                index_elements=[LearningProgress.user_id, LearningProgress.lesson_id],
                set_={"attempts": LearningProgress.attempts + 1,
                      "completed": or_(LearningProgress.completed, stmt.excluded.completed),
                      "updated_at": func.now()})
            db.execute(stmt)
    return True


@router.get("/progress")
def learning_progress(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    # Imported lazily so the education router can use record_quiz_attempt as well.
    from agents.education_coach import LESSONS
    stored = {row.lesson_id: row for row in db.scalars(select(LearningProgress).where(
        LearningProgress.user_id == user.id)).all()}
    lessons = [{"lesson_id": lesson["id"], "title": lesson["title"],
                "completed": bool(stored[lesson["id"]].completed) if lesson["id"] in stored else False,
                "attempts": stored[lesson["id"]].attempts if lesson["id"] in stored else 0}
               for lesson in LESSONS]
    return {"total": len(lessons), "completed": sum(item["completed"] for item in lessons),
            "lessons": lessons}
