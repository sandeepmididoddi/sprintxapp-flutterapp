"""Business logic for durable chat, receipts, outbox events, notifications, and device tokens."""

import uuid

from fastapi import HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.comm import (
    Conversation,
    ConversationMember,
    DeviceToken,
    Message,
    MessageReceipt,
    Notification,
    NotificationCategory,
    OutboxEvent,
    ReceiptStatus,
)
from app.models.identity import User
from app.schemas.comm import (
    ConversationCreateRequest,
    ConversationResponse,
    DeviceTokenRegisterRequest,
    DeviceTokenResponse,
    MessageCreateRequest,
    MessageResponse,
    NotificationResponse,
    ReceiptResponse,
)


class CommService:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def _require_membership(self, conversation_id: uuid.UUID, user_id: uuid.UUID) -> None:
        member = (
            await self._session.execute(
                select(ConversationMember.id).where(
                    ConversationMember.conversation_id == conversation_id,
                    ConversationMember.user_id == user_id,
                )
            )
        ).scalar_one_or_none()
        if member is None:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Not a member of this conversation",
            )

    async def _member_ids(self, conversation_id: uuid.UUID) -> list[uuid.UUID]:
        rows = (
            await self._session.execute(
                select(ConversationMember.user_id).where(
                    ConversationMember.conversation_id == conversation_id
                )
            )
        ).scalars()
        return list(rows)

    async def create_conversation(
        self, actor: User, payload: ConversationCreateRequest
    ) -> ConversationResponse:
        unique_members = set(payload.member_user_ids) | {actor.id}
        if len(unique_members) < 2:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                detail="Conversation requires at least 2 distinct members",
            )
        for uid in unique_members:
            if await self._session.get(User, uid) is None:
                raise HTTPException(
                    status_code=status.HTTP_404_NOT_FOUND,
                    detail=f"User {uid} not found",
                )
        conv = Conversation(is_group=payload.is_group, title=payload.title)
        self._session.add(conv)
        await self._session.flush()
        for uid in unique_members:
            self._session.add(ConversationMember(conversation_id=conv.id, user_id=uid))
        await self._session.commit()
        return ConversationResponse(
            id=conv.id,
            is_group=conv.is_group,
            title=conv.title,
            member_user_ids=sorted(unique_members),
            created_at=conv.created_at,
            updated_at=conv.updated_at,
        )

    async def list_conversations(self, user: User) -> list[ConversationResponse]:
        conv_ids = list(
            (
                await self._session.execute(
                    select(ConversationMember.conversation_id).where(
                        ConversationMember.user_id == user.id
                    )
                )
            )
            .scalars()
            .all()
        )
        if not conv_ids:
            return []
        convs = list(
            (
                await self._session.execute(
                    select(Conversation)
                    .where(Conversation.id.in_(conv_ids))
                    .order_by(Conversation.updated_at.desc())
                )
            )
            .scalars()
            .all()
        )
        results: list[ConversationResponse] = []
        for c in convs:
            results.append(
                ConversationResponse(
                    id=c.id,
                    is_group=c.is_group,
                    title=c.title,
                    member_user_ids=sorted(await self._member_ids(c.id)),
                    created_at=c.created_at,
                    updated_at=c.updated_at,
                )
            )
        return results

    async def send_message(
        self,
        conversation_id: uuid.UUID,
        sender: User,
        payload: MessageCreateRequest,
    ) -> MessageResponse:
        await self._require_membership(conversation_id, sender.id)

        # Idempotent retry support via (sender_user_id, client_message_id)
        if payload.client_message_id:
            existing = (
                await self._session.execute(
                    select(Message).where(
                        Message.sender_user_id == sender.id,
                        Message.client_message_id == payload.client_message_id,
                    )
                )
            ).scalar_one_or_none()
            if existing is not None:
                return MessageResponse.model_validate(existing)

        msg = Message(
            conversation_id=conversation_id,
            sender_user_id=sender.id,
            client_message_id=payload.client_message_id,
            body=payload.body,
        )
        self._session.add(msg)
        await self._session.flush()

        # Transactional outbox + in-app notification row committed atomically with message
        member_ids = await self._member_ids(conversation_id)
        recipients = [uid for uid in member_ids if uid != sender.id]
        for rid in recipients:
            self._session.add(
                Notification(
                    recipient_user_id=rid,
                    actor_user_id=sender.id,
                    category=NotificationCategory.REPLY,
                    title="New message",
                    body=payload.body[:160],
                    action_type="open_chat",
                )
            )
        self._session.add(
            OutboxEvent(
                event_type="chat.message.persisted",
                payload_json={
                    "message_id": str(msg.id),
                    "conversation_id": str(conversation_id),
                    "sender_user_id": str(sender.id),
                    "recipient_user_ids": [str(uid) for uid in recipients],
                },
            )
        )
        await self._session.commit()
        return MessageResponse.model_validate(msg)

    async def list_messages(
        self,
        conversation_id: uuid.UUID,
        viewer: User,
        limit: int = 50,
    ) -> list[MessageResponse]:
        await self._require_membership(conversation_id, viewer.id)
        rows = (
            await self._session.execute(
                select(Message)
                .where(Message.conversation_id == conversation_id)
                .order_by(Message.created_at.asc())
                .limit(min(limit, 100))
            )
        ).scalars()
        return [MessageResponse.model_validate(m) for m in rows]

    async def upsert_receipt(
        self,
        message_id: uuid.UUID,
        user: User,
        receipt_status: ReceiptStatus,
    ) -> ReceiptResponse:
        msg = await self._session.get(Message, message_id)
        if msg is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Message not found")
        await self._require_membership(msg.conversation_id, user.id)
        existing = (
            await self._session.execute(
                select(MessageReceipt).where(
                    MessageReceipt.message_id == message_id,
                    MessageReceipt.user_id == user.id,
                )
            )
        ).scalar_one_or_none()
        if existing is None:
            existing = MessageReceipt(
                message_id=message_id, user_id=user.id, status=receipt_status
            )
            self._session.add(existing)
        else:
            existing.status = receipt_status
        await self._session.commit()
        return ReceiptResponse(
            message_id=existing.message_id,
            user_id=existing.user_id,
            status=existing.status,
            updated_at=existing.updated_at,
        )

    async def list_notifications(
        self, viewer: User, tab: str = "all", include_archived: bool = False
    ) -> list[NotificationResponse]:
        stmt = select(Notification).where(Notification.recipient_user_id == viewer.id)
        if not include_archived:
            stmt = stmt.where(Notification.archived.is_(False))
        if tab == "mentions":
            stmt = stmt.where(Notification.category == NotificationCategory.MENTION)
        elif tab == "replies":
            stmt = stmt.where(Notification.category == NotificationCategory.REPLY)
        stmt = stmt.order_by(Notification.created_at.desc()).limit(50)
        rows = (await self._session.execute(stmt)).scalars()
        return [NotificationResponse.model_validate(n) for n in rows]

    async def mark_notification(
        self,
        notification_id: uuid.UUID,
        viewer: User,
        *,
        is_read: bool = False,
        archived: bool = False,
    ) -> NotificationResponse:
        notif = await self._session.get(Notification, notification_id)
        if notif is None:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND, detail="Notification not found"
            )
        if notif.recipient_user_id != viewer.id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Cannot modify another user's notification",
            )
        if is_read:
            notif.is_read = True
        if archived:
            notif.archived = True
        await self._session.commit()
        return NotificationResponse.model_validate(notif)

    async def register_device_token(
        self, user: User, payload: DeviceTokenRegisterRequest
    ) -> DeviceTokenResponse:
        existing = (
            await self._session.execute(
                select(DeviceToken).where(DeviceToken.token == payload.token)
            )
        ).scalar_one_or_none()
        if existing is not None:
            existing.user_id = user.id
            existing.platform = payload.platform
            await self._session.commit()
            return DeviceTokenResponse(id=existing.id, platform=existing.platform, registered=True)
        record = DeviceToken(user_id=user.id, platform=payload.platform, token=payload.token)
        self._session.add(record)
        await self._session.commit()
        return DeviceTokenResponse(id=record.id, platform=record.platform, registered=True)
