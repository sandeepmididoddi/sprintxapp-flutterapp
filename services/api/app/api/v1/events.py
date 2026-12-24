"""Phase 6 REST API routes for Events, Bookings, Razorpay Verification, Webhooks & QR Check-In."""

import uuid

from fastapi import APIRouter, Header, Request, status

from app.auth.dependencies import CurrentUserDep, DbSessionDep
from app.schemas.events import (
    BookingCreateRequest,
    BookingResponse,
    EventCreateRequest,
    EventResponse,
    PaymentVerifyRequest,
    RefundRequest,
    RefundResponse,
    TicketCheckInRequest,
    TicketCheckInResponse,
    WebhookResponse,
)
from app.services.events import EventsService

router = APIRouter(tags=["events", "payments", "tickets"])


@router.post("/events", response_model=EventResponse, status_code=status.HTTP_201_CREATED)
async def create_event(
    payload: EventCreateRequest, organizer: CurrentUserDep, session: DbSessionDep
) -> EventResponse:
    return await EventsService(session).create_event(organizer, payload)


@router.get("/events", response_model=list[EventResponse])
async def list_events(_: CurrentUserDep, session: DbSessionDep) -> list[EventResponse]:
    return await EventsService(session).list_events()


@router.post(
    "/events/{event_id}/bookings",
    response_model=BookingResponse,
    status_code=status.HTTP_201_CREATED,
)
async def create_booking(
    event_id: uuid.UUID,
    payload: BookingCreateRequest,
    user: CurrentUserDep,
    session: DbSessionDep,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
) -> BookingResponse:
    return await EventsService(session).create_booking(
        event_id, user, payload, idempotency_key=idempotency_key
    )


@router.post("/payments/razorpay/verify", response_model=BookingResponse)
async def verify_razorpay_payment(
    payload: PaymentVerifyRequest, user: CurrentUserDep, session: DbSessionDep
) -> BookingResponse:
    return await EventsService(session).verify_payment(user, payload)


@router.post("/webhooks/razorpay", response_model=WebhookResponse)
async def razorpay_webhook(
    request: Request,
    session: DbSessionDep,
    x_razorpay_signature: str = Header(default="", alias="X-Razorpay-Signature"),
    x_razorpay_event_id: str = Header(default="", alias="X-Razorpay-Event-Id"),
) -> WebhookResponse:
    raw_body = await request.body()
    return await EventsService(session).handle_razorpay_webhook(
        raw_body, x_razorpay_signature, x_razorpay_event_id
    )


@router.post("/tickets/check-in", response_model=TicketCheckInResponse)
async def check_in_ticket(
    payload: TicketCheckInRequest, organizer: CurrentUserDep, session: DbSessionDep
) -> TicketCheckInResponse:
    return await EventsService(session).check_in_ticket(organizer, payload.qr_token)


@router.post("/bookings/{booking_id}/refund", response_model=RefundResponse)
async def refund_booking(
    booking_id: uuid.UUID,
    payload: RefundRequest,
    user: CurrentUserDep,
    session: DbSessionDep,
) -> RefundResponse:
    return await EventsService(session).refund_booking(booking_id, user, reason=payload.reason)
