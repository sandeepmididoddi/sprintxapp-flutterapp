"""FastAPI application entrypoint for SprintX Core API."""

import logging
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.v1.router import api_v1_router
from app.core.config import get_settings
from app.core.errors import register_exception_handlers
from app.core.logging import configure_logging
from app.db.session import dispose_engine
from app.middleware.request_id import RequestIDMiddleware

logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    """Manage startup and shutdown lifecycle hooks."""
    settings = get_settings()
    configure_logging(
        service_name=settings.service_name,
        environment=settings.environment,
        level=settings.log_level,
    )
    logger.info(
        "Starting %s v%s (%s)",
        settings.service_name,
        settings.version,
        settings.environment,
    )
    yield
    await dispose_engine()
    logger.info("Stopped %s", settings.service_name)


def create_app() -> FastAPI:
    """Create and configure the FastAPI application instance."""
    settings = get_settings()
    app = FastAPI(
        title="SprintX Global Systems API",
        version=settings.version,
        description="Core modular monolith API for SprintX Global Systems (Phase 1 Foundation).",
        lifespan=lifespan,
    )

    app.add_middleware(RequestIDMiddleware)
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origins,
        allow_credentials=True,
        allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
        allow_headers=["Authorization", "Content-Type", "Idempotency-Key", "X-Request-ID"],
    )

    register_exception_handlers(app)
    app.include_router(api_v1_router, prefix=settings.api_prefix)

    @app.get("/", tags=["health"])
    async def root() -> dict[str, object]:
        return {
            "service": settings.service_name,
            "status": "ok",
            "version": settings.version,
            "environment": settings.environment,
            "docs": "/docs",
            "health": f"{settings.api_prefix}/health",
            "events_catalog": f"{settings.api_prefix}/events/catalog",
        }

    return app


app = create_app()
