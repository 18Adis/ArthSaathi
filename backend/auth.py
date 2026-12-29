import os
from datetime import datetime, timedelta, timezone
from uuid import UUID

import jwt

from fastapi import APIRouter, Depends, HTTPException
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from pydantic import BaseModel, EmailStr, SecretStr, Field, ConfigDict
from pwdlib import PasswordHash
from sqlalchemy import select
from sqlalchemy.orm import Session
from sqlalchemy.exc import IntegrityError

from database import get_db
from models import User, UserPreference


router = APIRouter(
    prefix="/api/v1/auth",
    tags=["Authentication"]
)

SECRET_KEY = os.environ["JWT_SECRET_KEY"]

if len(SECRET_KEY) < 32:
    raise RuntimeError("JWT secret key is too short")

ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = 30
ISSUER = "arthsaathi"
AUDIENCE = "arthsaathi-api"

password_hasher = PasswordHash.recommended()
dummy_hash = password_hasher.hash("dummy-password-for-verification")

bearer_scheme = HTTPBearer(auto_error=False)


# Request schemas

class RegisterRequest(BaseModel):
    name: str = Field(min_length=1, max_length=100)
    email: EmailStr
    password: SecretStr


class LoginRequest(BaseModel):
    email: EmailStr
    password: SecretStr


class UserResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    name: str
    email: str


# Generate access token

def create_access_token(user_id: UUID):
    now = datetime.now(timezone.utc)

    payload = {
        "sub": str(user_id),
        "iat": now,
        "exp": now + timedelta(
            minutes=ACCESS_TOKEN_EXPIRE_MINUTES
        ),
        "iss": ISSUER,
        "aud": AUDIENCE
    }

    return jwt.encode(
        payload,
        SECRET_KEY,
        algorithm=ALGORITHM
    )


# Verify authenticated user

def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
    db: Session = Depends(get_db)
):
    error = HTTPException(
        status_code=401,
        detail="Invalid or expired access token",
        headers={"WWW-Authenticate": "Bearer"}
    )

    if credentials is None:
        raise error

    try:
        payload = jwt.decode(
            credentials.credentials,
            SECRET_KEY,
            algorithms=[ALGORITHM],
            issuer=ISSUER,
            audience=AUDIENCE,
            options={"require": ["sub", "iat", "exp"]}
        )

        user_id = UUID(payload["sub"])

    except (jwt.InvalidTokenError, ValueError, KeyError, TypeError):
        raise error

    user = db.get(User, user_id)

    if user is None:
        raise error

    return user


# Registration

@router.post(
    "/register",
    response_model=UserResponse,
    status_code=201
)
def register(
    request: RegisterRequest,
    db: Session = Depends(get_db)
):
    password = request.password.get_secret_value()
    name = request.name.strip()
    email = str(request.email).casefold()

    if not name:
        raise HTTPException(
            status_code=400,
            detail="Name cannot be empty"
        )

    if not 12 <= len(password) <= 128:
        raise HTTPException(
            status_code=400,
            detail="Password must contain 12 to 128 characters"
        )

    user = User(
        name=name,
        email=email,
        password_hash=password_hasher.hash(password)
    )

    try:
        db.add(user)
        db.flush()

        db.add(
            UserPreference(user_id=user.id)
        )

        db.commit()
        db.refresh(user)

    except IntegrityError:
        db.rollback()

        raise HTTPException(
            status_code=409,
            detail="Unable to create account"
        )

    return user


# Login

@router.post("/login")
def login(
    request: LoginRequest,
    db: Session = Depends(get_db)
):
    email = str(request.email).casefold()
    password = request.password.get_secret_value()

    if len(password) > 128:
        raise HTTPException(
            status_code=401,
            detail="Invalid email or password"
        )

    user = db.scalar(
        select(User).where(User.email == email)
    )

    stored_hash = (
        user.password_hash if user else dummy_hash
    )

    valid = password_hasher.verify(
        password,
        stored_hash
    )

    if user is None or not valid:
        raise HTTPException(
            status_code=401,
            detail="Invalid email or password"
        )

    return {
        "access_token": create_access_token(user.id),
        "token_type": "bearer",
        "expires_in": ACCESS_TOKEN_EXPIRE_MINUTES * 60
    }


# Current user profile

@router.get("/me", response_model=UserResponse)
def get_profile(
    current_user: User = Depends(get_current_user)
):
    return current_user