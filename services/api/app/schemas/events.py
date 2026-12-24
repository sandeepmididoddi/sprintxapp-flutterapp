"""Pydantic v2 schemas for Phase 6 Events, Razorpay Payments, and QR Tickets."""

import uuid
from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field

from app.models.events import BookingStatus, TicketStatus


class TicketTierCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str = Field(min_length=1, max_length=120)
    price_paise: int = Field(ge=0)
    capacity: int = Field(ge=1, le=100000)


class TicketTierResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    event_id: uuid.UUID
    name: str
    price_paise: int
    capacity: int
    sold_count: int


class EventCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    title: str = Field(min_length=2, max_length=200)
    description: str | None = Field(default=None, max_length=4000)
    venue: str | None = Field(default=None, max_length=240)
    city: str | None = Field(default=None, max_length=120)
    starts_at: datetime
    ends_at: datetime | None = None
    tiers: list[TicketTierCreateRequest] = Field(min_length=1, max_length=20)


class EventResponse(BaseModel):
    id: uuid.UUID
    organizer_user_id: uuid.UUID
    title: str
    description: str | None = None
    venue: str | None = None
    city: str | None = None
    starts_at: datetime
    ends_at: datetime | None = None
    tiers: list[TicketTierResponse]


class BookingCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    tier_id: uuid.UUID
    quantity: int = Field(default=1, ge=1, le=10)


class TicketIssuedResponse(BaseModel):
    id: uuid.UUID
    event_id: uuid.UUID
    booking_id: uuid.UUID
    status: TicketStatus
    # Opaque QR token returned ONLY on issuance (hash stored in DB; never contains PII/payment info)
    qr_token: str | None = None
    issued_at: datetime
    checked_in_at: datetime | None = None


class BookingResponse(BaseModel):
    id: uuid.UUID
    event_id: uuid.UUID
    tier_id: uuid.UUID
    user_id: uuid.UUID
    quantity: int
    amount_paise: int
    status: BookingStatus
    razorpay_order_id: str | None = None
    tickets: list[TicketIssuedResponse] = Field(default_factory=list)


class PaymentVerifyRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    booking_id: uuid.UUID
    razorpay_order_id: str = Field(min_length=1, max_length=128)
    razorpay_payment_id: str = Field(min_length=1, max_length=128)
    razorpay_signature: str = Field(min_length=1, max_length=256)


class WebhookResponse(BaseModel):
    status: str
    deduplicated: bool = False


class TicketCheckInRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    qr_token: str = Field(min_length=10, max_length=256)


class TicketCheckInResponse(BaseModel):
    ticket_id: uuid.UUID
    event_id: uuid.UUID
    status: TicketStatus
    checked_in_at: datetime


class RefundRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    reason: str | None = Field(default=None, max_length=255)


class RefundResponse(BaseModel):
    refund_id: uuid.UUID
    booking_id: uuid.UUID
    amount_paise: int
    status: BookingStatus
