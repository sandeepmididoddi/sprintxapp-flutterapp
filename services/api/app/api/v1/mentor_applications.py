"""Phase 8 API routes: Mentor KYC Applications, Verification Review, Auto-Promotion & Email Outbox."""

import hashlib
import secrets
import uuid
from datetime import timedelta
from typing import Any

from fastapi import APIRouter, HTTPException, Query, status
from fastapi.responses import Response
from pydantic import BaseModel, Field
from sqlalchemy import desc, select

from app.auth.dependencies import DbSessionDep
from app.core.config import get_settings
from app.models.identity import User, utc_now
from app.models.mentor_kyc import EmailLog, MentorApplication, MentorApplicationStatus
from app.models.mentors import MentorProfile
from app.services.email_service import (
    send_application_approved_email,
    send_application_feedback_email,
    send_application_submitted_emails,
)
from app.services.kyc_storage import mask_govt_id, read_kyc_document, save_kyc_document
from app.services.live_hub import live_hub

router = APIRouter(tags=["mentor-applications"])


class DocUploadPayload(BaseModel):
    filename: str = Field(min_length=3, max_length=180)
    content_base64: str = Field(min_length=4)


class MentorApplicationSubmitRequest(BaseModel):
    full_name: str = Field(min_length=2, max_length=160)
    email: str = Field(min_length=5, max_length=200)
    phone: str = Field(min_length=6, max_length=32)
    city: str = Field(default="Hyderabad", min_length=2, max_length=120)
    linkedin_url: str | None = Field(default=None, max_length=500)

    company_role: str = Field(min_length=2, max_length=160)
    experience_years: int = Field(default=2, ge=0, le=70)
    tagline: str = Field(default="", max_length=200)
    bio: str | None = Field(default=None, max_length=2000)
    specialties: list[str] = Field(default_factory=list)
    hourly_rate_inr: int = Field(default=1000, ge=0, le=100000)
    daily_rate_inr: int = Field(default=3000, ge=0, le=500000)

    govt_id_type: str = Field(default="AADHAAR", max_length=32)
    govt_id_number: str = Field(min_length=4, max_length=64)
    govt_id_doc: DocUploadPayload | None = None

    education_degree: str = Field(min_length=2, max_length=160)
    education_institution: str = Field(min_length=2, max_length=200)
    education_year: str = Field(default="", max_length=16)
    education_doc: DocUploadPayload | None = None


class MentorReviewRequest(BaseModel):
    action: str = Field(pattern="^(UNDER_REVIEW|CHANGES_REQUESTED|REJECTED|APPROVED)$")
    checks: dict[str, bool] = Field(default_factory=dict)
    reviewer_notes: str = Field(default="", max_length=1000)
    reviewer_name: str = Field(default="Admin Verification Desk", max_length=120)


class MentorProfileSetupRequest(BaseModel):
    reference_code: str = Field(min_length=4, max_length=32)
    setup_token: str | None = Field(default=None, max_length=160)
    tagline: str = Field(min_length=4, max_length=180)
    bio: str = Field(min_length=10, max_length=2000)
    specialties: list[str] = Field(default_factory=list)
    tools_badges: list[str] = Field(default_factory=lambda: ["google_meet", "google_calendar"])
    hourly_rate_inr: int = Field(ge=0, le=100000)
    daily_rate_inr: int = Field(ge=0, le=500000)
    availability_label: str = Field(default="Available this week", max_length=120)


def _require_local_mode() -> None:
    if get_settings().environment != "local":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Admin authentication required in non-local environments.",
        )


def _serialize_app(app: MentorApplication) -> dict[str, Any]:
    return {
        "id": str(app.id),
        "reference_code": app.reference_code,
        "name": app.full_name,
        "full_name": app.full_name,
        "email": app.email,
        "phone": app.phone,
        "city": app.city,
        "linkedin_url": app.linkedin_url,
        "company_role": app.company_role,
        "company": app.company_role,
        "experience_years": app.experience_years,
        "tagline": app.tagline,
        "bio": app.bio,
        "specialties": app.specialties_json or [],
        "hourly_inr": round(app.hourly_rate_paise / 100),
        "daily_inr": round(app.daily_rate_paise / 100),
        "role": f"Mentor Applicant · ₹{round(app.hourly_rate_paise / 100)}/hr",
        "govt_id_type": app.govt_id_type,
        "govt_id_masked": app.govt_id_masked,
        "govt_id_doc_name": app.govt_id_doc_name,
        "has_govt_id_doc": bool(app.govt_id_doc_key),
        "education_degree": app.education_degree,
        "education_institution": app.education_institution,
        "education_year": app.education_year,
        "education_doc_name": app.education_doc_name,
        "has_education_doc": bool(app.education_doc_key),
        "status": app.status,
        "checks": app.checks_json
        or {
            "id_name_match": False,
            "id_doc_valid": False,
            "edu_verified": False,
            "profile_authentic": False,
        },
        "reviewer_notes": app.reviewer_notes or "",
        "reviewed_by": app.reviewed_by,
        "reviewed_at": app.reviewed_at.isoformat() if app.reviewed_at else None,
        "approved_mentor_id": str(app.approved_mentor_id) if app.approved_mentor_id else None,
        "created_at": app.created_at.isoformat() if app.created_at else "",
        "updated_at": app.updated_at.isoformat() if app.updated_at else "",
    }


def _serialize_email(e: EmailLog) -> dict[str, Any]:
    return {
        "id": str(e.id),
        "recipient_email": e.recipient_email,
        "recipient_role": e.recipient_role,
        "template_key": e.template_key,
        "subject": e.subject,
        "body_preview": e.body_preview,
        "status": e.status,
        "related_ref": e.related_ref,
        "created_at": e.created_at.isoformat() if e.created_at else "",
    }


def _generate_ref() -> str:
    return f"MNT-2026-{secrets.randbelow(9000) + 1000}"


# ---------------------------------------------------------------------------
# User-facing endpoints (NO /admin/* paths called by apps/mobile)
# ---------------------------------------------------------------------------


@router.post("/mentors/applications", status_code=status.HTTP_201_CREATED)
async def submit_mentor_application(
    payload: MentorApplicationSubmitRequest,
    session: DbSessionDep,
) -> dict[str, Any]:
    """Submit full Mentor onboarding application with masked KYC & dual emails."""
    _require_local_mode()

    app_uuid = uuid.uuid4()
    ref_code = _generate_ref()
    # Ensure unique reference code
    while (
        await session.execute(
            select(MentorApplication.id).where(MentorApplication.reference_code == ref_code)
        )
    ).first():
        ref_code = _generate_ref()

    govt_key: str | None = None
    govt_name: str | None = None
    if payload.govt_id_doc:
        govt_key, govt_name = save_kyc_document(
            str(app_uuid), "govt_id", payload.govt_id_doc.filename, payload.govt_id_doc.content_base64
        )

    edu_key: str | None = None
    edu_name: str | None = None
    if payload.education_doc:
        edu_key, edu_name = save_kyc_document(
            str(app_uuid), "education", payload.education_doc.filename, payload.education_doc.content_base64
        )

    record = MentorApplication(
        id=app_uuid,
        reference_code=ref_code,
        full_name=payload.full_name.strip(),
        email=payload.email.strip().lower(),
        phone=payload.phone.strip(),
        city=payload.city.strip(),
        linkedin_url=(payload.linkedin_url or "").strip() or None,
        company_role=payload.company_role.strip(),
        experience_years=payload.experience_years,
        tagline=payload.tagline.strip() or f"{payload.company_role.strip()} mentor",
        bio=(payload.bio or "").strip() or None,
        specialties_json=[s.strip() for s in payload.specialties if s.strip()][:8],
        hourly_rate_paise=payload.hourly_rate_inr * 100,
        daily_rate_paise=payload.daily_rate_inr * 100,
        govt_id_type=payload.govt_id_type.strip().upper(),
        govt_id_masked=mask_govt_id(payload.govt_id_type, payload.govt_id_number),
        govt_id_doc_key=govt_key,
        govt_id_doc_name=govt_name,
        education_degree=payload.education_degree.strip(),
        education_institution=payload.education_institution.strip(),
        education_year=payload.education_year.strip(),
        education_doc_key=edu_key,
        education_doc_name=edu_name,
        status=MentorApplicationStatus.PENDING_REVIEW.value,
        checks_json={
            "id_name_match": False,
            "id_doc_valid": False,
            "edu_verified": False,
            "profile_authentic": False,
        },
    )
    session.add(record)
    await session.flush()

    emails = await send_application_submitted_emails(
        session,
        applicant_name=record.full_name,
        applicant_email=record.email,
        company_role=record.company_role,
        city=record.city,
        hourly_rate_inr=payload.hourly_rate_inr,
        reference_code=record.reference_code,
    )
    await session.commit()
    await session.refresh(record)

    data = _serialize_app(record)
    live_hub.add_local_approval(data)
    notified = await live_hub.broadcast("mentor.application.submitted", data)
    return {
        "status": "submitted",
        "application": data,
        "emails_queued": len(emails),
        "notified_clients": notified,
    }


@router.get("/mentors/applications/latest")
async def get_latest_mentor_application(
    session: DbSessionDep,
    email: str | None = Query(default=None),
    ref: str | None = Query(default=None),
) -> dict[str, Any]:
    """Fetch applicant's own latest status for mobile tracker & setup unlock."""
    _require_local_mode()
    stmt = select(MentorApplication).order_by(desc(MentorApplication.updated_at))
    if ref:
        stmt = stmt.where(MentorApplication.reference_code == ref.strip())
    elif email:
        stmt = stmt.where(MentorApplication.email == email.strip().lower())
    record = (await session.execute(stmt.limit(1))).scalar_one_or_none()
    return {"application": _serialize_app(record) if record else None}


@router.patch("/mentors/applications/{app_id}/resubmit")
async def resubmit_mentor_application(
    app_id: uuid.UUID,
    payload: MentorApplicationSubmitRequest,
    session: DbSessionDep,
) -> dict[str, Any]:
    """Resubmit updated details/documents after Admin requests changes."""
    _require_local_mode()
    record = (
        await session.execute(select(MentorApplication).where(MentorApplication.id == app_id))
    ).scalar_one_or_none()
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Application not found.")

    if payload.govt_id_doc:
        record.govt_id_doc_key, record.govt_id_doc_name = save_kyc_document(
            str(record.id), "govt_id", payload.govt_id_doc.filename, payload.govt_id_doc.content_base64
        )
    if payload.education_doc:
        record.education_doc_key, record.education_doc_name = save_kyc_document(
            str(record.id), "education", payload.education_doc.filename, payload.education_doc.content_base64
        )

    record.full_name = payload.full_name.strip()
    record.email = payload.email.strip().lower()
    record.phone = payload.phone.strip()
    record.city = payload.city.strip()
    record.linkedin_url = (payload.linkedin_url or "").strip() or None
    record.company_role = payload.company_role.strip()
    record.experience_years = payload.experience_years
    record.tagline = payload.tagline.strip() or record.tagline
    record.bio = (payload.bio or "").strip() or None
    record.specialties_json = [s.strip() for s in payload.specialties if s.strip()][:8]
    record.hourly_rate_paise = payload.hourly_rate_inr * 100
    record.daily_rate_paise = payload.daily_rate_inr * 100
    record.govt_id_type = payload.govt_id_type.strip().upper()
    record.govt_id_masked = mask_govt_id(payload.govt_id_type, payload.govt_id_number)
    record.education_degree = payload.education_degree.strip()
    record.education_institution = payload.education_institution.strip()
    record.education_year = payload.education_year.strip()
    record.status = MentorApplicationStatus.PENDING_REVIEW.value
    record.updated_at = utc_now()

    await send_application_submitted_emails(
        session,
        applicant_name=record.full_name,
        applicant_email=record.email,
        company_role=record.company_role,
        city=record.city,
        hourly_rate_inr=payload.hourly_rate_inr,
        reference_code=record.reference_code,
    )
    await session.commit()
    await session.refresh(record)

    data = _serialize_app(record)
    live_hub.add_local_approval(data)
    await live_hub.broadcast("mentor.application.submitted", data)
    return {"status": "resubmitted", "application": data}


@router.patch("/mentors/profile/setup")
async def complete_mentor_profile_setup(
    payload: MentorProfileSetupRequest,
    session: DbSessionDep,
) -> dict[str, Any]:
    """Approved mentor completes public profile & goes LIVE in marketplace."""
    _require_local_mode()
    record = (
        await session.execute(
            select(MentorApplication).where(
                MentorApplication.reference_code == payload.reference_code.strip()
            )
        )
    ).scalar_one_or_none()
    if not record or record.status not in (
        MentorApplicationStatus.APPROVED.value,
        MentorApplicationStatus.LIVE.value,
    ):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Mentor application must be APPROVED before profile setup.",
        )

    mentor: MentorProfile | None = None
    if record.approved_mentor_id:
        mentor = (
            await session.execute(
                select(MentorProfile).where(MentorProfile.id == record.approved_mentor_id)
            )
        ).scalar_one_or_none()
    if not mentor:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Promoted mentor profile missing.")

    mentor.tagline = payload.tagline.strip()
    mentor.bio = payload.bio.strip()
    mentor.specialties = [s.strip() for s in payload.specialties if s.strip()][:8]
    mentor.tools_badges = payload.tools_badges or ["google_meet", "google_calendar"]
    mentor.hourly_rate_paise = payload.hourly_rate_inr * 100
    mentor.daily_rate_paise = payload.daily_rate_inr * 100
    mentor.availability_label = payload.availability_label.strip() or "Available this week"
    mentor.updated_at = utc_now()

    record.tagline = mentor.tagline
    record.bio = mentor.bio
    record.specialties_json = mentor.specialties
    record.hourly_rate_paise = mentor.hourly_rate_paise
    record.daily_rate_paise = mentor.daily_rate_paise
    record.status = MentorApplicationStatus.LIVE.value
    record.updated_at = utc_now()

    await session.commit()
    await session.refresh(mentor)
    await session.refresh(record)

    live_mentor = {
        "id": str(mentor.id),
        "reference_code": record.reference_code,
        "name": mentor.display_name,
        "role": mentor.company_role,
        "tagline": mentor.tagline,
        "bio": mentor.bio,
        "city": mentor.city,
        "hourly": round((mentor.hourly_rate_paise or 0) / 100),
        "daily": round((mentor.daily_rate_paise or 0) / 100),
        "specialties": mentor.specialties or [],
        "tools_badges": mentor.tools_badges or [],
        "availability_label": mentor.availability_label,
        "verified": mentor.is_verified,
        "top": mentor.is_featured_famous,
        "setup_status": "LIVE",
    }
    await live_hub.broadcast("mentor.live", live_mentor)
    await live_hub.broadcast("mentor.application.updated", _serialize_app(record))
    return {"status": "LIVE", "mentor": live_mentor, "application": _serialize_app(record)}


# ---------------------------------------------------------------------------
# Admin review endpoints (/api/v1/admin/* — strictly gated!)
# ---------------------------------------------------------------------------


@router.get("/admin/applications")
async def admin_list_applications(session: DbSessionDep) -> dict[str, Any]:
    _require_local_mode()
    apps = (
        await session.execute(
            select(MentorApplication).order_by(desc(MentorApplication.created_at)).limit(100)
        )
    ).scalars().all()
    emails = (
        await session.execute(select(EmailLog).order_by(desc(EmailLog.created_at)).limit(50))
    ).scalars().all()
    return {
        "applications": [_serialize_app(a) for a in apps],
        "email_logs": [_serialize_email(e) for e in emails],
    }


@router.get("/admin/applications/{app_id}/doc/{kind}")
async def admin_get_application_doc(
    app_id: uuid.UUID, kind: str, session: DbSessionDep
) -> Response:
    _require_local_mode()
    record = (
        await session.execute(select(MentorApplication).where(MentorApplication.id == app_id))
    ).scalar_one_or_none()
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Application not found.")
    key = record.govt_id_doc_key if kind == "govt_id" else record.education_doc_key if kind == "education" else None
    display_name = record.govt_id_doc_name if kind == "govt_id" else record.education_doc_name
    if not key:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="No document uploaded.")
    raw_bytes, mime = read_kyc_document(key)
    return Response(
        content=raw_bytes,
        media_type=mime,
        headers={"Content-Disposition": f'inline; filename="{display_name or kind}"'},
    )


@router.post("/admin/applications/{app_id}/review")
async def admin_review_application(
    app_id: uuid.UUID,
    payload: MentorReviewRequest,
    session: DbSessionDep,
) -> dict[str, Any]:
    _require_local_mode()
    record = (
        await session.execute(select(MentorApplication).where(MentorApplication.id == app_id))
    ).scalar_one_or_none()
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Application not found.")

    required_checks = ("id_name_match", "id_doc_valid", "edu_verified", "profile_authentic")
    merged_checks = {k: bool(payload.checks.get(k, (record.checks_json or {}).get(k, False))) for k in required_checks}
    record.checks_json = merged_checks
    record.reviewer_notes = payload.reviewer_notes.strip() or record.reviewer_notes
    record.reviewed_by = payload.reviewer_name
    record.reviewed_at = utc_now()

    promoted_mentor_payload: dict[str, Any] | None = None
    email_sent: dict[str, Any] | None = None

    if payload.action == MentorApplicationStatus.APPROVED.value:
        missing = [k for k in required_checks if not merged_checks.get(k)]
        if missing:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="All 4 Govt ID & education verification checks must be ticked before approving.",
            )

        # Create/link User + MentorProfile atomically
        mentor: MentorProfile | None = None
        if record.approved_mentor_id:
            mentor = (
                await session.execute(
                    select(MentorProfile).where(MentorProfile.id == record.approved_mentor_id)
                )
            ).scalar_one_or_none()

        if mentor is None:
            owner_user_id = record.user_id
            if owner_user_id is None:
                user = User(onboarding_completed=True)
                session.add(user)
                await session.flush()
                owner_user_id = user.id
                record.user_id = owner_user_id

            mentor = MentorProfile(
                user_id=owner_user_id,
                display_name=record.full_name,
                tagline=record.tagline or f"{record.company_role} mentor",
                bio=record.bio,
                company_role=record.company_role,
                availability_label="Setup pending",
                specialties=record.specialties_json or ["Mentorship"],
                tools_badges=["google_meet", "google_calendar"],
                is_verified=True,
                verified_at=utc_now(),
                hourly_rate_paise=record.hourly_rate_paise,
                daily_rate_paise=record.daily_rate_paise,
                city=record.city,
            )
            session.add(mentor)
            await session.flush()
            record.approved_mentor_id = mentor.id
        else:
            mentor.is_verified = True
            mentor.verified_at = utc_now()

        raw_token = secrets.token_urlsafe(24)
        record.setup_token_hash = hashlib.sha256(raw_token.encode()).hexdigest()
        record.setup_token_expires_at = utc_now() + timedelta(days=14)
        record.status = MentorApplicationStatus.APPROVED.value

        email_sent = await send_application_approved_email(
            session,
            applicant_name=record.full_name,
            applicant_email=record.email,
            reference_code=record.reference_code,
            hourly_rate_inr=round(record.hourly_rate_paise / 100),
            setup_token=raw_token,
        )
        promoted_mentor_payload = {
            "id": str(mentor.id),
            "reference_code": record.reference_code,
            "name": mentor.display_name,
            "role": mentor.company_role,
            "city": mentor.city,
            "hourly": round((mentor.hourly_rate_paise or 0) / 100),
            "daily": round((mentor.daily_rate_paise or 0) / 100),
            "verified": True,
            "top": mentor.is_featured_famous,
            "rating": 5.0,
            "setup_status": "SETUP_PENDING",
        }
    elif payload.action in (
        MentorApplicationStatus.CHANGES_REQUESTED.value,
        MentorApplicationStatus.REJECTED.value,
    ):
        if len(payload.reviewer_notes.strip()) < 4:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Reviewer notes/reason are required for Reject or Request Changes.",
            )
        record.status = payload.action
        email_sent = await send_application_feedback_email(
            session,
            applicant_name=record.full_name,
            applicant_email=record.email,
            reference_code=record.reference_code,
            new_status=record.status,
            reviewer_notes=record.reviewer_notes or "",
        )
    else:
        record.status = MentorApplicationStatus.UNDER_REVIEW.value

    record.updated_at = utc_now()
    await session.commit()
    await session.refresh(record)

    data = _serialize_app(record)
    live_hub.add_local_approval(data)
    await live_hub.broadcast("mentor.application.updated", data)
    if promoted_mentor_payload:
        await live_hub.broadcast("mentor.promoted", promoted_mentor_payload)

    return {
        "application": data,
        "promoted_mentor": promoted_mentor_payload,
        "email_sent": email_sent,
    }


@router.get("/admin/email-logs")
async def admin_list_email_logs(session: DbSessionDep) -> dict[str, Any]:
    _require_local_mode()
    rows = (
        await session.execute(select(EmailLog).order_by(desc(EmailLog.created_at)).limit(80))
    ).scalars().all()
    return {"email_logs": [_serialize_email(e) for e in rows]}
