"""Business logic for authentication, onboarding, profile management, and account lifecycle."""

import uuid
from datetime import UTC, datetime

from fastapi import HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.logging import request_id_ctx
from app.models.identity import FIGMA_PERSONAS, User, UserProfile, UserStatus
from app.repositories.identity import IdentityRepository
from app.schemas.identity import (
    AdminUserSummary,
    AuthSessionResponse,
    OnboardingCompleteRequest,
    ProfileUpdateRequest,
    UserProfileResponse,
    UserResponse,
    VerifiedIdentity,
)

# Personas users may self-declare during onboarding (never admin/moderator/organizer privileges!)
SELF_ASSIGNABLE_PERSONA_ROLE_MAP: dict[str, str] = {
    "Founder": "founder",
    "Investor": "investor",
    "Mentor": "mentor",
    "Venture Capitalist (VC)": "investor",
    "Angel Investor": "investor",
    "Entrepreneur": "founder",
}


def serialize_user(user: User) -> UserResponse:
    primary_identity = user.identities[0] if user.identities else None
    roles = sorted(ur.role.name for ur in user.user_roles if ur.role is not None)
    profile = UserProfileResponse.model_validate(user.profile) if user.profile else None
    return UserResponse(
        id=user.id,
        status=user.status,
        onboarding_completed=user.onboarding_completed,
        email=primary_identity.email if primary_identity else None,
        email_verified=primary_identity.email_verified if primary_identity else False,
        roles=roles,
        profile=profile,
        created_at=user.created_at,
        updated_at=user.updated_at,
    )


def ensure_user_active(user: User) -> None:
    if user.status == UserStatus.SUSPENDED:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Account is suspended",
        )
    if user.status == UserStatus.DELETED:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Account has been deleted",
        )


class IdentityService:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session
        self._repo = IdentityRepository(session)

    async def resolve_or_create_session(self, verified: VerifiedIdentity) -> AuthSessionResponse:
        identity = await self._repo.get_identity(verified.provider, verified.provider_uid)
        is_new = False

        if identity is None:
            user = await self._repo.create_user_with_identity(
                provider=verified.provider,
                provider_uid=verified.provider_uid,
                email=verified.email,
                email_verified=verified.email_verified,
                display_name=verified.display_name,
            )
            self._repo.add_audit_log(
                actor_user_id=user.id,
                action="auth.user_provisioned",
                target_type="user",
                target_id=str(user.id),
                metadata_json={"provider": verified.provider},
                request_id=request_id_ctx.get(),
            )
            is_new = True
            user_id = user.id
        else:
            if verified.email and identity.email != verified.email:
                identity.email = verified.email
            identity.email_verified = verified.email_verified
            user_id = identity.user_id

        await self._session.commit()
        loaded = await self._repo.get_user_by_id(user_id)
        if loaded is None:
            raise HTTPException(status_code=500, detail="Failed to load user record")
        ensure_user_active(loaded)
        return AuthSessionResponse(user=serialize_user(loaded), is_new_user=is_new)

    async def get_authenticated_user(self, verified: VerifiedIdentity) -> User:
        identity = await self._repo.get_identity(verified.provider, verified.provider_uid)
        if identity is None:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="User session not initialized; call POST /api/v1/auth/session first",
            )
        user = await self._repo.get_user_by_id(identity.user_id)
        if user is None:
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User not found")
        ensure_user_active(user)
        return user

    async def complete_onboarding(
        self,
        user: User,
        payload: OnboardingCompleteRequest,
    ) -> UserResponse:
        if payload.primary_persona not in FIGMA_PERSONAS:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                detail=f"Invalid primary_persona. Expected one of: {', '.join(FIGMA_PERSONAS)}",
            )

        existing = await self._repo.get_profile_by_username(payload.username)
        if existing is not None and existing.user_id != user.id:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Username is already taken",
            )

        profile = user.profile
        if profile is None:
            profile = UserProfile(user_id=user.id, interests=[])
            self._session.add(profile)

        profile.first_name = payload.first_name
        profile.last_name = payload.last_name
        profile.display_name = f"{payload.first_name} {payload.last_name}".strip()
        profile.username = payload.username
        profile.date_of_birth = payload.date_of_birth
        profile.phone_number = payload.phone_number
        profile.location = payload.location
        profile.primary_persona = payload.primary_persona
        profile.interests = payload.interests

        mapped_role = SELF_ASSIGNABLE_PERSONA_ROLE_MAP.get(payload.primary_persona)
        if mapped_role:
            await self._repo.ensure_user_role(user.id, mapped_role)

        user.onboarding_completed = True
        self._repo.add_audit_log(
            actor_user_id=user.id,
            action="onboarding.completed",
            target_type="user",
            target_id=str(user.id),
            metadata_json={"primary_persona": payload.primary_persona},
            request_id=request_id_ctx.get(),
        )
        await self._session.commit()
        refreshed = await self._repo.get_user_by_id(user.id)
        assert refreshed is not None
        return serialize_user(refreshed)

    async def update_profile(self, user: User, payload: ProfileUpdateRequest) -> UserResponse:
        updates = payload.model_dump(exclude_unset=True)
        if "username" in updates and updates["username"] is not None:
            existing = await self._repo.get_profile_by_username(updates["username"])
            if existing is not None and existing.user_id != user.id:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="Username is already taken",
                )

        if (
            "primary_persona" in updates
            and updates["primary_persona"] is not None
            and updates["primary_persona"] not in FIGMA_PERSONAS
        ):
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                detail=f"Invalid primary_persona. Expected one of: {', '.join(FIGMA_PERSONAS)}",
            )

        profile = user.profile
        if profile is None:
            profile = UserProfile(user_id=user.id, interests=[])
            self._session.add(profile)

        for field_name, value in updates.items():
            setattr(profile, field_name, value)

        self._repo.add_audit_log(
            actor_user_id=user.id,
            action="profile.updated",
            target_type="user",
            target_id=str(user.id),
            metadata_json={"fields": sorted(updates.keys())},
            request_id=request_id_ctx.get(),
        )
        await self._session.commit()
        refreshed = await self._repo.get_user_by_id(user.id)
        assert refreshed is not None
        return serialize_user(refreshed)

    async def soft_delete_user(self, user: User) -> uuid.UUID:
        user.status = UserStatus.DELETED
        user.deleted_at = datetime.now(UTC)
        self._repo.add_audit_log(
            actor_user_id=user.id,
            action="account.deleted",
            target_type="user",
            target_id=str(user.id),
            metadata_json={},
            request_id=request_id_ctx.get(),
        )
        await self._session.commit()
        return user.id

    async def list_admin_users(self, limit: int = 50, offset: int = 0) -> list[AdminUserSummary]:
        users = await self._repo.list_users(limit=limit, offset=offset)
        return [
            AdminUserSummary(
                id=u.id,
                status=u.status,
                onboarding_completed=u.onboarding_completed,
                email=u.identities[0].email if u.identities else None,
                username=u.profile.username if u.profile else None,
                roles=sorted(ur.role.name for ur in u.user_roles if ur.role is not None),
                created_at=u.created_at,
            )
            for u in users
        ]
