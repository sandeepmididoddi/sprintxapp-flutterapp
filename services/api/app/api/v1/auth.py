"""Phase 2 authentication endpoints."""

from fastapi import APIRouter

from app.auth.dependencies import DbSessionDep, VerifiedIdentityDep
from app.schemas.identity import AuthSessionResponse
from app.services.identity import IdentityService

router = APIRouter(prefix="/auth", tags=["auth"])


@router.post(
    "/session",
    response_model=AuthSessionResponse,
    summary="Create or resolve user session",
)
async def create_or_resolve_session(
    verified: VerifiedIdentityDep,
    session: DbSessionDep,
) -> AuthSessionResponse:
    """Verify Firebase ID token and map it to an internal SprintX user UUID."""
    return await IdentityService(session).resolve_or_create_session(verified)
