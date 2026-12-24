"""Business logic for Phase 5 Communities, Jobs, Mentorship, and Hubs."""

import uuid

from fastapi import HTTPException, status
from sqlalchemy import or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.ecosystem import (
    Community,
    CommunityMember,
    Hub,
    Job,
    JobApplication,
    MembershipStatus,
    MentorshipRequest,
    RequestStatus,
)
from app.models.identity import User
from app.schemas.ecosystem import (
    CommunityCreateRequest,
    CommunityMembershipResponse,
    CommunityResponse,
    HubCreateRequest,
    HubResponse,
    JobApplicationResponse,
    JobApplyRequest,
    JobCreateRequest,
    JobResponse,
    MentorshipCreateRequest,
    MentorshipResponse,
)


class EcosystemService:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def create_community(
        self, owner: User, payload: CommunityCreateRequest
    ) -> CommunityResponse:
        exists = (
            await self._session.execute(
                select(Community.id).where(Community.slug == payload.slug)
            )
        ).scalar_one_or_none()
        if exists is not None:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT, detail="Community slug already exists"
            )
        comm = Community(owner_user_id=owner.id, members_count=1, **payload.model_dump())
        self._session.add(comm)
        await self._session.flush()
        self._session.add(
            CommunityMember(
                community_id=comm.id,
                user_id=owner.id,
                role="owner",
                status=MembershipStatus.ACTIVE,
            )
        )
        await self._session.commit()
        return CommunityResponse.model_validate(comm)

    async def list_communities(self, limit: int = 30) -> list[CommunityResponse]:
        rows = (
            await self._session.execute(
                select(Community).order_by(Community.created_at.desc()).limit(min(limit, 50))
            )
        ).scalars()
        return [CommunityResponse.model_validate(c) for c in rows]

    async def request_join_community(
        self, community_id: uuid.UUID, user: User
    ) -> CommunityMembershipResponse:
        if await self._session.get(Community, community_id) is None:
            raise HTTPException(status_code=404, detail="Community not found")
        existing = (
            await self._session.execute(
                select(CommunityMember).where(
                    CommunityMember.community_id == community_id,
                    CommunityMember.user_id == user.id,
                )
            )
        ).scalar_one_or_none()
        if existing is not None:
            return CommunityMembershipResponse(
                community_id=community_id, user_id=user.id, status=existing.status
            )
        self._session.add(
            CommunityMember(
                community_id=community_id,
                user_id=user.id,
                role="member",
                status=MembershipStatus.PENDING,
            )
        )
        await self._session.commit()
        return CommunityMembershipResponse(
            community_id=community_id, user_id=user.id, status=MembershipStatus.PENDING
        )

    async def approve_community_member(
        self, community_id: uuid.UUID, member_user_id: uuid.UUID, actor: User
    ) -> CommunityMembershipResponse:
        comm = await self._session.get(Community, community_id)
        if comm is None:
            raise HTTPException(status_code=404, detail="Community not found")
        if comm.owner_user_id != actor.id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Only the community owner can approve join requests",
            )
        member = (
            await self._session.execute(
                select(CommunityMember).where(
                    CommunityMember.community_id == community_id,
                    CommunityMember.user_id == member_user_id,
                )
            )
        ).scalar_one_or_none()
        if member is None:
            raise HTTPException(status_code=404, detail="Membership request not found")
        if member.status != MembershipStatus.ACTIVE:
            member.status = MembershipStatus.ACTIVE
            comm.members_count += 1
            await self._session.commit()
        return CommunityMembershipResponse(
            community_id=community_id, user_id=member_user_id, status=member.status
        )

    async def create_job(self, poster: User, payload: JobCreateRequest) -> JobResponse:
        job = Job(poster_user_id=poster.id, **payload.model_dump())
        self._session.add(job)
        await self._session.commit()
        return JobResponse.model_validate(job)

    async def list_jobs(self, limit: int = 30) -> list[JobResponse]:
        rows = (
            await self._session.execute(
                select(Job)
                .where(Job.is_active.is_(True))
                .order_by(Job.created_at.desc())
                .limit(min(limit, 50))
            )
        ).scalars()
        return [JobResponse.model_validate(j) for j in rows]

    async def apply_to_job(
        self, job_id: uuid.UUID, applicant: User, payload: JobApplyRequest
    ) -> JobApplicationResponse:
        if await self._session.get(Job, job_id) is None:
            raise HTTPException(status_code=404, detail="Job not found")
        existing = (
            await self._session.execute(
                select(JobApplication).where(
                    JobApplication.job_id == job_id,
                    JobApplication.applicant_user_id == applicant.id,
                )
            )
        ).scalar_one_or_none()
        if existing is not None:
            return JobApplicationResponse.model_validate(existing)
        app_row = JobApplication(
            job_id=job_id, applicant_user_id=applicant.id, note=payload.note
        )
        self._session.add(app_row)
        await self._session.commit()
        return JobApplicationResponse.model_validate(app_row)

    async def create_mentorship_request(
        self, mentee: User, payload: MentorshipCreateRequest
    ) -> MentorshipResponse:
        if payload.mentor_user_id == mentee.id:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                detail="Cannot request mentorship from yourself",
            )
        if await self._session.get(User, payload.mentor_user_id) is None:
            raise HTTPException(status_code=404, detail="Mentor not found")
        row = MentorshipRequest(mentee_user_id=mentee.id, **payload.model_dump())
        self._session.add(row)
        await self._session.commit()
        return MentorshipResponse.model_validate(row)

    async def list_mentorship_requests(self, user: User) -> list[MentorshipResponse]:
        rows = (
            await self._session.execute(
                select(MentorshipRequest)
                .where(
                    or_(
                        MentorshipRequest.mentee_user_id == user.id,
                        MentorshipRequest.mentor_user_id == user.id,
                    )
                )
                .order_by(MentorshipRequest.created_at.desc())
            )
        ).scalars()
        return [MentorshipResponse.model_validate(r) for r in rows]

    async def respond_mentorship_request(
        self, request_id: uuid.UUID, actor: User, new_status: RequestStatus
    ) -> MentorshipResponse:
        if new_status == RequestStatus.PENDING:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                detail="Status must be ACCEPTED or DECLINED",
            )
        row = await self._session.get(MentorshipRequest, request_id)
        if row is None:
            raise HTTPException(status_code=404, detail="Mentorship request not found")
        if row.mentor_user_id != actor.id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Only the mentor can respond to this request",
            )
        row.status = new_status
        await self._session.commit()
        return MentorshipResponse.model_validate(row)

    async def create_hub(self, payload: HubCreateRequest) -> HubResponse:
        hub = Hub(**payload.model_dump())
        self._session.add(hub)
        await self._session.commit()
        return HubResponse.model_validate(hub)

    async def list_hubs(self, limit: int = 30) -> list[HubResponse]:
        rows = (
            await self._session.execute(
                select(Hub).order_by(Hub.created_at.desc()).limit(min(limit, 50))
            )
        ).scalars()
        return [HubResponse.model_validate(h) for h in rows]
