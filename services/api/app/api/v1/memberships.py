"""Phase 7 Membership Plans, Checkout, Invoices & Admin Controls API (/api/v1/*).

- Public/user routes: list plans, view own membership/invoices/badges, preview promo price,
  PREVIEW/Razorpay-ready checkout, cancel auto-renew.
- Admin routes (strictly AdminUserDep): create/edit plans & INR pricing, list subscribers + MRR,
  instant WebSocket live push (`membership.plans_updated`).
"""

import uuid
from datetime import timedelta
from typing import Any

from fastapi import APIRouter, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.dependencies import AdminUserDep, CurrentUserDep, DbSessionDep
from app.models.admin_ops import DiscountKind, OfferDiscount, OfferScope
from app.models.identity import User, utc_now
from app.models.membership import (
    BillingCycle,
    InvoiceStatus,
    MembershipPlan,
    SubscriptionInvoice,
    SubscriptionStatus,
    UserBadge,
    UserSubscription,
)
from app.services.live_hub import live_hub

router = APIRouter(tags=["memberships"])

GST_PERCENT = 18

DEFAULT_PLANS: list[dict[str, Any]] = [
    {
        "code": "free",
        "name": "Free",
        "tagline": "Start your SprintX founder journey",
        "price_monthly_inr": 0,
        "price_yearly_inr": 0,
        "features_json": [
            "Ecosystem feed & community discovery",
            "Create up to 2 Innovation Sprints",
            "Browse Verified Mentors & Events",
            "Standard support",
        ],
        "mentor_fee_discount_pct": 0,
        "badge_label": None,
        "is_active": True,
        "is_featured": False,
        "sort_order": 0,
    },
    {
        "code": "pro",
        "name": "Pro",
        "tagline": "Built for active founders & builders",
        "price_monthly_inr": 299,
        "price_yearly_inr": 2499,
        "features_json": [
            "Verified Pro badge on profile & feed",
            "10% off platform fee on mentor slots",
            "Unlimited Innovation Sprints & pitch sheets",
            "Priority event RSVPs & investor connects",
            "All 4I Gem covers & future Pro avatars",
        ],
        "mentor_fee_discount_pct": 10,
        "badge_label": "PRO",
        "is_active": True,
        "is_featured": True,
        "sort_order": 1,
    },
    {
        "code": "scale",
        "name": "Scale",
        "tagline": "For startups raising & mentoring at scale",
        "price_monthly_inr": 799,
        "price_yearly_inr": 6999,
        "features_json": [
            "Everything in SprintX Pro",
            "15% off platform fee on mentor slots",
            "Featured startup placement in Trending",
            "Dedicated investor intro requests",
            "Analytics exports & priority concierge",
        ],
        "mentor_fee_discount_pct": 15,
        "badge_label": "SCALE",
        "is_active": True,
        "is_featured": False,
        "sort_order": 2,
    },
]


def _serialize_plan(p: MembershipPlan) -> dict[str, Any]:
    return {
        "id": str(p.id),
        "code": p.code,
        "name": p.name,
        "tagline": p.tagline,
        "price_monthly_inr": p.price_monthly_inr,
        "price_yearly_inr": p.price_yearly_inr,
        "features": p.features_json,
        "mentor_fee_discount_pct": p.mentor_fee_discount_pct,
        "badge_label": p.badge_label,
        "is_active": p.is_active,
        "is_featured": p.is_featured,
        "sort_order": p.sort_order,
        "updated_at": p.updated_at.isoformat() if p.updated_at else None,
    }


async def _ensure_default_plans(session: AsyncSession) -> None:
    count = (await session.execute(select(func.count(MembershipPlan.id)))).scalar_one()
    if count == 0:
        for item in DEFAULT_PLANS:
            session.add(MembershipPlan(**item))
        await session.commit()


async def _calculate_price(
    session: AsyncSession,
    plan: MembershipPlan,
    billing_cycle: BillingCycle,
    promo_code: str | None,
) -> dict[str, Any]:
    base_inr = (
        plan.price_yearly_inr if billing_cycle == BillingCycle.YEARLY else plan.price_monthly_inr
    )
    discount_inr = 0
    applied_promo: str | None = None
    promo_note: str | None = None

    if promo_code and promo_code.strip() and base_inr > 0:
        code_norm = promo_code.strip().upper()
        offer = (
            await session.execute(
                select(OfferDiscount).where(
                    OfferDiscount.promo_code == code_norm,
                    OfferDiscount.scope == OfferScope.MEMBERSHIP,
                    OfferDiscount.is_active.is_(True),
                )
            )
        ).scalar_one_or_none()
        now = utc_now()
        if offer is None:
            promo_note = "Invalid or non-membership promo code"
        elif offer.valid_until is not None and offer.valid_until < now:
            promo_note = "Promo code expired"
        elif offer.max_uses is not None and offer.used_count >= offer.max_uses:
            promo_note = "Promo usage limit reached"
        else:
            if offer.discount_kind == DiscountKind.PERCENT:
                discount_inr = round(base_inr * offer.value / 100)
            else:
                # FLAT_PAISE stored in paise => convert cleanly to INR rupees
                discount_inr = offer.value // 100
            discount_inr = min(discount_inr, base_inr)
            applied_promo = offer.promo_code
            promo_note = f"{offer.title} applied"

    subtotal = max(0, base_inr - discount_inr)
    gst_inr = round(subtotal * GST_PERCENT / 100) if subtotal > 0 else 0
    total_inr = subtotal + gst_inr
    return {
        "plan_code": plan.code,
        "plan_name": plan.name,
        "billing_cycle": billing_cycle.value,
        "base_amount_inr": base_inr,
        "discount_inr": discount_inr,
        "subtotal_inr": subtotal,
        "gst_percent": GST_PERCENT if subtotal > 0 else 0,
        "gst_inr": gst_inr,
        "total_inr": total_inr,
        "promo_code_applied": applied_promo,
        "promo_note": promo_note,
    }


class PricePreviewRequest(BaseModel):
    plan_code: str = Field(min_length=2, max_length=32)
    billing_cycle: BillingCycle = BillingCycle.MONTHLY
    promo_code: str | None = Field(default=None, max_length=64)


class CheckoutRequest(BaseModel):
    plan_code: str = Field(min_length=2, max_length=32)
    billing_cycle: BillingCycle = BillingCycle.MONTHLY
    promo_code: str | None = Field(default=None, max_length=64)
    payment_method: str = Field(default="UPI", min_length=2, max_length=32)


class AdminPlanUpdateRequest(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=80)
    tagline: str | None = Field(default=None, max_length=220)
    price_monthly_inr: int | None = Field(default=None, ge=0)
    price_yearly_inr: int | None = Field(default=None, ge=0)
    features: list[str] | None = None
    mentor_fee_discount_pct: int | None = Field(default=None, ge=0, le=100)
    badge_label: str | None = Field(default=None, max_length=32)
    is_active: bool | None = None
    is_featured: bool | None = None


@router.get("/memberships/plans")
async def list_public_plans(session: DbSessionDep) -> list[dict[str, Any]]:
    await _ensure_default_plans(session)
    rows = list(
        (
            await session.execute(
                select(MembershipPlan)
                .where(MembershipPlan.is_active.is_(True))
                .order_by(MembershipPlan.sort_order.asc())
            )
        )
        .scalars()
        .all()
    )
    return [_serialize_plan(p) for p in rows]


@router.get("/me/membership")
async def get_my_membership(user: CurrentUserDep, session: DbSessionDep) -> dict[str, Any]:
    await _ensure_default_plans(session)
    sub = (
        await session.execute(
            select(UserSubscription)
            .where(
                UserSubscription.user_id == user.id,
                UserSubscription.status.in_(
                    [SubscriptionStatus.ACTIVE, SubscriptionStatus.TRIAL]
                ),
            )
            .order_by(UserSubscription.started_at.desc())
            .limit(1)
        )
    ).scalar_one_or_none()

    plan: MembershipPlan | None = None
    if sub is not None:
        plan = await session.get(MembershipPlan, sub.plan_id)
    if plan is None:
        plan = (
            await session.execute(select(MembershipPlan).where(MembershipPlan.code == "free"))
        ).scalar_one_or_none()

    invoices = list(
        (
            await session.execute(
                select(SubscriptionInvoice)
                .where(SubscriptionInvoice.user_id == user.id)
                .order_by(SubscriptionInvoice.created_at.desc())
                .limit(20)
            )
        )
        .scalars()
        .all()
    )
    badges = list(
        (
            await session.execute(
                select(UserBadge)
                .where(UserBadge.user_id == user.id)
                .order_by(UserBadge.awarded_at.desc())
            )
        )
        .scalars()
        .all()
    )

    return {
        "plan": _serialize_plan(plan) if plan else None,
        "subscription": (
            {
                "id": str(sub.id),
                "billing_cycle": sub.billing_cycle.value,
                "status": sub.status.value,
                "amount_paid_inr": sub.amount_paid_inr,
                "promo_code_applied": sub.promo_code_applied,
                "auto_renew": sub.auto_renew,
                "started_at": sub.started_at.isoformat(),
                "current_period_end": sub.current_period_end.isoformat(),
                "cancelled_at": sub.cancelled_at.isoformat() if sub.cancelled_at else None,
            }
            if sub
            else None
        ),
        "invoices": [
            {
                "id": str(inv.id),
                "invoice_number": inv.invoice_number,
                "base_amount_inr": inv.base_amount_inr,
                "discount_inr": inv.discount_inr,
                "gst_inr": inv.gst_inr,
                "total_inr": inv.total_inr,
                "payment_method": inv.payment_method,
                "payment_provider": inv.payment_provider,
                "status": inv.status.value,
                "created_at": inv.created_at.isoformat(),
            }
            for inv in invoices
        ],
        "badges": [
            {
                "badge_code": b.badge_code,
                "badge_label": b.badge_label,
                "awarded_at": b.awarded_at.isoformat(),
            }
            for b in badges
        ],
    }


@router.post("/me/membership/preview-price")
async def preview_membership_price(
    payload: PricePreviewRequest,
    _: CurrentUserDep,
    session: DbSessionDep,
) -> dict[str, Any]:
    await _ensure_default_plans(session)
    plan = (
        await session.execute(
            select(MembershipPlan).where(
                MembershipPlan.code == payload.plan_code.lower(),
                MembershipPlan.is_active.is_(True),
            )
        )
    ).scalar_one_or_none()
    if plan is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Plan not found")
    return await _calculate_price(session, plan, payload.billing_cycle, payload.promo_code)


@router.post("/me/membership/checkout", status_code=status.HTTP_201_CREATED)
async def checkout_membership(
    payload: CheckoutRequest,
    user: CurrentUserDep,
    session: DbSessionDep,
) -> dict[str, Any]:
    """PREVIEW sandbox checkout (swap payment_provider='RAZORPAY' when live keys arrive)."""
    await _ensure_default_plans(session)
    plan = (
        await session.execute(
            select(MembershipPlan).where(
                MembershipPlan.code == payload.plan_code.lower(),
                MembershipPlan.is_active.is_(True),
            )
        )
    ).scalar_one_or_none()
    if plan is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Plan not found")

    quote = await _calculate_price(session, plan, payload.billing_cycle, payload.promo_code)
    now = utc_now()

    # Cancel previous active subscriptions cleanly
    prev_rows = list(
        (
            await session.execute(
                select(UserSubscription).where(
                    UserSubscription.user_id == user.id,
                    UserSubscription.status == SubscriptionStatus.ACTIVE,
                )
            )
        )
        .scalars()
        .all()
    )
    for prev in prev_rows:
        prev.status = SubscriptionStatus.CANCELLED
        prev.auto_renew = False
        prev.cancelled_at = now

    period_days = 365 if payload.billing_cycle == BillingCycle.YEARLY else 30
    sub = UserSubscription(
        user_id=user.id,
        plan_id=plan.id,
        billing_cycle=payload.billing_cycle,
        status=SubscriptionStatus.ACTIVE,
        promo_code_applied=quote["promo_code_applied"],
        amount_paid_inr=quote["total_inr"],
        auto_renew=plan.price_monthly_inr > 0 or plan.price_yearly_inr > 0,
        started_at=now,
        current_period_end=now + timedelta(days=period_days),
    )
    session.add(sub)
    await session.flush()

    inv_number = f"SX-{now.year}-{str(uuid.uuid4().hex[:6]).upper()}"
    invoice = SubscriptionInvoice(
        subscription_id=sub.id,
        user_id=user.id,
        invoice_number=inv_number,
        base_amount_inr=quote["base_amount_inr"],
        discount_inr=quote["discount_inr"],
        gst_inr=quote["gst_inr"],
        total_inr=quote["total_inr"],
        payment_method=payload.payment_method.upper(),
        payment_provider="PREVIEW",
        provider_ref=f"preview_{uuid.uuid4().hex[:10]}",
        status=InvoiceStatus.PAID,
    )
    session.add(invoice)

    # Increment promo usage safely
    if quote["promo_code_applied"]:
        offer = (
            await session.execute(
                select(OfferDiscount).where(
                    OfferDiscount.promo_code == quote["promo_code_applied"]
                )
            )
        ).scalar_one_or_none()
        if offer is not None:
            offer.used_count += 1

    # Award plan badge automatically if missing
    if plan.badge_label:
        badge_code = f"plan_{plan.code}"
        existing_badge = (
            await session.execute(
                select(UserBadge).where(
                    UserBadge.user_id == user.id,
                    UserBadge.badge_code == badge_code,
                )
            )
        ).scalar_one_or_none()
        if existing_badge is None:
            session.add(
                UserBadge(
                    user_id=user.id,
                    badge_code=badge_code,
                    badge_label=f"SprintX {plan.name}",
                )
            )

    await session.commit()
    return {
        "status": "activated",
        "mode": "PREVIEW",
        "plan": _serialize_plan(plan),
        "subscription_id": str(sub.id),
        "current_period_end": sub.current_period_end.isoformat(),
        "invoice": {
            "invoice_number": inv_number,
            **quote,
            "payment_method": invoice.payment_method,
            "payment_provider": invoice.payment_provider,
            "created_at": invoice.created_at.isoformat(),
        },
    }


@router.post("/me/membership/cancel")
async def cancel_my_membership(user: CurrentUserDep, session: DbSessionDep) -> dict[str, Any]:
    sub = (
        await session.execute(
            select(UserSubscription)
            .where(
                UserSubscription.user_id == user.id,
                UserSubscription.status == SubscriptionStatus.ACTIVE,
            )
            .order_by(UserSubscription.started_at.desc())
            .limit(1)
        )
    ).scalar_one_or_none()
    if sub is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="No active subscription found"
        )
    sub.auto_renew = False
    sub.cancelled_at = utc_now()
    await session.commit()
    return {
        "status": "auto_renew_disabled",
        "current_period_end": sub.current_period_end.isoformat(),
    }


# ---------- Admin-only Membership Endpoints (AdminUserDep strictly required) ----------


@router.get("/admin/memberships/plans")
async def admin_list_plans(_: AdminUserDep, session: DbSessionDep) -> list[dict[str, Any]]:
    await _ensure_default_plans(session)
    rows = list(
        (await session.execute(select(MembershipPlan).order_by(MembershipPlan.sort_order.asc())))
        .scalars()
        .all()
    )
    return [_serialize_plan(p) for p in rows]


@router.patch("/admin/memberships/plans/{plan_id}")
async def admin_update_plan(
    plan_id: uuid.UUID,
    payload: AdminPlanUpdateRequest,
    _: AdminUserDep,
    session: DbSessionDep,
) -> dict[str, Any]:
    plan = await session.get(MembershipPlan, plan_id)
    if plan is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Plan not found")
    if payload.name is not None:
        plan.name = payload.name.strip()
    if payload.tagline is not None:
        plan.tagline = payload.tagline.strip()
    if payload.price_monthly_inr is not None:
        plan.price_monthly_inr = payload.price_monthly_inr
    if payload.price_yearly_inr is not None:
        plan.price_yearly_inr = payload.price_yearly_inr
    if payload.features is not None:
        plan.features_json = payload.features
    if payload.mentor_fee_discount_pct is not None:
        plan.mentor_fee_discount_pct = payload.mentor_fee_discount_pct
    if payload.badge_label is not None:
        plan.badge_label = payload.badge_label.strip() or None
    if payload.is_active is not None:
        plan.is_active = payload.is_active
    if payload.is_featured is not None:
        plan.is_featured = payload.is_featured
    await session.commit()
    await session.refresh(plan)

    data = _serialize_plan(plan)
    notified = await live_hub.broadcast("membership.plans_updated", data)
    return {"plan": data, "notified_clients": notified}


@router.get("/admin/memberships/subscribers")
async def admin_list_subscribers(_: AdminUserDep, session: DbSessionDep) -> dict[str, Any]:
    await _ensure_default_plans(session)
    rows = (
        await session.execute(
            select(UserSubscription, MembershipPlan, User)
            .join(MembershipPlan, UserSubscription.plan_id == MembershipPlan.id)
            .join(User, UserSubscription.user_id == User.id)
            .where(UserSubscription.status == SubscriptionStatus.ACTIVE)
            .order_by(UserSubscription.started_at.desc())
            .limit(100)
        )
    ).all()

    mrr_inr = 0
    items: list[dict[str, Any]] = []
    for sub, plan, usr in rows:
        monthly_eq = (
            plan.price_yearly_inr // 12
            if sub.billing_cycle == BillingCycle.YEARLY
            else plan.price_monthly_inr
        )
        mrr_inr += monthly_eq
        items.append(
            {
                "subscription_id": str(sub.id),
                "user_id": str(usr.id),
                "plan_code": plan.code,
                "plan_name": plan.name,
                "billing_cycle": sub.billing_cycle.value,
                "amount_paid_inr": sub.amount_paid_inr,
                "promo_code_applied": sub.promo_code_applied,
                "auto_renew": sub.auto_renew,
                "current_period_end": sub.current_period_end.isoformat(),
            }
        )
    return {
        "active_subscribers": len(items),
        "mrr_inr": mrr_inr,
        "subscribers": items,
    }
