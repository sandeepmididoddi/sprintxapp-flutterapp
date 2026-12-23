"""Pydantic v2 schemas for Phase 2 authentication, onboarding, profile, and RBAC."""

import uuid
from datetime import date, datetime

from pydantic import BaseModel, ConfigDict, Field

from app.models.identity import FIGMA_PERSONAS, UserStatus


class VerifiedIdentity(BaseModel):
    """Normalized identity claims produced by a TokenVerifier."""

    provider: str = "firebase"
    provider_uid: str
    email: str | None = None
    email_verified: bool = False
    display_name: str | None = None


class UserProfileResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    first_name: str | None = None
    last_name: str | None = None
    display_name: str | None = None
    username: str | None = None
    date_of_birth: date | None = None
    phone_number: str | None = None
    gender: str | None = None
    education: str | None = None
    experience: str | None = None
    headline: str | None = None
    bio: str | None = None
    location: str | None = None
    primary_persona: str | None = None
    interests: list[str] = Field(default_factory=list)


class UserResponse(BaseModel):
    id: uuid.UUID
    status: UserStatus
    onboarding_completed: bool
    email: str | None = None
    email_verified: bool = False
    roles: list[str]
    profile: UserProfileResponse | None = None
    created_at: datetime
    updated_at: datetime


class AuthSessionResponse(BaseModel):
    user: UserResponse
    is_new_user: bool


class OnboardingCompleteRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    first_name: str = Field(min_length=1, max_length=80)
    last_name: str = Field(min_length=1, max_length=80)
    username: str = Field(min_length=3, max_length=64, pattern=r"^[a-zA-Z0-9._-]+$")
    date_of_birth: date | None = None
    phone_number: str | None = Field(default=None, max_length=32)
    location: str | None = Field(default=None, max_length=160)
    primary_persona: str = Field(
        min_length=1,
        max_length=64,
        description=f"One of: {', '.join(FIGMA_PERSONAS)}",
    )
    interests: list[str] = Field(default_factory=list, max_length=25)


class ProfileUpdateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    first_name: str | None = Field(default=None, min_length=1, max_length=80)
    last_name: str | None = Field(default=None, min_length=1, max_length=80)
    display_name: str | None = Field(default=None, min_length=1, max_length=160)
    username: str | None = Field(
        default=None, min_length=3, max_length=64, pattern=r"^[a-zA-Z0-9._-]+$"
    )
    date_of_birth: date | None = None
    phone_number: str | None = Field(default=None, max_length=32)
    gender: str | None = Field(default=None, max_length=32)
    education: str | None = Field(default=None, max_length=160)
    experience: str | None = Field(default=None, max_length=200)
    headline: str | None = Field(default=None, max_length=200)
    bio: str | None = Field(default=None, max_length=2000)
    location: str | None = Field(default=None, max_length=160)
    primary_persona: str | None = Field(default=None, max_length=64)
    interests: list[str] | None = Field(default=None, max_length=25)


class DeleteAccountResponse(BaseModel):
    status: str
    user_id: uuid.UUID


class AdminUserSummary(BaseModel):
    id: uuid.UUID
    status: UserStatus
    onboarding_completed: bool
    email: str | None = None
    username: str | None = None
    roles: list[str]
    created_at: datetime
