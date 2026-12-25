"""Phase 6B REST API routes for Connected Apps (Google Calendar, Google Meet, Notion)."""

from fastapi import APIRouter

from app.auth.dependencies import CurrentUserDep, DbSessionDep
from app.models.mentors import IntegrationProvider
from app.schemas.mentors import AppIntegrationConnectRequest, AppIntegrationResponse
from app.services.mentors import IntegrationsService

router = APIRouter(prefix="/integrations", tags=["integrations"])


@router.get("", response_model=list[AppIntegrationResponse])
async def list_integrations(
    user: CurrentUserDep, session: DbSessionDep
) -> list[AppIntegrationResponse]:
    return await IntegrationsService(session).list_integrations(user)


@router.post("/{provider}/connect", response_model=AppIntegrationResponse)
async def connect_integration(
    provider: IntegrationProvider,
    payload: AppIntegrationConnectRequest,
    user: CurrentUserDep,
    session: DbSessionDep,
) -> AppIntegrationResponse:
    return await IntegrationsService(session).connect(user, provider, payload.account_label)


@router.post("/{provider}/sync", response_model=AppIntegrationResponse)
async def sync_integration(
    provider: IntegrationProvider,
    user: CurrentUserDep,
    session: DbSessionDep,
) -> AppIntegrationResponse:
    return await IntegrationsService(session).sync(user, provider)


@router.delete("/{provider}", response_model=AppIntegrationResponse)
async def disconnect_integration(
    provider: IntegrationProvider,
    user: CurrentUserDep,
    session: DbSessionDep,
) -> AppIntegrationResponse:
    return await IntegrationsService(session).disconnect(user, provider)
