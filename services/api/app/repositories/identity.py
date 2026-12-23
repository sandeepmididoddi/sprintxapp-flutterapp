"""Data-access repository for users, identities, profiles, roles, and audit logs."""

import uuid

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.identity import (
    DEFAULT_ROLE_DESCRIPTIONS,
    AuditLog,
    Role,
    User,
    UserAuthIdentity,
    UserProfile,
    UserRole,
)


class IdentityRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def get_user_by_id(self, user_id: uuid.UUID) -> User | None:
        stmt = (
            select(User)
            .where(User.id == user_id)
            .options(
                selectinload(User.identities),
                selectinload(User.profile),
                selectinload(User.user_roles).selectinload(UserRole.role),
            )
            .execution_options(populate_existing=True)
        )
        result = await self._session.execute(stmt)
        return result.scalar_one_or_none()

    async def get_identity(self, provider: str, provider_uid: str) -> UserAuthIdentity | None:
        stmt = select(UserAuthIdentity).where(
            UserAuthIdentity.provider == provider,
            UserAuthIdentity.provider_uid == provider_uid,
        )
        result = await self._session.execute(stmt)
        return result.scalar_one_or_none()

    async def get_profile_by_username(self, username: str) -> UserProfile | None:
        stmt = select(UserProfile).where(UserProfile.username == username)
        result = await self._session.execute(stmt)
        return result.scalar_one_or_none()

    async def ensure_role(self, name: str) -> Role:
        stmt = select(Role).where(Role.name == name)
        result = await self._session.execute(stmt)
        role = result.scalar_one_or_none()
        if role is None:
            role = Role(
                name=name,
                description=DEFAULT_ROLE_DESCRIPTIONS.get(name, f"SprintX role: {name}"),
            )
            self._session.add(role)
            await self._session.flush()
        return role

    async def ensure_user_role(self, user_id: uuid.UUID, role_name: str) -> None:
        role = await self.ensure_role(role_name)
        stmt = select(UserRole).where(UserRole.user_id == user_id, UserRole.role_id == role.id)
        existing = (await self._session.execute(stmt)).scalar_one_or_none()
        if existing is None:
            self._session.add(UserRole(user_id=user_id, role_id=role.id))
            await self._session.flush()

    async def create_user_with_identity(
        self,
        provider: str,
        provider_uid: str,
        email: str | None,
        email_verified: bool,
        display_name: str | None,
    ) -> User:
        user = User()
        self._session.add(user)
        await self._session.flush()

        identity = UserAuthIdentity(
            user_id=user.id,
            provider=provider,
            provider_uid=provider_uid,
            email=email,
            email_verified=email_verified,
        )
        profile = UserProfile(user_id=user.id, display_name=display_name, interests=[])
        self._session.add_all([identity, profile])
        await self._session.flush()
        await self.ensure_user_role(user.id, "member")
        return user

    async def list_users(self, limit: int = 50, offset: int = 0) -> list[User]:
        stmt = (
            select(User)
            .options(
                selectinload(User.identities),
                selectinload(User.profile),
                selectinload(User.user_roles).selectinload(UserRole.role),
            )
            .order_by(User.created_at.desc())
            .limit(min(limit, 100))
            .offset(max(offset, 0))
        )
        result = await self._session.execute(stmt)
        return list(result.scalars().all())

    def add_audit_log(
        self,
        *,
        actor_user_id: uuid.UUID | None,
        action: str,
        target_type: str,
        target_id: str,
        metadata_json: dict[str, object] | None = None,
        request_id: str | None = None,
    ) -> None:
        self._session.add(
            AuditLog(
                actor_user_id=actor_user_id,
                action=action,
                target_type=target_type,
                target_id=target_id,
                metadata_json=metadata_json or {},
                request_id=request_id,
            )
        )
