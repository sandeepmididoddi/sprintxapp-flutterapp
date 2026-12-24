"""Phase 5 REST API routes for Communities, Jobs, Mentorship, and Hubs."""

import uuid

from fastapi import APIRouter, Query, status

from app.auth.dependencies import CurrentUserDep, DbSessionDep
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
    MentorshipRespondRequest,
    MentorshipResponse,
)
from app.services.ecosystem import EcosystemService

router = APIRouter(tags=["ecosystem"])


@router.post("/communities", response_model=CommunityResponse, status_code=status.HTTP_201_CREATED)
async def create_community(
    payload: CommunityCreateRequest, owner: CurrentUserDep, session: DbSessionDep
) -> CommunityResponse:
    return await EcosystemService(session).create_community(owner, payload)


@router.get("/communities", response_model=list[CommunityResponse])
async def list_communities(
    _: CurrentUserDep, session: DbSessionDep, limit: int = Query(default=30, ge=1, le=50)
) -> list[CommunityResponse]:
    return await EcosystemService(session).list_communities(limit=limit)


@router.post(
    "/communities/{community_id}/join",
    response_model=CommunityMembershipResponse,
)
async def join_community(
    community_id: uuid.UUID, user: CurrentUserDep, session: DbSessionDep
) -> CommunityMembershipResponse:
    return await EcosystemService(session).request_join_community(community_id, user)


@router.post(
    "/communities/{community_id}/members/{member_user_id}/approve",
    response_model=CommunityMembershipResponse,
)
async def approve_community_member(
    community_id: uuid.UUID,
    member_user_id: uuid.UUID,
    actor: CurrentUserDep,
    session: DbSessionDep,
) -> CommunityMembershipResponse:
    return await EcosystemService(session).approve_community_member(
        community_id, member_user_id, actor
    )


@router.post("/jobs", response_model=JobResponse, status_code=status.HTTP_201_CREATED)
async def create_job(
    payload: JobCreateRequest, poster: CurrentUserDep, session: DbSessionDep
) -> JobResponse:
    return await EcosystemService(session).create_job(poster, payload)


@router.get("/jobs", response_model=list[JobResponse])
async def list_jobs(
    _: CurrentUserDep, session: DbSessionDep, limit: int = Query(default=30, ge=1, le=50)
) -> list[JobResponse]:
    return await EcosystemService(session).list_jobs(limit=limit)


@router.post(
    "/jobs/{job_id}/apply",
    response_model=JobApplicationResponse,
    status_code=status.HTTP_201_CREATED,
)
async def apply_to_job(
    job_id: uuid.UUID,
    payload: JobApplyRequest,
    applicant: CurrentUserDep,
    session: DbSessionDep,
) -> JobApplicationResponse:
    return await EcosystemService(session).apply_to_job(job_id, applicant, payload)


@router.post(
    "/mentorship/requests",
    response_model=MentorshipResponse,
    status_code=status.HTTP_201_CREATED,
)
async def create_mentorship_request(
    payload: MentorshipCreateRequest, mentee: CurrentUserDep, session: DbSessionDep
) -> MentorshipResponse:
    return await EcosystemService(session).create_mentorship_request(mentee, payload)


@router.get("/mentorship/requests", response_model=list[MentorshipResponse])
async def list_mentorship_requests(
    user: CurrentUserDep, session: DbSessionDep
) -> list[MentorshipResponse]:
    return await EcosystemService(session).list_mentorship_requests(user)


@router.post(
    "/mentorship/requests/{request_id}/respond",
    response_model=MentorshipResponse,
)
async def respond_mentorship_request(
    request_id: uuid.UUID,
    payload: MentorshipRespondRequest,
    actor: CurrentUserDep,
    session: DbSessionDep,
) -> MentorshipResponse:
    return await EcosystemService(session).respond_mentorship_request(
        request_id, actor, payload.status
    )


@router.post("/hubs", response_model=HubResponse, status_code=status.HTTP_201_CREATED)
async def create_hub(
    payload: HubCreateRequest, _: CurrentUserDep, session: DbSessionDep
) -> HubResponse:
    return await EcosystemService(session).create_hub(payload)


@router.get("/hubs", response_model=list[HubResponse])
async def list_hubs(
    _: CurrentUserDep, session: DbSessionDep, limit: int = Query(default=30, ge=1, le=50)
) -> list[HubResponse]:
    return await EcosystemService(session).list_hubs(limit=limit)
