"""Business logic for Phase 6B Mentors Marketplace, Booking & Integrations."""

import hashlib
import hmac
import math
import uuid
from datetime import UTC, date, datetime, timedelta

from fastapi import HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.models.identity import User, utc_now
from app.models.mentors import (
    IntegrationProvider,
    IntegrationStatus,
    MentorAvailabilitySlot,
    MentorBooking,
    MentorBookingStatus,
    MentorProfile,
    SlotStatus,
    SlotType,
    SyncJobStatus,
    UserAppIntegration,
)
from app.schemas.mentors import (
    AppIntegrationResponse,
    MentorApplyRequest,
    MentorBookingCreateRequest,
    MentorBookingResponse,
    MentorBookingVerifyRequest,
    MentorPricingUpdateRequest,
    MentorProfileResponse,
    MentorSlotCreateItem,
    MentorSlotResponse,
    MentorVerifyRequest,
)


def _haversine_km(lat1: float, lng1: float, lat2: float, lng2: float) -> float:
    r = 6371.0
    d_lat = math.radians(lat2 - lat1)
    d_lng = math.radians(lng2 - lng1)
    a = (
        math.sin(d_lat / 2) ** 2
        + math.cos(math.radians(lat1))
        * math.cos(math.radians(lat2))
        * math.sin(d_lng / 2) ** 2
    )
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))


def _commission_percent_for_mentor(mentor: MentorProfile) -> int:
    """Charge 15% for Top/Featured mentors, 10% for all other mentors."""
    settings = get_settings()
    if mentor.is_featured_famous or mentor.rating_avg >= 4.8:
        return settings.mentor_commission_top_percent
    return settings.mentor_commission_standard_percent


def _to_mentor_response(
    mentor: MentorProfile, distance_km: float | None = None
) -> MentorProfileResponse:
    return MentorProfileResponse(
        id=mentor.id,
        user_id=mentor.user_id,
        display_name=mentor.display_name,
        tagline=mentor.tagline,
        bio=mentor.bio,
        company_role=mentor.company_role,
        availability_label=mentor.availability_label,
        specialties=list(mentor.specialties or []),
        tools_badges=list(mentor.tools_badges or []),
        cover_image_url=mentor.cover_image_url,
        avatar_url=mentor.avatar_url,
        is_verified=mentor.is_verified,
        verified_at=mentor.verified_at,
        hourly_rate_paise=mentor.hourly_rate_paise,
        daily_rate_paise=mentor.daily_rate_paise,
        default_duration_label=mentor.default_duration_label,
        rating_avg=mentor.rating_avg,
        reviews_count=mentor.reviews_count,
        sessions_count=mentor.sessions_count,
        is_featured_famous=mentor.is_featured_famous,
        is_known=mentor.is_known,
        city=mentor.city,
        latitude=mentor.latitude,
        longitude=mentor.longitude,
        commission_percent=_commission_percent_for_mentor(mentor),
        distance_km=round(distance_km, 1) if distance_km is not None else None,
    )


def _parse_slot_start_utc(slot: MentorAvailabilitySlot) -> datetime:
    """Parse HH:MM or '09:30 AM' into a UTC-aware datetime (IST -5:30 approximation)."""
    raw = slot.start_time.strip().upper()
    try:
        if "AM" in raw or "PM" in raw:
            t = datetime.strptime(raw, "%I:%M %p").time()
        else:
            t = datetime.strptime(raw, "%H:%M").time()
    except ValueError:
        t = datetime.strptime("10:00", "%H:%M").time()
    local_dt = datetime.combine(slot.slot_date, t, tzinfo=UTC) - timedelta(hours=5, minutes=30)
    return local_dt


class MentorsService:
    def __init__(self, session: AsyncSession) -> None:
        self.session = session

    async def list_mentors(
        self,
        *,
        filter_mode: str = "all",
        topic: str | None = None,
        q: str | None = None,
        lat: float | None = None,
        lng: float | None = None,
        radius_km: float = 50.0,
        verified_only: bool = False,
        limit: int = 30,
    ) -> list[MentorProfileResponse]:
        stmt = select(MentorProfile)
        if verified_only:
            stmt = stmt.where(MentorProfile.is_verified.is_(True))
        mode = filter_mode.lower().strip()
        if mode == "famous":
            stmt = stmt.where(MentorProfile.is_featured_famous.is_(True))
        elif mode == "known":
            stmt = stmt.where(MentorProfile.is_known.is_(True))
        elif mode == "top":
            stmt = stmt.order_by(
                MentorProfile.rating_avg.desc(), MentorProfile.sessions_count.desc()
            )
        else:
            stmt = stmt.order_by(
                MentorProfile.is_verified.desc(),
                MentorProfile.is_featured_famous.desc(),
                MentorProfile.rating_avg.desc(),
            )
        rows = list((await self.session.execute(stmt.limit(limit))).scalars().all())
        results: list[MentorProfileResponse] = []
        q_lower = q.lower().strip() if q else None
        topic_lower = topic.lower().strip() if topic else None
        for m in rows:
            haystack = f"{m.display_name} {m.tagline} {m.company_role} {m.city}".lower()
            if q_lower and q_lower not in haystack:
                continue
            if topic_lower and not any(topic_lower in s.lower() for s in (m.specialties or [])):
                continue
            dist: float | None = None
            has_geo = (
                lat is not None
                and lng is not None
                and m.latitude is not None
                and m.longitude is not None
            )
            if has_geo:
                assert lat is not None and lng is not None
                assert m.latitude is not None and m.longitude is not None
                dist = _haversine_km(lat, lng, m.latitude, m.longitude)
                if mode == "nearby" and dist > radius_km:
                    continue
            results.append(_to_mentor_response(m, dist))
        if mode == "nearby" and lat is not None and lng is not None:
            results.sort(key=lambda x: x.distance_km if x.distance_km is not None else 99999.0)
        return results

    async def get_mentor(self, mentor_id: uuid.UUID) -> MentorProfileResponse:
        mentor = await self.session.get(MentorProfile, mentor_id)
        if mentor is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Mentor not found")
        return _to_mentor_response(mentor)

    async def apply_as_mentor(
        self, user: User, payload: MentorApplyRequest
    ) -> MentorProfileResponse:
        existing = (
            await self.session.execute(
                select(MentorProfile).where(MentorProfile.user_id == user.id)
            )
        ).scalar_one_or_none()
        if existing is not None:
            for field in (
                "display_name",
                "tagline",
                "bio",
                "company_role",
                "availability_label",
                "specialties",
                "tools_badges",
                "cover_image_url",
                "avatar_url",
                "hourly_rate_paise",
                "daily_rate_paise",
                "default_duration_label",
                "city",
                "latitude",
                "longitude",
            ):
                setattr(existing, field, getattr(payload, field))
            mentor = existing
        else:
            mentor = MentorProfile(
                user_id=user.id,
                display_name=payload.display_name,
                tagline=payload.tagline,
                bio=payload.bio,
                company_role=payload.company_role,
                availability_label=payload.availability_label,
                specialties=payload.specialties,
                tools_badges=payload.tools_badges,
                cover_image_url=payload.cover_image_url,
                avatar_url=payload.avatar_url,
                hourly_rate_paise=payload.hourly_rate_paise,
                daily_rate_paise=payload.daily_rate_paise,
                default_duration_label=payload.default_duration_label,
                city=payload.city,
                latitude=payload.latitude,
                longitude=payload.longitude,
                is_verified=False,
            )
            self.session.add(mentor)
        await self.session.commit()
        await self.session.refresh(mentor)
        return _to_mentor_response(mentor)

    async def update_pricing(
        self, mentor_id: uuid.UUID, actor: User, payload: MentorPricingUpdateRequest
    ) -> MentorProfileResponse:
        """Allow mentor (owner) to update pricing freely in INR (paise) via admin panel."""
        mentor = await self.session.get(MentorProfile, mentor_id)
        if mentor is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Mentor not found")
        if mentor.user_id != actor.id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Only the mentor owner can update pricing",
            )
        if payload.hourly_rate_paise is not None:
            mentor.hourly_rate_paise = payload.hourly_rate_paise
        if payload.daily_rate_paise is not None:
            mentor.daily_rate_paise = payload.daily_rate_paise
        if payload.default_duration_label is not None:
            mentor.default_duration_label = payload.default_duration_label
        if payload.availability_label is not None:
            mentor.availability_label = payload.availability_label
        await self.session.commit()
        await self.session.refresh(mentor)
        return _to_mentor_response(mentor)

    async def verify_mentor(
        self, mentor_id: uuid.UUID, payload: MentorVerifyRequest
    ) -> MentorProfileResponse:
        mentor = await self.session.get(MentorProfile, mentor_id)
        if mentor is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Mentor not found")
        mentor.is_verified = payload.is_verified
        mentor.verified_at = utc_now() if payload.is_verified else None
        if payload.is_featured_famous is not None:
            mentor.is_featured_famous = payload.is_featured_famous
        await self.session.commit()
        await self.session.refresh(mentor)
        return _to_mentor_response(mentor)

    async def create_slots(
        self, actor: User, items: list[MentorSlotCreateItem]
    ) -> list[MentorSlotResponse]:
        mentor = (
            await self.session.execute(
                select(MentorProfile).where(MentorProfile.user_id == actor.id)
            )
        ).scalar_one_or_none()
        if mentor is None:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND, detail="Mentor profile not found for user"
            )
        created: list[MentorAvailabilitySlot] = []
        for item in items:
            slot = MentorAvailabilitySlot(
                mentor_profile_id=mentor.id,
                slot_date=item.slot_date,
                start_time=item.start_time,
                end_time=item.end_time,
                slot_type=item.slot_type,
                status=SlotStatus.OPEN,
            )
            self.session.add(slot)
            created.append(slot)
        await self.session.commit()
        for slot in created:
            await self.session.refresh(slot)
        return [MentorSlotResponse.model_validate(s) for s in created]

    async def list_slots(
        self, mentor_id: uuid.UUID, slot_date: date, slot_type: SlotType = SlotType.HOURLY
    ) -> list[MentorSlotResponse]:
        stmt = (
            select(MentorAvailabilitySlot)
            .where(
                MentorAvailabilitySlot.mentor_profile_id == mentor_id,
                MentorAvailabilitySlot.slot_date == slot_date,
                MentorAvailabilitySlot.slot_type == slot_type,
            )
            .order_by(MentorAvailabilitySlot.start_time.asc())
        )
        rows = list((await self.session.execute(stmt)).scalars().all())
        return [MentorSlotResponse.model_validate(s) for s in rows]

    async def _build_booking_response(self, booking: MentorBooking) -> MentorBookingResponse:
        mentor = await self.session.get(MentorProfile, booking.mentor_profile_id)
        slot = await self.session.get(MentorAvailabilitySlot, booking.slot_id)
        return MentorBookingResponse(
            id=booking.id,
            mentor_profile_id=booking.mentor_profile_id,
            mentor_display_name=mentor.display_name if mentor else "Mentor",
            mentor_role=mentor.company_role if mentor else "Mentor",
            mentee_user_id=booking.mentee_user_id,
            slot_id=booking.slot_id,
            slot_date=slot.slot_date if slot else date.today(),
            start_time=slot.start_time if slot else "10:00 AM",
            end_time=slot.end_time if slot else "11:00 AM",
            booking_type=booking.booking_type,
            topic=booking.topic,
            notes=booking.notes,
            amount_paise=booking.amount_paise,
            platform_fee_percent=booking.platform_fee_percent,
            platform_fee_paise=booking.platform_fee_paise,
            mentor_payout_paise=booking.mentor_payout_paise,
            currency=booking.currency,
            razorpay_order_id=booking.razorpay_order_id,
            razorpay_payment_id=booking.razorpay_payment_id,
            status=booking.status,
            remind_one_hour_before=booking.remind_one_hour_before,
            calendar_status=booking.calendar_status,
            meet_status=booking.meet_status,
            notion_status=booking.notion_status,
            google_event_id=booking.google_event_id,
            meet_link=booking.meet_link,
            notion_page_id=booking.notion_page_id,
            notion_page_url=booking.notion_page_url,
            is_preview_links=booking.is_preview_links,
            refund_status=booking.refund_status,
            refund_amount_paise=booking.refund_amount_paise,
            created_at=booking.created_at,
        )

    async def create_booking(
        self,
        mentee: User,
        payload: MentorBookingCreateRequest,
        idempotency_key: str,
    ) -> MentorBookingResponse:
        # 1. Idempotency check
        existing = (
            await self.session.execute(
                select(MentorBooking).where(MentorBooking.idempotency_key == idempotency_key)
            )
        ).scalar_one_or_none()
        if existing is not None:
            return await self._build_booking_response(existing)

        settings = get_settings()
        # 2. Pilot daily safety cap to protect free-tier quotas
        day_start = utc_now().replace(hour=0, minute=0, second=0, microsecond=0)
        todays_count = (
            await self.session.execute(
                select(func.count(MentorBooking.id)).where(
                    MentorBooking.mentee_user_id == mentee.id,
                    MentorBooking.created_at >= day_start,
                    MentorBooking.status != MentorBookingStatus.CANCELLED,
                )
            )
        ).scalar_one()
        if todays_count >= settings.pilot_max_bookings_per_user_day:
            limit = settings.pilot_max_bookings_per_user_day
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail=f"Pilot daily booking limit ({limit}) reached",
            )

        mentor = await self.session.get(MentorProfile, payload.mentor_profile_id)
        if mentor is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Mentor not found")

        slot = await self.session.get(MentorAvailabilitySlot, payload.slot_id)
        if slot is None or slot.mentor_profile_id != mentor.id:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Slot not found")
        if slot.status != SlotStatus.OPEN:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Selected slot is no longer available",
            )

        amount_paise = (
            mentor.daily_rate_paise
            if payload.booking_type == SlotType.FULL_DAY
            else mentor.hourly_rate_paise
        )
        if amount_paise is None:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Selected booking type is not priced for this mentor",
            )

        fee_pct = _commission_percent_for_mentor(mentor)
        fee_paise = (amount_paise * fee_pct) // 100
        payout_paise = amount_paise - fee_paise

        # Atomically hold the slot
        slot.status = SlotStatus.HELD
        order_id = f"order_mentor_{uuid.uuid4().hex[:14]}"
        booking = MentorBooking(
            mentor_profile_id=mentor.id,
            mentee_user_id=mentee.id,
            slot_id=slot.id,
            booking_type=payload.booking_type,
            topic=payload.topic,
            notes=payload.notes,
            amount_paise=amount_paise,
            platform_fee_percent=fee_pct,
            platform_fee_paise=fee_paise,
            mentor_payout_paise=payout_paise,
            currency="INR",
            idempotency_key=idempotency_key,
            razorpay_order_id=order_id,
            status=MentorBookingStatus.PENDING_PAYMENT,
            remind_one_hour_before=payload.remind_one_hour_before,
            calendar_status=SyncJobStatus.PENDING,
            meet_status=SyncJobStatus.PENDING,
            notion_status=SyncJobStatus.PENDING,
            is_preview_links=not settings.google_oauth_configured,
        )
        self.session.add(booking)
        await self.session.commit()
        await self.session.refresh(booking)
        return await self._build_booking_response(booking)

    async def verify_booking_payment(
        self, booking_id: uuid.UUID, actor: User, payload: MentorBookingVerifyRequest
    ) -> MentorBookingResponse:
        booking = await self.session.get(MentorBooking, booking_id)
        if booking is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found")
        if booking.mentee_user_id != actor.id:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not booking owner")

        settings = get_settings()
        if (
            settings.razorpay_key_secret
            and payload.razorpay_order_id
            and payload.razorpay_payment_id
            and payload.razorpay_signature
        ):
            digest = hmac.new(
                settings.razorpay_key_secret.encode("utf-8"),
                f"{payload.razorpay_order_id}|{payload.razorpay_payment_id}".encode(),
                hashlib.sha256,
            ).hexdigest()
            if not hmac.compare_digest(digest, payload.razorpay_signature):
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail="Invalid payment signature",
                )

        slot = await self.session.get(MentorAvailabilitySlot, booking.slot_id)
        if slot is not None:
            slot.status = SlotStatus.BOOKED

        # Payment confirmation is decoupled from third-party integrations
        booking.status = MentorBookingStatus.CONFIRMED
        booking.razorpay_payment_id = (
            payload.razorpay_payment_id or f"pay_preview_{uuid.uuid4().hex[:12]}"
        )

        short = booking.id.hex[:8]
        if not settings.google_oauth_configured:
            booking.calendar_status = SyncJobStatus.SYNCED
            booking.meet_status = SyncJobStatus.READY
            booking.google_event_id = f"gcal_preview_{short}"
            booking.meet_link = f"https://meet.google.com/preview-{short}"
            booking.is_preview_links = True
        else:
            booking.calendar_status = SyncJobStatus.PENDING
            booking.meet_status = SyncJobStatus.PENDING
            booking.is_preview_links = False

        if not settings.notion_oauth_configured:
            booking.notion_status = SyncJobStatus.SYNCED
            booking.notion_page_id = f"notion_preview_{short}"
            booking.notion_page_url = f"https://www.notion.so/preview-session-{short}"
        else:
            booking.notion_status = SyncJobStatus.PENDING

        await self.session.commit()
        await self.session.refresh(booking)
        return await self._build_booking_response(booking)

    async def list_my_bookings(self, user: User) -> list[MentorBookingResponse]:
        stmt = (
            select(MentorBooking)
            .where(MentorBooking.mentee_user_id == user.id)
            .order_by(MentorBooking.created_at.desc())
            .limit(50)
        )
        rows = list((await self.session.execute(stmt)).scalars().all())
        return [await self._build_booking_response(b) for b in rows]

    async def cancel_booking(self, booking_id: uuid.UUID, actor: User) -> MentorBookingResponse:
        booking = await self.session.get(MentorBooking, booking_id)
        if booking is None:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Booking not found")
        if booking.mentee_user_id != actor.id:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not booking owner")
        if booking.status in (MentorBookingStatus.CANCELLED, MentorBookingStatus.REFUNDED):
            return await self._build_booking_response(booking)

        settings = get_settings()
        slot = await self.session.get(MentorAvailabilitySlot, booking.slot_id)
        now = utc_now()
        hours_until = 48.0
        if slot is not None:
            hours_until = (_parse_slot_start_utc(slot) - now).total_seconds() / 3600.0

        booking.cancelled_at = now
        if hours_until >= settings.mentor_cancel_refund_hours:
            booking.status = MentorBookingStatus.REFUNDED
            booking.refund_status = "FULL_REFUND_INITIATED"
            booking.refund_amount_paise = booking.amount_paise
            if slot is not None:
                slot.status = SlotStatus.OPEN
        else:
            booking.status = MentorBookingStatus.CANCELLED
            booking.refund_status = "NO_REFUND_LATE_CANCEL"
            booking.refund_amount_paise = 0

        await self.session.commit()
        await self.session.refresh(booking)
        return await self._build_booking_response(booking)


class IntegrationsService:
    def __init__(self, session: AsyncSession) -> None:
        self.session = session

    def _is_preview_for(self, provider: IntegrationProvider) -> bool:
        settings = get_settings()
        if provider == IntegrationProvider.NOTION:
            return not settings.notion_oauth_configured
        return not settings.google_oauth_configured

    async def list_integrations(self, user: User) -> list[AppIntegrationResponse]:
        rows = list(
            (
                await self.session.execute(
                    select(UserAppIntegration).where(UserAppIntegration.user_id == user.id)
                )
            )
            .scalars()
            .all()
        )
        by_provider = {r.provider: r for r in rows}
        result: list[AppIntegrationResponse] = []
        for provider in (
            IntegrationProvider.GOOGLE_CALENDAR,
            IntegrationProvider.GOOGLE_MEET,
            IntegrationProvider.NOTION,
        ):
            rec = by_provider.get(provider)
            result.append(
                AppIntegrationResponse(
                    provider=provider,
                    status=rec.status if rec else IntegrationStatus.NOT_CONNECTED,
                    account_label=rec.account_label if rec else None,
                    is_preview_mode=self._is_preview_for(provider),
                    last_synced_at=rec.last_synced_at if rec else None,
                )
            )
        return result

    async def connect(
        self, user: User, provider: IntegrationProvider, account_label: str | None = None
    ) -> AppIntegrationResponse:
        rec = (
            await self.session.execute(
                select(UserAppIntegration).where(
                    UserAppIntegration.user_id == user.id,
                    UserAppIntegration.provider == provider,
                )
            )
        ).scalar_one_or_none()
        preview = self._is_preview_for(provider)
        default_label = (
            "Preview Workspace"
            if provider == IntegrationProvider.NOTION
            else "Preview Google Account"
        )
        label = account_label or default_label
        if rec is None:
            rec = UserAppIntegration(
                user_id=user.id,
                provider=provider,
                status=IntegrationStatus.CONNECTED,
                account_label=label,
                is_preview_mode=preview,
                last_synced_at=utc_now(),
            )
            self.session.add(rec)
        else:
            rec.status = IntegrationStatus.CONNECTED
            rec.account_label = label
            rec.is_preview_mode = preview
            rec.last_synced_at = utc_now()
        await self.session.commit()
        await self.session.refresh(rec)
        return AppIntegrationResponse(
            provider=rec.provider,
            status=rec.status,
            account_label=rec.account_label,
            is_preview_mode=rec.is_preview_mode,
            last_synced_at=rec.last_synced_at,
        )

    async def sync(self, user: User, provider: IntegrationProvider) -> AppIntegrationResponse:
        rec = (
            await self.session.execute(
                select(UserAppIntegration).where(
                    UserAppIntegration.user_id == user.id,
                    UserAppIntegration.provider == provider,
                )
            )
        ).scalar_one_or_none()
        if rec is None or rec.status != IntegrationStatus.CONNECTED:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Integration is not connected",
            )
        rec.last_synced_at = utc_now()
        await self.session.commit()
        await self.session.refresh(rec)
        return AppIntegrationResponse(
            provider=rec.provider,
            status=rec.status,
            account_label=rec.account_label,
            is_preview_mode=rec.is_preview_mode,
            last_synced_at=rec.last_synced_at,
        )

    async def disconnect(self, user: User, provider: IntegrationProvider) -> AppIntegrationResponse:
        rec = (
            await self.session.execute(
                select(UserAppIntegration).where(
                    UserAppIntegration.user_id == user.id,
                    UserAppIntegration.provider == provider,
                )
            )
        ).scalar_one_or_none()
        if rec is not None:
            rec.status = IntegrationStatus.NOT_CONNECTED
            rec.encrypted_token_ref = None
            await self.session.commit()
            await self.session.refresh(rec)
            return AppIntegrationResponse(
                provider=rec.provider,
                status=rec.status,
                account_label=None,
                is_preview_mode=self._is_preview_for(provider),
                last_synced_at=rec.last_synced_at,
            )
        return AppIntegrationResponse(
            provider=provider,
            status=IntegrationStatus.NOT_CONNECTED,
            account_label=None,
            is_preview_mode=self._is_preview_for(provider),
            last_synced_at=None,
        )
