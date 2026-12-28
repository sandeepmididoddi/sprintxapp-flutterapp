"""Dedicated Admin Portal API & WebSocket Live Push routes (/api/v1/admin/*)."""

import uuid
from typing import Any

from fastapi import APIRouter, HTTPException, WebSocket, WebSocketDisconnect, status
from pydantic import BaseModel, Field
from sqlalchemy import func, select

from app.auth.dependencies import AdminUserDep, DbSessionDep
from app.core.config import get_settings
from app.models.ecosystem import Hub
from app.models.events import Event
from app.models.identity import User, utc_now
from app.models.mentors import MentorBooking, MentorBookingStatus, MentorProfile
from app.services.live_hub import live_hub

router = APIRouter(prefix="/admin", tags=["admin"])


class AdminBroadcastRequest(BaseModel):
    event_type: str = Field(default="announcement", min_length=2, max_length=64)
    payload: dict[str, Any] = Field(default_factory=dict)


class AdminMentorUpdateRequest(BaseModel):
    is_verified: bool | None = None
    is_featured_famous: bool | None = None
    hourly_rate_paise: int | None = Field(default=None, ge=0)
    daily_rate_paise: int | None = Field(default=None, ge=0)
    availability_label: str | None = Field(default=None, max_length=120)


class AdminSettingsPayload(BaseModel):
    pilot_max_bookings_per_user_day: int = Field(default=3, ge=1, le=50)
    mentor_commission_top_percent: int = Field(default=15, ge=0, le=50)
    mentor_commission_standard_percent: int = Field(default=10, ge=0, le=50)
    mentor_cancel_refund_hours: int = Field(default=24, ge=0, le=168)


# In-memory runtime override for pilot controls (backed by .env defaults)
_runtime_settings: dict[str, int] = {}


def _effective_settings() -> dict[str, int]:
    s = get_settings()
    return {
        "pilot_max_bookings_per_user_day": _runtime_settings.get(
            "pilot_max_bookings_per_user_day", s.pilot_max_bookings_per_user_day
        ),
        "mentor_commission_top_percent": _runtime_settings.get(
            "mentor_commission_top_percent", s.mentor_commission_top_percent
        ),
        "mentor_commission_standard_percent": _runtime_settings.get(
            "mentor_commission_standard_percent", s.mentor_commission_standard_percent
        ),
        "mentor_cancel_refund_hours": _runtime_settings.get(
            "mentor_cancel_refund_hours", s.mentor_cancel_refund_hours
        ),
    }


@router.get("/overview")
async def get_admin_overview(
    _: AdminUserDep, session: DbSessionDep
) -> dict[str, Any]:
    users_count = (await session.execute(select(func.count(User.id)))).scalar_one()
    mentors_count = (await session.execute(select(func.count(MentorProfile.id)))).scalar_one()
    verified_mentors = (
        await session.execute(
            select(func.count(MentorProfile.id)).where(MentorProfile.is_verified.is_(True))
        )
    ).scalar_one()
    bookings_count = (await session.execute(select(func.count(MentorBooking.id)))).scalar_one()
    revenue_paise = (
        await session.execute(
            select(func.coalesce(func.sum(MentorBooking.amount_paise), 0)).where(
                MentorBooking.status == MentorBookingStatus.CONFIRMED
            )
        )
    ).scalar_one()
    hubs_count = (await session.execute(select(func.count(Hub.id)))).scalar_one()
    events_count = (await session.execute(select(func.count(Event.id)))).scalar_one()
    return {
        "users_count": users_count,
        "mentors_count": mentors_count,
        "verified_mentors_count": verified_mentors,
        "bookings_count": bookings_count,
        "confirmed_revenue_paise": int(revenue_paise or 0),
        "confirmed_revenue_inr": int(revenue_paise or 0) // 100,
        "hubs_count": hubs_count,
        "events_count": events_count,
        "live_ws_clients": live_hub.client_count,
        "settings": _effective_settings(),
    }


@router.get("/settings")
async def get_admin_settings(_: AdminUserDep) -> dict[str, int]:
    return _effective_settings()


@router.patch("/settings")
async def update_admin_settings(
    payload: AdminSettingsPayload, _: AdminUserDep
) -> dict[str, Any]:
    _runtime_settings["pilot_max_bookings_per_user_day"] = payload.pilot_max_bookings_per_user_day
    _runtime_settings["mentor_commission_top_percent"] = payload.mentor_commission_top_percent
    _runtime_settings["mentor_commission_standard_percent"] = (
        payload.mentor_commission_standard_percent
    )
    _runtime_settings["mentor_cancel_refund_hours"] = payload.mentor_cancel_refund_hours
    effective = _effective_settings()
    notified = await live_hub.broadcast("settings.updated", effective)
    return {"settings": effective, "notified_clients": notified}


@router.patch("/mentors/{mentor_id}/manage")
async def manage_mentor(
    mentor_id: uuid.UUID,
    payload: AdminMentorUpdateRequest,
    _: AdminUserDep,
    session: DbSessionDep,
) -> dict[str, Any]:
    mentor = await session.get(MentorProfile, mentor_id)
    if mentor is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Mentor not found")
    if payload.is_verified is not None:
        mentor.is_verified = payload.is_verified
        mentor.verified_at = utc_now() if payload.is_verified else None
    if payload.is_featured_famous is not None:
        mentor.is_featured_famous = payload.is_featured_famous
    if payload.hourly_rate_paise is not None:
        mentor.hourly_rate_paise = payload.hourly_rate_paise
    if payload.daily_rate_paise is not None:
        mentor.daily_rate_paise = payload.daily_rate_paise
    if payload.availability_label is not None:
        mentor.availability_label = payload.availability_label
    await session.commit()
    await session.refresh(mentor)

    event_payload = {
        "mentor_id": str(mentor.id),
        "is_verified": mentor.is_verified,
        "is_featured_famous": mentor.is_featured_famous,
        "hourly_rate_paise": mentor.hourly_rate_paise,
        "daily_rate_paise": mentor.daily_rate_paise,
        "availability_label": mentor.availability_label,
    }
    notified = await live_hub.broadcast("mentor.updated", event_payload)
    return {"mentor": event_payload, "notified_clients": notified}


@router.post("/broadcast")
async def broadcast_live_event(
    body: AdminBroadcastRequest, _: AdminUserDep
) -> dict[str, Any]:
    sent = await live_hub.broadcast(body.event_type, body.payload)
    return {"status": "broadcasted", "notified_clients": sent}


@router.post("/local-sync")
async def local_dev_broadcast(body: AdminBroadcastRequest) -> dict[str, Any]:
    """Local-only dev relay so apps/admin (:8081) pushes live WS updates to :8080."""
    if get_settings().environment != "local":
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Not found")
    if body.event_type == "settings.updated" and isinstance(body.payload, dict):
        for key in (
            "pilot_max_bookings_per_user_day",
            "mentor_commission_top_percent",
            "mentor_commission_standard_percent",
            "mentor_cancel_refund_hours",
        ):
            if key in body.payload and isinstance(body.payload[key], int):
                _runtime_settings[key] = body.payload[key]
    elif body.event_type == "mentor.application.submitted" and isinstance(body.payload, dict):
        live_hub.add_local_approval(dict(body.payload))
    elif body.event_type == "approval.updated" and isinstance(body.payload, dict):
        item_id = body.payload.get("id")
        new_status = body.payload.get("status")
        if isinstance(item_id, str) and isinstance(new_status, str):
            live_hub.update_local_approval(item_id, new_status)
    sent = await live_hub.broadcast(body.event_type, body.payload)
    return {
        "status": "broadcasted",
        "event_type": body.event_type,
        "notified_clients": sent,
        "live_ws_clients": live_hub.client_count,
    }


@router.websocket("/ws/live")
async def admin_live_websocket(ws: WebSocket) -> None:
    """Shared live-push WebSocket channel for Admin Portal & Android/iOS/Web apps."""
    await live_hub.connect(ws)
    try:
        await ws.send_json(
            {
                "type": "connected",
                "payload": {
                    "live_ws_clients": live_hub.client_count,
                    "settings": _effective_settings(),
                    "approvals": live_hub.list_local_approvals(),
                },
            }
        )
        while True:
            text = await ws.receive_text()
            if text.strip().lower() == "ping":
                await ws.send_json(
                    {
                        "type": "pong",
                        "payload": {"live_ws_clients": live_hub.client_count},
                    }
                )
    except WebSocketDisconnect:
        await live_hub.disconnect(ws)
    except Exception:
        await live_hub.disconnect(ws)
