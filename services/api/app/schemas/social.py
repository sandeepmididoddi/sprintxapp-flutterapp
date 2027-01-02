"""Pydantic v2 schemas for Phase 3 Core Social Platform."""

import uuid
from datetime import date, datetime

from pydantic import BaseModel, ConfigDict, Field

from app.models.social import ConnectionStatus, MediaStatus, ReactionKind, SprintStage


class PublicProfileResponse(BaseModel):
    user_id: uuid.UUID
    display_name: str | None = None
    username: str | None = None
    headline: str | None = None
    bio: str | None = None
    location: str | None = None
    primary_persona: str | None = None
    interests: list[str] = Field(default_factory=list)
    followers_count: int = 0
    connections_count: int = 0
    articles_count: int = 0
    is_following: bool = False


class StartupCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str = Field(min_length=2, max_length=160)
    slug: str = Field(min_length=2, max_length=160, pattern=r"^[a-z0-9-]+$")
    tagline: str | None = Field(default=None, max_length=240)
    description: str | None = Field(default=None, max_length=4000)
    category: str | None = Field(default=None, max_length=64)
    stage: SprintStage = SprintStage.IDEATION
    location: str | None = Field(default=None, max_length=160)
    website_url: str | None = Field(default=None, max_length=500)


class StartupResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    owner_user_id: uuid.UUID
    name: str
    slug: str
    tagline: str | None = None
    description: str | None = None
    category: str | None = None
    stage: SprintStage
    location: str | None = None
    website_url: str | None = None
    created_at: datetime
    updated_at: datetime


class PostCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    title: str | None = Field(default=None, max_length=200)
    body: str = Field(min_length=1, max_length=5000)
    category: str | None = Field(default=None, max_length=64)
    location: str | None = Field(default=None, max_length=160)
    startup_id: uuid.UUID | None = None


class PostResponse(BaseModel):
    id: uuid.UUID
    author_user_id: uuid.UUID
    author_display_name: str | None = None
    author_headline: str | None = None
    startup_id: uuid.UUID | None = None
    title: str | None = None
    body: str
    category: str | None = None
    location: str | None = None
    likes_count: int = 0
    bookmarks_count: int = 0
    comments_count: int = 0
    reposts_count: int = 0
    liked_by_me: bool = False
    bookmarked_by_me: bool = False
    reposted_by_me: bool = False
    from_connection: bool = False
    created_at: datetime
    updated_at: datetime


class FeedPageResponse(BaseModel):
    """Cursor-paginated response for Threads/X-style infinite feeds."""

    items: list[PostResponse]
    next_cursor: str | None = None
    has_more: bool = False


class DirectoryPageResponse(BaseModel):
    """Cursor-paginated response for the 3-tier Connections directory."""

    tier: str
    items: list[PublicProfileResponse]
    next_cursor: str | None = None
    has_more: bool = False


class ReactionToggleRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    kind: ReactionKind


class ReactionToggleResponse(BaseModel):
    post_id: uuid.UUID
    kind: ReactionKind
    active: bool
    count: int


class CommentCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    body: str = Field(min_length=1, max_length=2000)


class CommentResponse(BaseModel):
    id: uuid.UUID
    post_id: uuid.UUID
    author_user_id: uuid.UUID
    author_display_name: str | None = None
    body: str
    created_at: datetime


class FollowResponse(BaseModel):
    target_user_id: uuid.UUID
    following: bool
    followers_count: int


class ConnectionRequestCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    target_user_id: uuid.UUID


class ConnectionRespondRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    status: ConnectionStatus


class ConnectionResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    requester_user_id: uuid.UUID
    addressee_user_id: uuid.UUID
    status: ConnectionStatus
    created_at: datetime
    updated_at: datetime


class SprintCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    title: str = Field(min_length=2, max_length=200)
    target_date: date | None = None
    stage: SprintStage = SprintStage.IDEATION
    startup_id: uuid.UUID | None = None
    problem: str | None = Field(default=None, max_length=3000)
    solution: str | None = Field(default=None, max_length=3000)
    prototype: str | None = Field(default=None, max_length=3000)
    market_research: str | None = Field(default=None, max_length=3000)
    pilot_programs: str | None = Field(default=None, max_length=3000)
    funding: str | None = Field(default=None, max_length=1000)
    pitchdeck_locked: bool = True


class SprintUpdateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    title: str | None = Field(default=None, min_length=2, max_length=200)
    target_date: date | None = None
    stage: SprintStage | None = None
    problem: str | None = Field(default=None, max_length=3000)
    solution: str | None = Field(default=None, max_length=3000)
    prototype: str | None = Field(default=None, max_length=3000)
    market_research: str | None = Field(default=None, max_length=3000)
    pilot_programs: str | None = Field(default=None, max_length=3000)
    funding: str | None = Field(default=None, max_length=1000)
    pitchdeck_locked: bool | None = None


class SprintResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    owner_user_id: uuid.UUID
    startup_id: uuid.UUID | None = None
    title: str
    target_date: date | None = None
    stage: SprintStage
    problem: str | None = None
    solution: str | None = None
    prototype: str | None = None
    market_research: str | None = None
    pilot_programs: str | None = None
    funding: str | None = None
    pitchdeck_locked: bool
    created_at: datetime
    updated_at: datetime


class MediaUploadRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    purpose: str = Field(min_length=2, max_length=48)
    mime_type: str = Field(min_length=3, max_length=128)
    size_bytes: int = Field(gt=0, le=25 * 1024 * 1024)


class MediaUploadResponse(BaseModel):
    id: uuid.UUID
    object_key: str
    status: MediaStatus
    upload_url: str | None = None
    upload_url_status: str


class ExploreResponse(BaseModel):
    recommended_users: list[PublicProfileResponse]
    connections: list[PublicProfileResponse]
    startups: list[StartupResponse]


class SearchResponse(BaseModel):
    query: str
    users: list[PublicProfileResponse]
    startups: list[StartupResponse]
    posts: list[PostResponse]
