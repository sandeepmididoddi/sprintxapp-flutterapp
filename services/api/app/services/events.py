"""Backend-authoritative Events, Razorpay HMAC verification, and atomic QR check-in."""

import hashlib
import hmac
import json
import secrets
import uuid
from datetime import UTC, datetime

from fastapi import HTTPException, status
from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.models.events import (
    Booking,
    BookingStatus,
    Event,
    PaymentOrder,
    PaymentStatus,
    Refund,
    Ticket,
    TicketStatus,
    TicketTier,
    WebhookEvent,
)
from app.models.identity import User
from app.schemas.events import (
    BookingCreateRequest,
    BookingResponse,
    EventCreateRequest,
    EventResponse,
    PaymentVerifyRequest,
    RefundResponse,
    TicketCheckInResponse,
    TicketIssuedResponse,
    TicketTierResponse,
    WebhookResponse,
)


def hash_qr_token(raw_token: str) -> str:
    return hashlib.sha256(raw_token.encode("utf-8")).hexdigest()


def verify_hmac_sha256(secret: str, payload: bytes, expected_sig: str) -> bool:
    if not secret:
        return False
    digest = hmac.new(secret.encode("utf-8"), payload, hashlib.sha256).hexdigest()
    return hmac.compare_digest(digest, expected_sig)


class EventsService:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def create_event(self, organizer: User, payload: EventCreateRequest) -> EventResponse:
        event = Event(
            organizer_user_id=organizer.id,
            title=payload.title,
            description=payload.description,
            venue=payload.venue,
            city=payload.city,
            starts_at=payload.starts_at,
            ends_at=payload.ends_at,
        )
        self._session.add(event)
        await self._session.flush()
        tiers: list[TicketTier] = []
        for t in payload.tiers:
            tier = TicketTier(
                event_id=event.id, name=t.name, price_paise=t.price_paise, capacity=t.capacity
            )
            self._session.add(tier)
            tiers.append(tier)
        await self._session.commit()
        return EventResponse(
            id=event.id,
            organizer_user_id=event.organizer_user_id,
            title=event.title,
            description=event.description,
            venue=event.venue,
            city=event.city,
            starts_at=event.starts_at,
            ends_at=event.ends_at,
            tiers=[TicketTierResponse.model_validate(t) for t in tiers],
        )

    async def list_events(self, limit: int = 30) -> list[EventResponse]:
        events = list(
            (
                await self._session.execute(
                    select(Event).order_by(Event.starts_at.asc()).limit(min(limit, 50))
                )
            )
            .scalars()
            .all()
        )
        results: list[EventResponse] = []
        for ev in events:
            tiers = list(
                (
                    await self._session.execute(
                        select(TicketTier).where(TicketTier.event_id == ev.id)
                    )
                )
                .scalars()
                .all()
            )
            results.append(
                EventResponse(
                    id=ev.id,
                    organizer_user_id=ev.organizer_user_id,
                    title=ev.title,
                    description=ev.description,
                    venue=ev.venue,
                    city=ev.city,
                    starts_at=ev.starts_at,
                    ends_at=ev.ends_at,
                    tiers=[TicketTierResponse.model_validate(t) for t in tiers],
                )
            )
        return results

    async def _issue_tickets_for_booking(self, booking: Booking) -> list[TicketIssuedResponse]:
        existing = list(
            (await self._session.execute(select(Ticket).where(Ticket.booking_id == booking.id)))
            .scalars()
            .all()
        )
        if existing:
            return [
                TicketIssuedResponse(
                    id=t.id,
                    event_id=t.event_id,
                    booking_id=t.booking_id,
                    status=t.status,
                    qr_token=None,
                    issued_at=t.issued_at,
                    checked_in_at=t.checked_in_at,
                )
                for t in existing
            ]
        issued: list[TicketIssuedResponse] = []
        for _ in range(booking.quantity):
            # Opaque random token only — zero PII or payment info inside QR payload!
            raw_token = f"spx_tkt_{secrets.token_urlsafe(24)}"
            ticket = Ticket(
                booking_id=booking.id,
                event_id=booking.event_id,
                owner_user_id=booking.user_id,
                opaque_token_hash=hash_qr_token(raw_token),
                status=TicketStatus.ISSUED,
            )
            self._session.add(ticket)
            await self._session.flush()
            issued.append(
                TicketIssuedResponse(
                    id=ticket.id,
                    event_id=ticket.event_id,
                    booking_id=ticket.booking_id,
                    status=ticket.status,
                    qr_token=raw_token,
                    issued_at=ticket.issued_at,
                    checked_in_at=ticket.checked_in_at,
                )
            )
        return issued

    async def create_booking(
        self,
        event_id: uuid.UUID,
        user: User,
        payload: BookingCreateRequest,
        idempotency_key: str | None = None,
    ) -> BookingResponse:
        if idempotency_key:
            existing = (
                await self._session.execute(
                    select(Booking).where(
                        Booking.user_id == user.id,
                        Booking.idempotency_key == idempotency_key,
                    )
                )
            ).scalar_one_or_none()
            if existing is not None:
                order = (
                    await self._session.execute(
                        select(PaymentOrder).where(PaymentOrder.booking_id == existing.id)
                    )
                ).scalar_one_or_none()
                return BookingResponse(
                    id=existing.id,
                    event_id=existing.event_id,
                    tier_id=existing.tier_id,
                    user_id=existing.user_id,
                    quantity=existing.quantity,
                    amount_paise=existing.amount_paise,
                    status=existing.status,
                    razorpay_order_id=order.provider_order_id if order else None,
                )

        tier = await self._session.get(TicketTier, payload.tier_id)
        if tier is None or tier.event_id != event_id:
            raise HTTPException(status_code=404, detail="Ticket tier not found for this event")
        if tier.sold_count + payload.quantity > tier.capacity:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT, detail="Insufficient ticket availability"
            )

        amount_paise = tier.price_paise * payload.quantity
        booking = Booking(
            event_id=event_id,
            tier_id=tier.id,
            user_id=user.id,
            idempotency_key=idempotency_key,
            quantity=payload.quantity,
            amount_paise=amount_paise,
            status=BookingStatus.CONFIRMED if amount_paise == 0 else BookingStatus.PENDING,
        )
        self._session.add(booking)
        await self._session.flush()

        tickets: list[TicketIssuedResponse] = []
        rp_order_id: str | None = None

        if amount_paise == 0:
            tier.sold_count += payload.quantity
            tickets = await self._issue_tickets_for_booking(booking)
        else:
            rp_order_id = f"order_{secrets.token_hex(10)}"
            self._session.add(
                PaymentOrder(
                    booking_id=booking.id,
                    provider="razorpay",
                    provider_order_id=rp_order_id,
                    amount_paise=amount_paise,
                    status=PaymentStatus.CREATED,
                )
            )
        await self._session.commit()
        return BookingResponse(
            id=booking.id,
            event_id=booking.event_id,
            tier_id=booking.tier_id,
            user_id=booking.user_id,
            quantity=booking.quantity,
            amount_paise=booking.amount_paise,
            status=booking.status,
            razorpay_order_id=rp_order_id,
            tickets=tickets,
        )

    async def verify_payment(
        self, user: User, payload: PaymentVerifyRequest
    ) -> BookingResponse:
        settings = get_settings()
        booking = await self._session.get(Booking, payload.booking_id)
        if booking is None:
            raise HTTPException(status_code=404, detail="Booking not found")
        if booking.user_id != user.id:
            raise HTTPException(status_code=403, detail="Not authorized for this booking")

        order = (
            await self._session.execute(
                select(PaymentOrder).where(
                    PaymentOrder.booking_id == booking.id,
                    PaymentOrder.provider_order_id == payload.razorpay_order_id,
                )
            )
        ).scalar_one_or_none()
        if order is None:
            raise HTTPException(status_code=404, detail="Payment order not found")

        signed_body = f"{payload.razorpay_order_id}|{payload.razorpay_payment_id}".encode()
        if not verify_hmac_sha256(
            settings.razorpay_key_secret, signed_body, payload.razorpay_signature
        ):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid Razorpay payment signature",
            )

        if booking.status != BookingStatus.CONFIRMED:
            order.provider_payment_id = payload.razorpay_payment_id
            order.status = PaymentStatus.VERIFIED
            booking.status = BookingStatus.CONFIRMED
            tier = await self._session.get(TicketTier, booking.tier_id)
            if tier is not None:
                tier.sold_count += booking.quantity

        tickets = await self._issue_tickets_for_booking(booking)
        await self._session.commit()
        return BookingResponse(
            id=booking.id,
            event_id=booking.event_id,
            tier_id=booking.tier_id,
            user_id=booking.user_id,
            quantity=booking.quantity,
            amount_paise=booking.amount_paise,
            status=booking.status,
            razorpay_order_id=order.provider_order_id,
            tickets=tickets,
        )

    async def handle_razorpay_webhook(
        self, raw_body: bytes, signature: str, event_id: str
    ) -> WebhookResponse:
        settings = get_settings()
        if not verify_hmac_sha256(settings.razorpay_webhook_secret, raw_body, signature):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid webhook signature"
            )
        existing = (
            await self._session.execute(
                select(WebhookEvent.id).where(
                    WebhookEvent.provider == "razorpay",
                    WebhookEvent.event_id == event_id,
                )
            )
        ).scalar_one_or_none()
        if existing is not None:
            return WebhookResponse(status="ignored", deduplicated=True)

        body = json.loads(raw_body.decode("utf-8"))
        event_type = str(body.get("event", "unknown"))
        self._session.add(
            WebhookEvent(provider="razorpay", event_id=event_id, event_type=event_type)
        )
        if event_type == "payment.captured":
            entity = body.get("payload", {}).get("payment", {}).get("entity", {})
            order_id = entity.get("order_id")
            payment_id = entity.get("id")
            if order_id:
                order = (
                    await self._session.execute(
                        select(PaymentOrder).where(PaymentOrder.provider_order_id == order_id)
                    )
                ).scalar_one_or_none()
                if order is not None and order.status != PaymentStatus.VERIFIED:
                    order.status = PaymentStatus.VERIFIED
                    order.provider_payment_id = payment_id
                    booking = await self._session.get(Booking, order.booking_id)
                    if booking is not None and booking.status == BookingStatus.PENDING:
                        booking.status = BookingStatus.CONFIRMED
                        tier = await self._session.get(TicketTier, booking.tier_id)
                        if tier is not None:
                            tier.sold_count += booking.quantity
                        await self._issue_tickets_for_booking(booking)
        await self._session.commit()
        return WebhookResponse(status="processed", deduplicated=False)

    async def check_in_ticket(
        self, organizer: User, qr_token: str
    ) -> TicketCheckInResponse:
        token_hash = hash_qr_token(qr_token)
        ticket = (
            await self._session.execute(
                select(Ticket).where(Ticket.opaque_token_hash == token_hash)
            )
        ).scalar_one_or_none()
        if ticket is None:
            raise HTTPException(status_code=404, detail="Invalid ticket QR code")
        event = await self._session.get(Event, ticket.event_id)
        if event is None or event.organizer_user_id != organizer.id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Only the event organizer can check in tickets",
            )
        now = datetime.now(UTC)
        # Atomic one-time conditional UPDATE prevents double check-in race conditions
        result = await self._session.execute(
            update(Ticket)
            .where(Ticket.id == ticket.id, Ticket.status == TicketStatus.ISSUED)
            .values(status=TicketStatus.CHECKED_IN, checked_in_at=now)
        )
        if result.rowcount != 1:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Ticket has already been checked in or revoked",
            )
        await self._session.commit()
        return TicketCheckInResponse(
            ticket_id=ticket.id,
            event_id=ticket.event_id,
            status=TicketStatus.CHECKED_IN,
            checked_in_at=now,
        )

    async def refund_booking(
        self, booking_id: uuid.UUID, actor: User, reason: str | None = None
    ) -> RefundResponse:
        booking = await self._session.get(Booking, booking_id)
        if booking is None:
            raise HTTPException(status_code=404, detail="Booking not found")
        if booking.user_id != actor.id:
            raise HTTPException(status_code=403, detail="Not authorized for this booking")
        if booking.status != BookingStatus.CONFIRMED:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT, detail="Only confirmed bookings can refund"
            )
        booking.status = BookingStatus.REFUNDED
        refund = Refund(booking_id=booking.id, amount_paise=booking.amount_paise, reason=reason)
        self._session.add(refund)
        await self._session.commit()
        return RefundResponse(
            refund_id=refund.id,
            booking_id=booking.id,
            amount_paise=refund.amount_paise,
            status=booking.status,
        )
