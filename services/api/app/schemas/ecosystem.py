"""Pydantic v2 schemas for Phase 5 Ecosystem Modules."""

import uuid
from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field

from app.models.ecosystem import HubType, MembershipStatus, RequestStatus


class CommunityCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str = Field(min_length=2, max_length=160)
    slug: str = Field(min_length=2, max_length=160, pattern=r"^[a-z0-9-]+$")
    description: str | None = Field(default=None, max_length=2000)
    category: str | None = Field(default=None, max_length=64)


class CommunityResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    owner_user_id: uuid.UUID
    name: str
    slug: str
    description: str | None = None
    category: str | None = None
    members_count: int
    created_at: datetime


class CommunityMembershipResponse(BaseModel):
    community_id: uuid.UUID
    user_id: uuid.UUID
    status: MembershipStatus


class JobCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    title: str = Field(min_length=2, max_length=200)
    company_name: str = Field(min_length=2, max_length=160)
    location: str | None = Field(default=None, max_length=160)
    job_type: str = Field(default="FULL_TIME", max_length=48)
    description: str = Field(min_length=5, max_length=4000)
    startup_id: uuid.UUID | None = None


class JobResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    poster_user_id: uuid.UUID
    startup_id: uuid.UUID | None = None
    title: str
    company_name: str
    location: str | None = None
    job_type: str
    description: str
    is_active: bool
    created_at: datetime


class JobApplyRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    note: str | None = Field(default=None, max_length=2000)


class JobApplicationResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    job_id: uuid.UUID
    applicant_user_id: uuid.UUID
    note: str | None = None
    status: RequestStatus
    created_at: datetime


class MentorshipCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    mentor_user_id: uuid.UUID
    topic: str = Field(min_length=2, max_length=160)
    message: str | None = Field(default=None, max_length=2000)


class MentorshipRespondRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    status: RequestStatus


class MentorshipResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    mentee_user_id: uuid.UUID
    mentor_user_id: uuid.UUID
    topic: str
    message: str | None = None
    status: RequestStatus
    created_at: datetime


class HubCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str = Field(min_length=2, max_length=160)
    hub_type: HubType = HubType.INNOVATION_HUB
    location: str | None = Field(default=None, max_length=160)
    description: str | None = Field(default=None, max_length=2000)
    website_url: str | None = Field(default=None, max_length=500)


class HubResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    name: str
    hub_type: HubType
    location: str | None = None
    description: str | None = None
    website_url: str | None = None
    created_at: datetime
