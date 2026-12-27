"""FastAPI authentication and server-side RBAC dependencies."""

from collections.abc import Callable
from typing import Annotated

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.ext.asyncio import AsyncSession

from app.auth.verifier import TokenVerificationError, TokenVerifier, get_token_verifier
from app.db.session import get_db_session
from app.models.identity import User
from app.schemas.identity import VerifiedIdentity
from app.services.identity import IdentityService

bearer_scheme = HTTPBearer(auto_error=False)
CredentialsDep = Annotated[HTTPAuthorizationCredentials | None, Depends(bearer_scheme)]
VerifierDep = Annotated[TokenVerifier, Depends(get_token_verifier)]
DbSessionDep = Annotated[AsyncSession, Depends(get_db_session)]


async def verify_bearer_identity(
    credentials: CredentialsDep,
    verifier: VerifierDep,
) -> VerifiedIdentity:
    if credentials is None or credentials.scheme.lower() != "bearer" or not credentials.credentials:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Missing bearer authentication token",
        )
    try:
        return await verifier.verify_id_token(credentials.credentials)
    except TokenVerificationError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=str(exc),
        ) from exc


VerifiedIdentityDep = Annotated[VerifiedIdentity, Depends(verify_bearer_identity)]


async def get_current_user(
    verified: VerifiedIdentityDep,
    session: DbSessionDep,
) -> User:
    return await IdentityService(session).get_authenticated_user(verified)


CurrentUserDep = Annotated[User, Depends(get_current_user)]


def require_roles(*allowed_roles: str) -> Callable[..., User]:
    """Dependency enforcing that the authenticated user holds at least one allowed role."""
    allowed = set(allowed_roles)

    def _checker(user: CurrentUserDep) -> User:
        user_roles = {ur.role.name for ur in user.user_roles if ur.role is not None}
        if not user_roles.intersection(allowed):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Insufficient permissions for this resource",
            )
        return user

    return _checker


AdminUserDep = Annotated[User, Depends(require_roles("admin", "ADMIN", "super_admin"))]
