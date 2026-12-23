"""Phase 4 REST API routes for durable chat, receipts, notifications, and FCM device tokens."""

import uuid

from fastapi import APIRouter, Query, status

from app.auth.dependencies import CurrentUserDep, DbSessionDep
from app.schemas.comm import (
    ConversationCreateRequest,
    ConversationResponse,
    DeviceTokenRegisterRequest,
    DeviceTokenResponse,
    MessageCreateRequest,
    MessageResponse,
    NotificationResponse,
    ReceiptResponse,
    ReceiptUpdateRequest,
)
from app.services.comm import CommService

router = APIRouter(tags=["communication"])


@router.post(
    "/conversations",
    response_model=ConversationResponse,
    status_code=status.HTTP_201_CREATED,
)
async def create_conversation(
    payload: ConversationCreateRequest, actor: CurrentUserDep, session: DbSessionDep
) -> ConversationResponse:
    return await CommService(session).create_conversation(actor, payload)


@router.get("/conversations", response_model=list[ConversationResponse])
async def list_conversations(
    user: CurrentUserDep, session: DbSessionDep
) -> list[ConversationResponse]:
    return await CommService(session).list_conversations(user)


@router.post(
    "/conversations/{conversation_id}/messages",
    response_model=MessageResponse,
    status_code=status.HTTP_201_CREATED,
)
async def send_message(
    conversation_id: uuid.UUID,
    payload: MessageCreateRequest,
    sender: CurrentUserDep,
    session: DbSessionDep,
) -> MessageResponse:
    return await CommService(session).send_message(conversation_id, sender, payload)


@router.get("/conversations/{conversation_id}/messages", response_model=list[MessageResponse])
async def list_messages(
    conversation_id: uuid.UUID,
    viewer: CurrentUserDep,
    session: DbSessionDep,
    limit: int = Query(default=50, ge=1, le=100),
) -> list[MessageResponse]:
    return await CommService(session).list_messages(conversation_id, viewer, limit=limit)


@router.post("/messages/{message_id}/receipt", response_model=ReceiptResponse)
async def upsert_receipt(
    message_id: uuid.UUID,
    payload: ReceiptUpdateRequest,
    user: CurrentUserDep,
    session: DbSessionDep,
) -> ReceiptResponse:
    return await CommService(session).upsert_receipt(message_id, user, payload.status)


@router.get("/notifications", response_model=list[NotificationResponse])
async def list_notifications(
    viewer: CurrentUserDep,
    session: DbSessionDep,
    tab: str = Query(default="all", pattern="^(all|mentions|replies)$"),
    include_archived: bool = False,
) -> list[NotificationResponse]:
    return await CommService(session).list_notifications(
        viewer, tab=tab, include_archived=include_archived
    )


@router.post("/notifications/{notification_id}/read", response_model=NotificationResponse)
async def mark_notification_read(
    notification_id: uuid.UUID, viewer: CurrentUserDep, session: DbSessionDep
) -> NotificationResponse:
    return await CommService(session).mark_notification(notification_id, viewer, is_read=True)


@router.post("/notifications/{notification_id}/archive", response_model=NotificationResponse)
async def archive_notification(
    notification_id: uuid.UUID, viewer: CurrentUserDep, session: DbSessionDep
) -> NotificationResponse:
    return await CommService(session).mark_notification(notification_id, viewer, archived=True)


@router.post("/devices/token", response_model=DeviceTokenResponse)
async def register_device_token(
    payload: DeviceTokenRegisterRequest, user: CurrentUserDep, session: DbSessionDep
) -> DeviceTokenResponse:
    return await CommService(session).register_device_token(user, payload)
