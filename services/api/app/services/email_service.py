"""Transactional Email Service & Outbox Logger (console_outbox in dev; SMTP/SES in prod)."""

import asyncio
import logging
import smtplib
from email.message import EmailMessage
from typing import Any

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.models.mentor_kyc import EmailLog
from app.services.live_hub import live_hub

logger = logging.getLogger(__name__)


def _send_smtp_sync(to_email: str, subject: str, body_text: str) -> None:
    s = get_settings()
    msg = EmailMessage()
    msg["From"] = s.email_from
    msg["To"] = to_email
    msg["Subject"] = subject
    msg.set_content(body_text)

    with smtplib.SMTP(s.smtp_host, s.smtp_port, timeout=12) as server:
        server.starttls()
        if s.smtp_user and s.smtp_pass:
            server.login(s.smtp_user, s.smtp_pass)
        server.send_message(msg)


async def dispatch_email(
    session: AsyncSession,
    *,
    recipient_email: str,
    recipient_role: str,
    template_key: str,
    subject: str,
    body_preview: str,
    related_ref: str,
) -> dict[str, Any]:
    """Persist email to outbox log and send via SMTP when configured."""
    s = get_settings()
    delivery_status = "PREVIEW_ONLY"

    if s.email_provider.lower() == "smtp" and s.smtp_host:
        try:
            await asyncio.to_thread(_send_smtp_sync, recipient_email, subject, body_preview)
            delivery_status = "SENT"
        except Exception as exc:
            logger.warning("SMTP dispatch failed for %s: %s", recipient_email, exc)
            delivery_status = "FAILED"
    else:
        logger.info(
            "[EMAIL OUTBOX PREVIEW] to=%s (%s) template=%s ref=%s subject=%s",
            recipient_email,
            recipient_role,
            template_key,
            related_ref,
            subject,
        )

    log_entry = EmailLog(
        recipient_email=recipient_email,
        recipient_role=recipient_role,
        template_key=template_key,
        subject=subject,
        body_preview=body_preview,
        status=delivery_status,
        related_ref=related_ref,
    )
    session.add(log_entry)
    await session.flush()

    serialized = {
        "id": str(log_entry.id),
        "recipient_email": log_entry.recipient_email,
        "recipient_role": log_entry.recipient_role,
        "template_key": log_entry.template_key,
        "subject": log_entry.subject,
        "body_preview": log_entry.body_preview,
        "status": log_entry.status,
        "related_ref": log_entry.related_ref,
        "created_at": log_entry.created_at.isoformat() if log_entry.created_at else "",
    }
    await live_hub.broadcast("email.logged", serialized)
    return serialized


async def send_application_submitted_emails(
    session: AsyncSession,
    *,
    applicant_name: str,
    applicant_email: str,
    company_role: str,
    city: str,
    hourly_rate_inr: int,
    reference_code: str,
) -> list[dict[str, Any]]:
    admin_email = get_settings().admin_alert_email
    e1 = await dispatch_email(
        session,
        recipient_email=applicant_email,
        recipient_role="MENTOR",
        template_key="mentor_application_received",
        subject=f"SprintX Mentor Application Received ({reference_code})",
        body_preview=(
            f"Hi {applicant_name},\n\n"
            f"We received your Verified Mentor application ({reference_code}) for {company_role}, {city} "
            f"(proposed ₹{hourly_rate_inr}/hr).\n\n"
            "Our Trust & Verification team is reviewing your Govt ID and education credentials. "
            "Typical review SLA: 24–48 hours.\n\n"
            "— SprintX Verification Team"
        ),
        related_ref=reference_code,
    )
    e2 = await dispatch_email(
        session,
        recipient_email=admin_email,
        recipient_role="ADMIN",
        template_key="admin_new_mentor_alert",
        subject=f"[Admin Action] New Mentor KYC Application: {applicant_name} ({reference_code})",
        body_preview=(
            f"New mentor verification request submitted:\n"
            f"• Applicant: {applicant_name} ({applicant_email})\n"
            f"• Role: {company_role}\n"
            f"• City: {city}\n"
            f"• Proposed Rate: ₹{hourly_rate_inr}/hr\n"
            f"• Ref ID: {reference_code}\n\n"
            "Open SprintX Admin Portal → Approvals → Review Drawer to verify Govt ID & education docs."
        ),
        related_ref=reference_code,
    )
    return [e1, e2]


async def send_application_feedback_email(
    session: AsyncSession,
    *,
    applicant_name: str,
    applicant_email: str,
    reference_code: str,
    new_status: str,
    reviewer_notes: str,
) -> dict[str, Any]:
    label = "Changes Requested" if new_status == "CHANGES_REQUESTED" else "Application Not Approved"
    return await dispatch_email(
        session,
        recipient_email=applicant_email,
        recipient_role="MENTOR",
        template_key="mentor_application_feedback",
        subject=f"SprintX Mentor Verification Update: {label} ({reference_code})",
        body_preview=(
            f"Hi {applicant_name},\n\n"
            f"Your mentor application ({reference_code}) status is now: {label}.\n\n"
            f"Reviewer Notes:\n{reviewer_notes}\n\n"
            + (
                "Please open SprintX App → Verified Mentors → Application Status to update your details/documents and resubmit."
                if new_status == "CHANGES_REQUESTED"
                else "You may re-apply once your verification criteria are updated."
            )
            + "\n\n— SprintX Verification Team"
        ),
        related_ref=reference_code,
    )


async def send_application_approved_email(
    session: AsyncSession,
    *,
    applicant_name: str,
    applicant_email: str,
    reference_code: str,
    hourly_rate_inr: int,
    setup_token: str,
) -> dict[str, Any]:
    setup_link = f"sprintx://mentor/setup?ref={reference_code}&token={setup_token}"
    return await dispatch_email(
        session,
        recipient_email=applicant_email,
        recipient_role="MENTOR",
        template_key="mentor_application_approved",
        subject=f"Congratulations! You're a Verified SprintX Mentor ({reference_code})",
        body_preview=(
            f"Hi {applicant_name},\n\n"
            "Your Govt ID and education verification is COMPLETE! You are now approved as a Verified SprintX Mentor "
            f"(starting rate ₹{hourly_rate_inr}/hr).\n\n"
            "Next Step — Complete & Publish Your Mentor Profile:\n"
            f"{setup_link}\n\n"
            "Open SprintX App → Verified Mentors → Menu (⋮) → Complete / Edit Mentor Profile to set your bio, "
            "specialties, Google Meet/Calendar/Notion links, and weekly availability slots.\n\n"
            "— SprintX Verification Team"
        ),
        related_ref=reference_code,
    )
