# Arth Saathi Redis security v1
from typing import Literal
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from fastapi.concurrency import run_in_threadpool
from starlette.middleware.trustedhost import TrustedHostMiddleware
from sqlalchemy import text
from redis.exceptions import RedisError
from database import engine
from runtime_security import (SecurityMiddleware, make_redis, ALLOWED_HOSTS, ALLOWED_ORIGINS)
# Arth Saathi account persistence v1
from account_data import router as account_router, optional_user_id, save_chat_turn
from sqlalchemy.exc import SQLAlchemyError
from fastapi import Depends
from uuid import UUID
from contextlib import asynccontextmanager

from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

from rag.retriever import Retriever
from rag.generator import generate_answer
from rag.multilingual_retriever import retrieve_multilingual
from agents.fraud_guard import analyze_fraud
from agents.scheme_navigator import router as scheme_router
from agents.budget_coach import router as budget_router
from agents.education_coach import router as education_router
from voice.voice_service import router as voice_router
from auth import router as auth_router
from agents.money_tracker import router as money_router
from agents.savings_goals import router as goals_router
from agents.upload_tools import router as upload_router
from agents.daily_updates import router as updates_router
from agents.personalization import router as personalization_router
from agents.intent_router import asks_for_current, LIVE_MISSING
from agents.smart_router import smart_route, looks_sensitive
from rag.trusted_web import retrieve_live, select_source
@asynccontextmanager
async def lifespan(app: FastAPI):

    redis_client = make_redis()
    app.state.redis = redis_client
    try:
        try:
            await redis_client.ping()
            print("Redis ready!")
        except (RedisError, OSError, TimeoutError):
            print("Redis unavailable; protected API requests will return 503.")

        print("Loading RAG retriever...")
        app.state.retriever = Retriever()
        print("Retriever ready!")
        yield
    finally:
        await redis_client.aclose()


app = FastAPI(
    title="Arth Saathi API",
    version="1.0.0",
    lifespan=lifespan
)
app.include_router(scheme_router)
app.include_router(budget_router)
app.include_router(education_router)
app.include_router(voice_router)
app.include_router(auth_router)
app.include_router(account_router)
app.include_router(money_router)
app.include_router(goals_router)
app.include_router(upload_router)
app.include_router(updates_router)
app.include_router(personalization_router)
app.add_middleware(SecurityMiddleware)
app.add_middleware(TrustedHostMiddleware, allowed_hosts=ALLOWED_HOSTS)
app.add_middleware(
    CORSMiddleware,
    allow_origins=ALLOWED_ORIGINS,
    allow_methods=["GET", "POST", "PATCH", "DELETE"],
    allow_headers=["Content-Type", "Authorization"],
    expose_headers=["Retry-After", "X-ArthSaathi-Cache"]
)


class ChatRequest(BaseModel):

    message: str = Field(
        min_length=1,
        max_length=2000
    )

    language: Literal["en-IN", "hi-IN", "gu-IN", "mr-IN", "ta-IN", "ml-IN"] = "en-IN"
    session_id: UUID | None = None

class FraudCheckRequest(BaseModel):
    message: str = Field(
        min_length=1,
        max_length=3000
    )


@app.get("/")
def home():
    return {
        "message": "Welcome to Arth Saathi API"
    }


@app.get("/health")
def health_check():
    return {
        "status": "healthy"
    }



@app.exception_handler(RequestValidationError)
async def invalid_request(request: Request, exc: RequestValidationError):
    # Pydantic errors may include the original submitted values. Do not return
    # raw request bodies (which may include passwords or banking information).
    fields = [{"loc": list(error.get("loc", ())), "type": error.get("type", "invalid")}
              for error in exc.errors()]
    return JSONResponse(status_code=422, content={"detail": "Invalid request", "fields": fields})


def check_database():
    with engine.connect() as connection:
        connection.execute(text("SELECT 1"))


@app.get("/health/ready")
async def readiness(request: Request):
    redis_ok = False
    database_ok = False
    try:
        redis_ok = bool(await request.app.state.redis.ping())
    except (RedisError, OSError, TimeoutError, AttributeError):
        pass
    try:
        await run_in_threadpool(check_database)
        database_ok = True
    except SQLAlchemyError:
        pass
    retriever_ok = getattr(request.app.state, "retriever", None) is not None
    ready = redis_ok and database_ok and retriever_ok
    return JSONResponse(status_code=200 if ready else 503, content={
        "status": "ready" if ready else "not_ready", "redis": redis_ok,
        "database": database_ok, "retriever": retriever_ok,
    })


@app.post("/api/v1/chat")
def chat(
    payload: ChatRequest,
    request: Request,
    user_id: UUID | None = Depends(optional_user_id)
):
    if user_id is None and payload.session_id is not None:
        raise HTTPException(status_code=401, detail="Authentication required")
    result = smart_route(payload.message, payload.language)
    if result is None:
        try:
            documents, translated = retrieve_multilingual(
                request.app.state.retriever, payload.message, top_k=3
            )
            current = asks_for_current(translated or payload.message) or asks_for_current(payload.message)
            selected = select_source(translated or payload.message)
            if current:
                live = retrieve_live(request.app.state.retriever, payload.message, translated) if selected else []
                if live:
                    result = generate_answer(payload.message, payload.language, live)
                    if result.get("mode") == "rag":
                        result["mode"] = "trusted_web"
                if not live or result.get("mode") == "insufficient_evidence":
                    result = {"response": LIVE_MISSING[payload.language], "sources": [],
                              "mode": "insufficient_evidence"}
            else:
                result = generate_answer(payload.message, payload.language, documents)
                if result.get("mode") == "insufficient_evidence" and selected:
                    # One restricted live lookup and at most one additional model call.
                    try:
                        live = retrieve_live(request.app.state.retriever, payload.message, translated)
                        if live:
                            answer = generate_answer(payload.message, payload.language, live)
                            if answer.get("mode") == "rag":
                                answer["mode"] = "trusted_web"
                                result = answer
                    except Exception:
                        pass  # Keep the original abstention if official lookup fails.
        except Exception:
            raise HTTPException(503, "Unable to generate a response. Try again.")
    history = {"history_status": "guest", "session_id": None}
    try:
        if (result.get("tool_action") in ("fraud", "document") or looks_sensitive(payload.message)
                or result.get("mode") == "privacy_guard"):
            history = {"history_status": "disabled" if user_id is not None else "guest", "session_id": None}
        else:
            history = save_chat_turn(user_id, payload.session_id, payload.message,
                                 str(result.get("response", "")))
    except SQLAlchemyError:
        # A database issue must not hide a successful educational answer.
        history = {"history_status": "unavailable", "session_id": None}
    return {**result, "language": payload.language, **history}

@app.post("/api/v1/fraud/check")
def fraud_check(payload: FraudCheckRequest):

    return analyze_fraud(payload.message)
