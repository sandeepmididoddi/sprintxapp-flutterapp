"""Phase 6C Admin Operations API routes (strictly AdminUserDep protected).

Covers:
- Discounts & Offers (`MEMBERSHIP` vs `MENTORS_EVENTS_OTHER`)
- Editable Policy Documents (Privacy, Terms, Safety & Abuse)
- User Moderation (Suspend / Force Remove / Delete) with hidden 90-day snapshot retention
"""

import uuid
from datetime import datetime, timedelta
from typing import Any

from fastapi import APIRouter, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import select

from app.auth.dependencies import AdminUserDep, DbSessionDep
from app.models.admin_ops import (
    ArchivedUserSnapshot,
    DiscountKind,
    ModerationAction,
    OfferDiscount,
    OfferScope,
    PolicyDocument,
    UserModerationAudit,
)
from app.models.identity import User, UserStatus, utc_now
from app.services.live_hub import live_hub

router = APIRouter(prefix="/admin/ops", tags=["admin-ops"])

SNAPSHOT_RETENTION_DAYS = 90


class OfferCreateRequest(BaseModel):
    title: str = Field(min_length=2, max_length=160)
    promo_code: str = Field(min_length=3, max_length=64)
    scope: OfferScope
    discount_kind: DiscountKind = DiscountKind.PERCENT
    value: int = Field(ge=0)
    max_uses: int | None = Field(default=None, ge=1)
    is_active: bool = True
    valid_until: datetime | None = None


class OfferToggleRequest(BaseModel):
    is_active: bool


class PolicyUpdateRequest(BaseModel):
    title: str = Field(min_length=2, max_length=160)
    content: str = Field(min_length=10)
    version: str = Field(default="1.1", max_length=32)


class ModerationExecuteRequest(BaseModel):
    target_user_id: uuid.UUID
    action: ModerationAction
    reason: str = Field(min_length=4, max_length=1000)
    report_ref: str | None = Field(default=None, max_length=128)
    suspend_days: int | None = Field(default=None, ge=1, le=365)


@router.get("/offers")
async def list_offers(_: AdminUserDep, session: DbSessionDep) -> list[dict[str, Any]]:
    rows = list(
        (await session.execute(select(OfferDiscount).order_by(OfferDiscount.created_at.desc())))
        .scalars()
        .all()
    )
    return [
        {
            "id": str(o.id),
            "title": o.title,
            "promo_code": o.promo_code,
            "scope": o.scope.value,
            "discount_kind": o.discount_kind.value,
            "value": o.value,
            "max_uses": o.max_uses,
            "used_count": o.used_count,
            "is_active": o.is_active,
            "valid_until": o.valid_until.isoformat() if o.valid_until else None,
        }
        for o in rows
    ]


@router.post("/offers", status_code=status.HTTP_201_CREATED)
async def create_offer(
    payload: OfferCreateRequest, _: AdminUserDep, session: DbSessionDep
) -> dict[str, Any]:
    if payload.discount_kind == DiscountKind.PERCENT and payload.value > 100:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Percentage discount cannot exceed 100%",
        )
    offer = OfferDiscount(
        title=payload.title.strip(),
        promo_code=payload.promo_code.strip().upper(),
        scope=payload.scope,
        discount_kind=payload.discount_kind,
        value=payload.value,
        max_uses=payload.max_uses,
        is_active=payload.is_active,
        valid_until=payload.valid_until,
    )
    session.add(offer)
    await session.commit()
    await session.refresh(offer)
    data = {
        "id": str(offer.id),
        "title": offer.title,
        "promo_code": offer.promo_code,
        "scope": offer.scope.value,
        "discount_kind": offer.discount_kind.value,
        "value": offer.value,
        "is_active": offer.is_active,
    }
    await live_hub.broadcast("offer.updated", data)
    return data


@router.patch("/offers/{offer_id}")
async def toggle_offer(
    offer_id: uuid.UUID,
    payload: OfferToggleRequest,
    _: AdminUserDep,
    session: DbSessionDep,
) -> dict[str, Any]:
    offer = await session.get(OfferDiscount, offer_id)
    if offer is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Offer not found")
    offer.is_active = payload.is_active
    await session.commit()
    data = {"id": str(offer.id), "promo_code": offer.promo_code, "is_active": offer.is_active}
    await live_hub.broadcast("offer.updated", data)
    return data


@router.get("/policies/{policy_key}")
async def get_policy(
    policy_key: str, _: AdminUserDep, session: DbSessionDep
) -> dict[str, Any]:
    doc = await session.get(PolicyDocument, policy_key)
    if doc is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Policy not found")
    return {
        "key": doc.key,
        "title": doc.title,
        "content": doc.content,
        "version": doc.version,
        "updated_at": doc.updated_at.isoformat(),
    }


@router.put("/policies/{policy_key}")
async def upsert_policy(
    policy_key: str,
    payload: PolicyUpdateRequest,
    _: AdminUserDep,
    session: DbSessionDep,
) -> dict[str, Any]:
    doc = await session.get(PolicyDocument, policy_key)
    if doc is None:
        doc = PolicyDocument(
            key=policy_key,
            title=payload.title,
            content=payload.content,
            version=payload.version,
        )
        session.add(doc)
    else:
        doc.title = payload.title
        doc.content = payload.content
        doc.version = payload.version
    await session.commit()
    await session.refresh(doc)
    data = {
        "key": doc.key,
        "title": doc.title,
        "content": doc.content,
        "version": doc.version,
        "updated_at": doc.updated_at.isoformat(),
    }
    await live_hub.broadcast("policy.updated", data)
    return data


@router.post("/moderation")
async def moderate_user(
    payload: ModerationExecuteRequest,
    admin: AdminUserDep,
    session: DbSessionDep,
) -> dict[str, Any]:
    """Enforce WARN/SUSPEND/FORCE_REMOVE/DELETE with hidden 90-day immutable snapshot."""
    target = await session.get(User, payload.target_user_id)
    if target is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")

    now = utc_now()
    status_before = (
        target.status.value if hasattr(target.status, "value") else str(target.status)
    )
    last_state = {
        "user_id": str(target.id),
        "status_before": status_before,
        "onboarding_completed": target.onboarding_completed,
        "captured_at": now.isoformat(),
        "report_ref": payload.report_ref,
    }

    # Always write hidden immutable snapshot retained for 90 days
    snapshot = ArchivedUserSnapshot(
        user_id=target.id,
        action=payload.action,
        reason=payload.reason,
        last_state_json=last_state,
        retention_until=now + timedelta(days=SNAPSHOT_RETENTION_DAYS),
    )
    audit = UserModerationAudit(
        target_user_id=target.id,
        actor_admin_id=admin.id,
        action=payload.action,
        reason=payload.reason,
        report_ref=payload.report_ref,
        suspend_days=payload.suspend_days,
    )
    session.add(snapshot)
    session.add(audit)

    # Apply enforcement status change
    if payload.action in (
        ModerationAction.SUSPEND,
        ModerationAction.FORCE_REMOVE,
        ModerationAction.DELETE_ACCOUNT,
    ):
        target.status = UserStatus.SUSPENDED
    elif payload.action == ModerationAction.RESTORE:
        target.status = UserStatus.ACTIVE

    await session.commit()

    event_payload = {
        "user_id": str(target.id),
        "action": payload.action.value,
        "retention_days": SNAPSHOT_RETENTION_DAYS,
        "retention_until": snapshot.retention_until.isoformat(),
    }
    await live_hub.broadcast("user.moderated", event_payload)
    return {
        "status": "applied",
        "audit_id": str(audit.id),
        "snapshot_id": str(snapshot.id),
        **event_payload,
    }


@router.get("/moderation/snapshots")
async def list_hidden_snapshots(
    _: AdminUserDep, session: DbSessionDep
) -> list[dict[str, Any]]:
    rows = list(
        (
            await session.execute(
                select(ArchivedUserSnapshot)
                .order_by(ArchivedUserSnapshot.created_at.desc())
                .limit(50)
            )
        )
        .scalars()
        .all()
    )
    return [
        {
            "id": str(s.id),
            "user_id": str(s.user_id),
            "action": s.action.value,
            "reason": s.reason,
            "retention_until": s.retention_until.isoformat(),
            "created_at": s.created_at.isoformat(),
        }
        for s in rows
    ]
