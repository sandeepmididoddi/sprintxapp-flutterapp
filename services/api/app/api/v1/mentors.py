"""Phase 6B REST API routes for Mentors Marketplace & Appointment Booking."""

import uuid
from datetime import date
from typing import Annotated

from fastapi import APIRouter, Header, HTTPException, Query, status
from pydantic import BaseModel, Field

from app.auth.dependencies import AdminUserDep, CurrentUserDep, DbSessionDep
from app.core.config import get_settings
from app.models.mentors import SlotType
from app.services.live_hub import live_hub
from app.schemas.mentors import (
    MentorApplyRequest,
    MentorBookingCreateRequest,
    MentorBookingResponse,
    MentorBookingVerifyRequest,
    MentorPricingUpdateRequest,
    MentorProfileResponse,
    MentorSlotResponse,
    MentorSlotsBulkCreateRequest,
    MentorVerifyRequest,
)
from app.services.mentors import MentorsService

router = APIRouter(tags=["mentors"])


@router.get("/mentors", response_model=list[MentorProfileResponse])
async def list_mentors(
    _: CurrentUserDep,
    session: DbSessionDep,
    filter: str = Query(default="all", alias="filter"),
    topic: str | None = Query(default=None),
    q: str | None = Query(default=None),
    lat: float | None = Query(default=None),
    lng: float | None = Query(default=None),
    radius_km: float = Query(default=50.0, gt=0, le=500),
    verified_only: bool = Query(default=False),
    limit: int = Query(default=30, ge=1, le=50),
) -> list[MentorProfileResponse]:
    return await MentorsService(session).list_mentors(
        filter_mode=filter,
        topic=topic,
        q=q,
        lat=lat,
        lng=lng,
        radius_km=radius_km,
        verified_only=verified_only,
        limit=limit,
    )


@router.get("/mentors/{mentor_id}", response_model=MentorProfileResponse)
async def get_mentor(
    mentor_id: uuid.UUID, _: CurrentUserDep, session: DbSessionDep
) -> MentorProfileResponse:
    return await MentorsService(session).get_mentor(mentor_id)


@router.post(
    "/mentors/apply",
    response_model=MentorProfileResponse,
    status_code=status.HTTP_201_CREATED,
)
async def apply_as_mentor(
    payload: MentorApplyRequest, user: CurrentUserDep, session: DbSessionDep
) -> MentorProfileResponse:
    created = await MentorsService(session).apply_as_mentor(user, payload)
    hourly_inr = (
        round(created.hourly_rate_paise / 100)
        if created.hourly_rate_paise is not None
        else 1000
    )
    approval_item = {
        "id": str(created.id),
        "name": created.display_name,
        "role": f"Mentor Applicant · ₹{hourly_inr}/hr",
        "company": created.company_role,
        "hourly_inr": hourly_inr,
        "city": created.city,
        "status": "APPROVED" if created.is_verified else "PENDING",
    }
    live_hub.add_local_approval(approval_item)
    await live_hub.broadcast("mentor.application.submitted", approval_item)
    return created


class LocalMentorApplicationRequest(BaseModel):
    display_name: str = Field(min_length=2, max_length=160)
    company_role: str = Field(min_length=2, max_length=120)
    hourly_rate_inr: int = Field(default=1000, ge=0, le=100000)
    city: str = Field(default="Hyderabad", min_length=2, max_length=120)


@router.post("/mentors/apply/local", status_code=status.HTTP_201_CREATED)
async def apply_as_mentor_local(payload: LocalMentorApplicationRequest) -> dict[str, object]:
    """Local-only dev relay so preview users submit mentor requests to Admin Approvals."""
    if get_settings().environment != "local":
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Not found")
    approval_item = {
        "id": f"ma-{uuid.uuid4().hex[:8]}",
        "name": payload.display_name.strip(),
        "role": f"Mentor Applicant · ₹{payload.hourly_rate_inr}/hr",
        "company": payload.company_role.strip(),
        "hourly_inr": payload.hourly_rate_inr,
        "city": payload.city.strip(),
        "status": "PENDING",
    }
    live_hub.add_local_approval(approval_item)
    notified = await live_hub.broadcast("mentor.application.submitted", approval_item)
    return {"status": "submitted", "application": approval_item, "notified_clients": notified}


@router.patch("/mentors/{mentor_id}/pricing", response_model=MentorProfileResponse)
async def update_mentor_pricing(
    mentor_id: uuid.UUID,
    payload: MentorPricingUpdateRequest,
    actor: CurrentUserDep,
    session: DbSessionDep,
) -> MentorProfileResponse:
    return await MentorsService(session).update_pricing(mentor_id, actor, payload)


@router.patch("/admin/mentors/{mentor_id}/verify", response_model=MentorProfileResponse)
async def verify_mentor(
    mentor_id: uuid.UUID,
    payload: MentorVerifyRequest,
    _: AdminUserDep,
    session: DbSessionDep,
) -> MentorProfileResponse:
    return await MentorsService(session).verify_mentor(mentor_id, payload)


@router.post(
    "/mentors/slots",
    response_model=list[MentorSlotResponse],
    status_code=status.HTTP_201_CREATED,
)
async def create_mentor_slots(
    payload: MentorSlotsBulkCreateRequest, actor: CurrentUserDep, session: DbSessionDep
) -> list[MentorSlotResponse]:
    return await MentorsService(session).create_slots(actor, payload.slots)


@router.get("/mentors/{mentor_id}/slots", response_model=list[MentorSlotResponse])
async def list_mentor_slots(
    mentor_id: uuid.UUID,
    _: CurrentUserDep,
    session: DbSessionDep,
    slot_date: Annotated[date, Query(alias="date")],
    slot_type: Annotated[SlotType, Query(alias="type")] = SlotType.HOURLY,
) -> list[MentorSlotResponse]:
    return await MentorsService(session).list_slots(mentor_id, slot_date, slot_type)


@router.post(
    "/mentors/bookings",
    response_model=MentorBookingResponse,
    status_code=status.HTTP_201_CREATED,
)
async def create_mentor_booking(
    payload: MentorBookingCreateRequest,
    mentee: CurrentUserDep,
    session: DbSessionDep,
    idempotency_key: str = Header(alias="Idempotency-Key", min_length=6, max_length=128),
) -> MentorBookingResponse:
    return await MentorsService(session).create_booking(mentee, payload, idempotency_key)


@router.post(
    "/mentors/bookings/{booking_id}/verify",
    response_model=MentorBookingResponse,
)
async def verify_mentor_booking(
    booking_id: uuid.UUID,
    payload: MentorBookingVerifyRequest,
    actor: CurrentUserDep,
    session: DbSessionDep,
) -> MentorBookingResponse:
    return await MentorsService(session).verify_booking_payment(booking_id, actor, payload)


@router.get("/mentors/bookings/me", response_model=list[MentorBookingResponse])
async def list_my_mentor_bookings(
    user: CurrentUserDep, session: DbSessionDep
) -> list[MentorBookingResponse]:
    return await MentorsService(session).list_my_bookings(user)


@router.post(
    "/mentors/bookings/{booking_id}/cancel",
    response_model=MentorBookingResponse,
)
async def cancel_mentor_booking(
    booking_id: uuid.UUID, actor: CurrentUserDep, session: DbSessionDep
) -> MentorBookingResponse:
    return await MentorsService(session).cancel_booking(booking_id, actor)
