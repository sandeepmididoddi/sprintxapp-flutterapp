"""Pydantic schemas for Phase 6B Mentors Marketplace, Booking & Integrations."""

import uuid
from datetime import date, datetime

from pydantic import BaseModel, ConfigDict, Field

from app.models.mentors import (
    IntegrationProvider,
    IntegrationStatus,
    MentorBookingStatus,
    SlotStatus,
    SlotType,
    SyncJobStatus,
)


class MentorApplyRequest(BaseModel):
    display_name: str = Field(min_length=2, max_length=160)
    tagline: str = Field(min_length=4, max_length=180)
    bio: str | None = Field(default=None, max_length=2000)
    company_role: str = Field(min_length=2, max_length=120)
    availability_label: str = Field(default="Open for mentorship", max_length=120)
    specialties: list[str] = Field(default_factory=list)
    tools_badges: list[str] = Field(default_factory=lambda: ["google_meet", "google_calendar"])
    cover_image_url: str | None = Field(default=None, max_length=500)
    avatar_url: str | None = Field(default=None, max_length=500)
    hourly_rate_paise: int | None = Field(default=100000, ge=0)
    daily_rate_paise: int | None = Field(default=300000, ge=0)
    default_duration_label: str = Field(default="60 min", max_length=32)
    city: str = Field(default="Hyderabad", max_length=120)
    latitude: float | None = None
    longitude: float | None = None


class MentorPricingUpdateRequest(BaseModel):
    hourly_rate_paise: int | None = Field(default=None, ge=0)
    daily_rate_paise: int | None = Field(default=None, ge=0)
    default_duration_label: str | None = Field(default=None, max_length=32)
    availability_label: str | None = Field(default=None, max_length=120)


class MentorVerifyRequest(BaseModel):
    is_verified: bool = True
    is_featured_famous: bool | None = None


class MentorProfileResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    user_id: uuid.UUID
    display_name: str
    tagline: str
    bio: str | None
    company_role: str
    availability_label: str
    specialties: list[str]
    tools_badges: list[str]
    cover_image_url: str | None
    avatar_url: str | None
    is_verified: bool
    verified_at: datetime | None
    hourly_rate_paise: int | None
    daily_rate_paise: int | None
    default_duration_label: str
    rating_avg: float
    reviews_count: int
    sessions_count: int
    is_featured_famous: bool
    is_known: bool
    city: str
    latitude: float | None
    longitude: float | None
    commission_percent: int
    distance_km: float | None = None


class MentorSlotCreateItem(BaseModel):
    slot_date: date
    start_time: str = Field(min_length=4, max_length=16)
    end_time: str = Field(min_length=4, max_length=16)
    slot_type: SlotType = SlotType.HOURLY


class MentorSlotsBulkCreateRequest(BaseModel):
    slots: list[MentorSlotCreateItem] = Field(min_length=1, max_length=60)


class MentorSlotResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    mentor_profile_id: uuid.UUID
    slot_date: date
    start_time: str
    end_time: str
    slot_type: SlotType
    status: SlotStatus


class MentorBookingCreateRequest(BaseModel):
    mentor_profile_id: uuid.UUID
    slot_id: uuid.UUID
    booking_type: SlotType = SlotType.HOURLY
    topic: str = Field(min_length=2, max_length=160)
    notes: str | None = Field(default=None, max_length=1000)
    remind_one_hour_before: bool = True


class MentorBookingVerifyRequest(BaseModel):
    razorpay_order_id: str | None = None
    razorpay_payment_id: str | None = None
    razorpay_signature: str | None = None


class MentorBookingResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    mentor_profile_id: uuid.UUID
    mentor_display_name: str
    mentor_role: str
    mentee_user_id: uuid.UUID
    slot_id: uuid.UUID
    slot_date: date
    start_time: str
    end_time: str
    booking_type: SlotType
    topic: str
    notes: str | None
    amount_paise: int
    platform_fee_percent: int
    platform_fee_paise: int
    mentor_payout_paise: int
    currency: str
    razorpay_order_id: str | None
    razorpay_payment_id: str | None
    status: MentorBookingStatus
    remind_one_hour_before: bool
    calendar_status: SyncJobStatus
    meet_status: SyncJobStatus
    notion_status: SyncJobStatus
    google_event_id: str | None
    meet_link: str | None
    notion_page_id: str | None
    notion_page_url: str | None
    is_preview_links: bool
    refund_status: str | None
    refund_amount_paise: int | None
    created_at: datetime


class AppIntegrationResponse(BaseModel):
    provider: IntegrationProvider
    status: IntegrationStatus
    account_label: str | None
    is_preview_mode: bool
    last_synced_at: datetime | None


class AppIntegrationConnectRequest(BaseModel):
    account_label: str | None = Field(default=None, max_length=200)
