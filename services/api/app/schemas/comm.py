"""Pydantic v2 schemas for Phase 4 Chat & Outbox Notifications."""

import uuid
from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field

from app.models.comm import NotificationCategory, ReceiptStatus


class ConversationCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    member_user_ids: list[uuid.UUID] = Field(min_length=1, max_length=50)
    is_group: bool = False
    title: str | None = Field(default=None, max_length=160)


class ConversationResponse(BaseModel):
    id: uuid.UUID
    is_group: bool
    title: str | None = None
    member_user_ids: list[uuid.UUID]
    created_at: datetime
    updated_at: datetime


class MessageCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    body: str = Field(min_length=1, max_length=4000)
    client_message_id: str | None = Field(default=None, min_length=1, max_length=128)


class MessageResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    conversation_id: uuid.UUID
    sender_user_id: uuid.UUID
    client_message_id: str | None = None
    body: str
    created_at: datetime


class ReceiptUpdateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    status: ReceiptStatus


class ReceiptResponse(BaseModel):
    message_id: uuid.UUID
    user_id: uuid.UUID
    status: ReceiptStatus
    updated_at: datetime


class NotificationResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    recipient_user_id: uuid.UUID
    actor_user_id: uuid.UUID | None = None
    category: NotificationCategory
    title: str
    body: str
    action_type: str | None = None
    is_read: bool
    archived: bool
    created_at: datetime


class DeviceTokenRegisterRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    platform: str = Field(pattern="^(android|ios|web)$")
    token: str = Field(min_length=10, max_length=512)


class DeviceTokenResponse(BaseModel):
    id: uuid.UUID
    platform: str
    registered: bool
