"""Health and readiness endpoints for SprintX Core API."""

import logging
from typing import Annotated

from fastapi import APIRouter, Depends, Response, status

from app.core.config import Settings, get_settings
from app.db.session import check_database_connection
from app.schemas.common import HealthResponse, ReadinessResponse

logger = logging.getLogger(__name__)
router = APIRouter(tags=["health"])
SettingsDep = Annotated[Settings, Depends(get_settings)]


@router.get("/health", response_model=HealthResponse, summary="Liveness check")
async def liveness(settings: SettingsDep) -> HealthResponse:
    """Return basic service liveness metadata."""
    return HealthResponse(
        status="ok",
        service=settings.service_name,
        environment=settings.environment,
        version=settings.version,
    )


@router.get("/health/ready", response_model=ReadinessResponse, summary="Readiness check")
async def readiness(
    response: Response,
    settings: SettingsDep,
) -> ReadinessResponse:
    """Return readiness state; optionally verifies PostgreSQL connectivity."""
    if not settings.db_check_on_ready:
        return ReadinessResponse(
            status="ready",
            service=settings.service_name,
            environment=settings.environment,
            database="skipped",
        )

    try:
        await check_database_connection()
    except Exception:
        logger.warning("Readiness database check failed")
        response.status_code = status.HTTP_503_SERVICE_UNAVAILABLE
        return ReadinessResponse(
            status="not_ready",
            service=settings.service_name,
            environment=settings.environment,
            database="unavailable",
        )

    return ReadinessResponse(
        status="ready",
        service=settings.service_name,
        environment=settings.environment,
        database="ok",
    )
