"""Phase 10 API: RBI-Compliant Tokenized Payment Methods, Billing Country/Currency & Audit Logs.

Hard Security Rules:
1. Any request containing raw `card_number`, `pan`, `cvv`, or `cvc` is IMMEDIATELY rejected (400).
2. Saving a card token requires explicit `rbi_consent: true` (`RBI-CoFT-v1`).
3. Deleting a payment method revokes the token immediately and appends an audit record.
"""

import secrets
import uuid
from typing import Any

from fastapi import APIRouter, HTTPException, Request, status
from pydantic import BaseModel, Field
from sqlalchemy import desc, select

from app.auth.dependencies import DbSessionDep
from app.core.config import get_settings
from app.models.identity import utc_now
from app.models.payment_methods import (
    PaymentMethodAuditLog,
    SavedPaymentMethod,
    UserBillingProfile,
)
from app.services.live_hub import live_hub

router = APIRouter(tags=["payment-methods-rbi"])

_FORBIDDEN_RAW_CARD_KEYS = {"card_number", "pan", "full_card_number", "cvv", "cvc", "security_code"}
_DEFAULT_OWNER_KEY = "local-pilot-user"


def _require_local_mode() -> None:
    if get_settings().environment != "local":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Authentication required in non-local environments.",
        )


def _owner_key(request: Request) -> str:
    return (request.headers.get("X-SprintX-Owner") or _DEFAULT_OWNER_KEY).strip() or _DEFAULT_OWNER_KEY


async def _reject_raw_card_fields(request: Request) -> dict[str, Any]:
    body = await request.json()
    if not isinstance(body, dict):
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid JSON object.")
    bad = _FORBIDDEN_RAW_CARD_KEYS.intersection({str(k).lower() for k in body.keys()})
    if bad:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=(
                f"RBI CoFT violation: raw card fields {sorted(bad)} are strictly forbidden. "
                "Send only gateway token metadata (last4, network_brand, expiry, token_ref)."
            ),
        )
    return body


class BillingProfileUpdate(BaseModel):
    country_code: str = Field(default="IN", min_length=2, max_length=8)
    country_name: str = Field(default="India", min_length=2, max_length=80)
    currency_code: str = Field(default="INR", min_length=3, max_length=8)
    billing_name: str = Field(default="SprintX Guest", max_length=160)
    billing_email: str = Field(default="", max_length=220)
    gstin_optional: str | None = Field(default=None, max_length=32)


class TokenizedMethodCreate(BaseModel):
    method_type: str = Field(default="CARD", pattern="^(CARD|UPI|WALLET)$")
    network_brand: str = Field(min_length=2, max_length=32)
    card_type: str | None = Field(default="DEBIT", pattern="^(DEBIT|CREDIT)$")
    last4: str | None = Field(default=None, pattern="^[0-9]{4}$")
    masked_identifier: str | None = Field(default=None, max_length=80)
    holder_name: str = Field(default="", max_length=160)
    expiry_month: int | None = Field(default=None, ge=1, le=12)
    expiry_year: int | None = Field(default=None, ge=2024, le=2060)
    token_ref: str | None = Field(default=None, max_length=128)
    rbi_consent: bool = False
    set_as_default: bool = False


class MethodLabelPatch(BaseModel):
    holder_name: str = Field(min_length=1, max_length=160)


def _serialize_billing(b: UserBillingProfile) -> dict[str, Any]:
    return {
        "owner_key": b.owner_key,
        "country_code": b.country_code,
        "country_name": b.country_name,
        "currency_code": b.currency_code,
        "billing_name": b.billing_name,
        "billing_email": b.billing_email,
        "gstin_optional": b.gstin_optional,
        "updated_at": b.updated_at.isoformat() if b.updated_at else "",
    }


def _serialize_method(m: SavedPaymentMethod) -> dict[str, Any]:
    return {
        "id": str(m.id),
        "method_type": m.method_type,
        "provider": m.provider,
        "token_ref": m.token_ref,
        "network_brand": m.network_brand,
        "card_type": m.card_type,
        "masked_identifier": m.masked_identifier,
        "last4": m.last4,
        "holder_name": m.holder_name,
        "expiry_month": m.expiry_month,
        "expiry_year": m.expiry_year,
        "is_default": m.is_default,
        "status": m.status,
        "rbi_consent_at": m.rbi_consent_at.isoformat() if m.rbi_consent_at else None,
        "consent_version": m.consent_version,
        "created_at": m.created_at.isoformat() if m.created_at else "",
    }


@router.get("/payments/billing-profile")
async def get_billing_profile(request: Request, session: DbSessionDep) -> dict[str, Any]:
    _require_local_mode()
    owner = _owner_key(request)
    row = (
        await session.execute(
            select(UserBillingProfile).where(UserBillingProfile.owner_key == owner)
        )
    ).scalar_one_or_none()
    if not row:
        return {
            "billing_profile": {
                "owner_key": owner,
                "country_code": "IN",
                "country_name": "India",
                "currency_code": "INR",
                "billing_name": "SprintX Guest",
                "billing_email": "",
                "gstin_optional": None,
                "updated_at": "",
            }
        }
    return {"billing_profile": _serialize_billing(row)}


@router.put("/payments/billing-profile")
async def update_billing_profile(
    payload: BillingProfileUpdate, request: Request, session: DbSessionDep
) -> dict[str, Any]:
    _require_local_mode()
    owner = _owner_key(request)
    row = (
        await session.execute(
            select(UserBillingProfile).where(UserBillingProfile.owner_key == owner)
        )
    ).scalar_one_or_none()
    if not row:
        row = UserBillingProfile(owner_key=owner)
        session.add(row)
    row.country_code = payload.country_code.upper()
    row.country_name = payload.country_name.strip()
    row.currency_code = payload.currency_code.upper()
    row.billing_name = payload.billing_name.strip() or "SprintX Guest"
    row.billing_email = payload.billing_email.strip()
    row.gstin_optional = payload.gstin_optional.strip() if payload.gstin_optional else None
    row.updated_at = utc_now()

    session.add(
        PaymentMethodAuditLog(
            owner_key=owner,
            action="BILLING_UPDATED",
            metadata_json={"country": row.country_code, "currency": row.currency_code},
        )
    )
    await session.commit()
    await session.refresh(row)
    return {"billing_profile": _serialize_billing(row)}


@router.get("/payments/methods")
async def list_saved_methods(request: Request, session: DbSessionDep) -> dict[str, Any]:
    _require_local_mode()
    owner = _owner_key(request)
    rows = (
        await session.execute(
            select(SavedPaymentMethod)
            .where(SavedPaymentMethod.owner_key == owner, SavedPaymentMethod.status == "ACTIVE")
            .order_by(desc(SavedPaymentMethod.is_default), desc(SavedPaymentMethod.created_at))
        )
    ).scalars().all()
    return {"methods": [_serialize_method(r) for r in rows]}


@router.post("/payments/methods", status_code=status.HTTP_201_CREATED)
async def create_tokenized_method(request: Request, session: DbSessionDep) -> dict[str, Any]:
    _require_local_mode()
    raw = await _reject_raw_card_fields(request)
    payload = TokenizedMethodCreate.model_validate(raw)

    if payload.method_type == "CARD":
        if not payload.rbi_consent:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Explicit RBI tokenization consent is required before saving a card.",
            )
        if not payload.last4 or not payload.expiry_month or not payload.expiry_year:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Tokenized card requires last4, expiry_month, and expiry_year.",
            )

    owner = _owner_key(request)
    existing_active = (
        await session.execute(
            select(SavedPaymentMethod).where(
                SavedPaymentMethod.owner_key == owner, SavedPaymentMethod.status == "ACTIVE"
            )
        )
    ).scalars().all()

    make_default = payload.set_as_default or len(existing_active) == 0
    if make_default:
        for ex in existing_active:
            ex.is_default = False

    masked = (
        f"**** {payload.last4}"
        if payload.method_type == "CARD" and payload.last4
        else (payload.masked_identifier or payload.network_brand).strip()
    )
    tok = (payload.token_ref or f"tok_prev_{secrets.token_hex(6)}").strip()
    row = SavedPaymentMethod(
        owner_key=owner,
        method_type=payload.method_type,
        provider="PREVIEW",
        token_ref=tok,
        network_brand=payload.network_brand.upper(),
        card_type=payload.card_type if payload.method_type == "CARD" else None,
        masked_identifier=masked,
        last4=payload.last4 if payload.method_type == "CARD" else None,
        holder_name=payload.holder_name.strip(),
        expiry_month=payload.expiry_month,
        expiry_year=payload.expiry_year,
        is_default=make_default,
        status="ACTIVE",
        rbi_consent_at=utc_now() if payload.rbi_consent else None,
        consent_version="RBI-CoFT-v1",
    )
    session.add(row)
    await session.flush()

    session.add(
        PaymentMethodAuditLog(
            owner_key=owner,
            method_id=str(row.id),
            action="TOKEN_CREATED",
            metadata_json={"network": row.network_brand, "last4": row.last4, "default": make_default},
        )
    )
    await session.commit()
    await session.refresh(row)

    data = _serialize_method(row)
    await live_hub.broadcast("payment_methods.updated", {"owner_key": owner, "action": "created"})
    return {"method": data}


@router.patch("/payments/methods/{method_id}")
async def edit_method_label(
    method_id: uuid.UUID,
    payload: MethodLabelPatch,
    request: Request,
    session: DbSessionDep,
) -> dict[str, Any]:
    _require_local_mode()
    owner = _owner_key(request)
    row = await session.get(SavedPaymentMethod, method_id)
    if not row or row.owner_key != owner or row.status != "ACTIVE":
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Payment method not found.")
    row.holder_name = payload.holder_name.strip()
    session.add(
        PaymentMethodAuditLog(
            owner_key=owner,
            method_id=str(row.id),
            action="LABEL_EDITED",
            metadata_json={"holder_name": row.holder_name},
        )
    )
    await session.commit()
    await session.refresh(row)
    await live_hub.broadcast("payment_methods.updated", {"owner_key": owner, "action": "edited"})
    return {"method": _serialize_method(row)}


@router.post("/payments/methods/{method_id}/default")
async def set_default_method(
    method_id: uuid.UUID, request: Request, session: DbSessionDep
) -> dict[str, Any]:
    _require_local_mode()
    owner = _owner_key(request)
    rows = (
        await session.execute(
            select(SavedPaymentMethod).where(
                SavedPaymentMethod.owner_key == owner, SavedPaymentMethod.status == "ACTIVE"
            )
        )
    ).scalars().all()
    target = next((r for r in rows if r.id == method_id), None)
    if not target:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Payment method not found.")
    for r in rows:
        r.is_default = r.id == method_id
    session.add(
        PaymentMethodAuditLog(
            owner_key=owner,
            method_id=str(target.id),
            action="SET_DEFAULT",
            metadata_json={"network": target.network_brand, "last4": target.last4},
        )
    )
    await session.commit()
    await session.refresh(target)
    await live_hub.broadcast("payment_methods.updated", {"owner_key": owner, "action": "default"})
    return {"method": _serialize_method(target)}


@router.delete("/payments/methods/{method_id}")
async def delete_tokenized_method(
    method_id: uuid.UUID, request: Request, session: DbSessionDep
) -> dict[str, Any]:
    _require_local_mode()
    owner = _owner_key(request)
    row = await session.get(SavedPaymentMethod, method_id)
    if not row or row.owner_key != owner or row.status != "ACTIVE":
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Payment method not found.")

    was_default = row.is_default
    row.status = "REVOKED"
    row.is_default = False
    row.revoked_at = utc_now()

    if was_default:
        nxt = (
            await session.execute(
                select(SavedPaymentMethod)
                .where(
                    SavedPaymentMethod.owner_key == owner,
                    SavedPaymentMethod.status == "ACTIVE",
                    SavedPaymentMethod.id != method_id,
                )
                .order_by(desc(SavedPaymentMethod.created_at))
                .limit(1)
            )
        ).scalar_one_or_none()
        if nxt:
            nxt.is_default = True

    session.add(
        PaymentMethodAuditLog(
            owner_key=owner,
            method_id=str(row.id),
            action="TOKEN_REVOKED",
            metadata_json={"network": row.network_brand, "last4": row.last4},
        )
    )
    await session.commit()
    await live_hub.broadcast("payment_methods.updated", {"owner_key": owner, "action": "revoked"})
    return {"id": str(row.id), "status": "REVOKED"}


@router.get("/admin/payment-methods/summary")
async def admin_payment_methods_summary(session: DbSessionDep) -> dict[str, Any]:
    """Read-only RBI token vault audit summary for Admin Portal (ZERO PAN/CVV ever exposed)."""
    _require_local_mode()
    methods = (await session.execute(select(SavedPaymentMethod))).scalars().all()
    logs = (
        await session.execute(
            select(PaymentMethodAuditLog).order_by(desc(PaymentMethodAuditLog.created_at)).limit(25)
        )
    ).scalars().all()
    return {
        "active_tokens": sum(1 for m in methods if m.status == "ACTIVE"),
        "revoked_tokens": sum(1 for m in methods if m.status == "REVOKED"),
        "cards_active": sum(1 for m in methods if m.status == "ACTIVE" and m.method_type == "CARD"),
        "recent_audit": [
            {
                "action": l.action,
                "method_id": l.method_id,
                "metadata": l.metadata_json,
                "created_at": l.created_at.isoformat() if l.created_at else "",
            }
            for l in logs
        ],
    }

