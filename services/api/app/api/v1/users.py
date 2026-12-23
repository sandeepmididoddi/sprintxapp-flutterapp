"""Phase 2 current-user, onboarding, profile, and RBAC-guarded admin endpoints."""

from typing import Annotated

from fastapi import APIRouter, Depends, Query

from app.auth.dependencies import CurrentUserDep, DbSessionDep, require_roles
from app.models.identity import User
from app.schemas.identity import (
    AdminUserSummary,
    DeleteAccountResponse,
    OnboardingCompleteRequest,
    ProfileUpdateRequest,
    UserResponse,
)
from app.services.identity import IdentityService, serialize_user

router = APIRouter(tags=["users", "onboarding"])
AdminUserDep = Annotated[User, Depends(require_roles("admin", "moderator"))]


@router.get("/me", response_model=UserResponse, summary="Get current user")
async def get_me(user: CurrentUserDep) -> UserResponse:
    return serialize_user(user)


@router.post("/onboarding/complete", response_model=UserResponse, summary="Complete onboarding")
async def complete_onboarding(
    payload: OnboardingCompleteRequest,
    user: CurrentUserDep,
    session: DbSessionDep,
) -> UserResponse:
    return await IdentityService(session).complete_onboarding(user, payload)


@router.patch("/me/profile", response_model=UserResponse, summary="Update current user profile")
async def update_my_profile(
    payload: ProfileUpdateRequest,
    user: CurrentUserDep,
    session: DbSessionDep,
) -> UserResponse:
    return await IdentityService(session).update_profile(user, payload)


@router.delete("/me", response_model=DeleteAccountResponse, summary="Soft-delete current account")
async def delete_my_account(
    user: CurrentUserDep,
    session: DbSessionDep,
) -> DeleteAccountResponse:
    deleted_id = await IdentityService(session).soft_delete_user(user)
    return DeleteAccountResponse(status="deleted", user_id=deleted_id)


@router.get(
    "/admin/users",
    response_model=list[AdminUserSummary],
    tags=["admin"],
    summary="List users (admin/moderator only)",
)
async def list_users_for_admin(
    _: AdminUserDep,
    session: DbSessionDep,
    limit: int = Query(default=50, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
) -> list[AdminUserSummary]:
    return await IdentityService(session).list_admin_users(limit=limit, offset=offset)
