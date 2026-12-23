"""FastAPI bootstrap for SprintX Realtime Service (WebSocket chat arrives in Phase 4)."""

import logging
from typing import Annotated

from fastapi import Depends, FastAPI

from app.core.config import Settings, get_settings

logging.basicConfig(level=logging.INFO)
SettingsDep = Annotated[Settings, Depends(get_settings)]


def create_app() -> FastAPI:
    settings = get_settings()
    app = FastAPI(
        title="SprintX Realtime Service",
        version=settings.version,
        description="Dedicated WebSocket service bootstrap (Phase 1 Foundation).",
    )

    @app.get("/health", tags=["health"])
    async def health(cfg: SettingsDep) -> dict[str, str]:
        return {
            "status": "ok",
            "service": cfg.service_name,
            "environment": cfg.environment,
            "version": cfg.version,
        }

    return app


app = create_app()
