"""Shared API response schemas."""

from typing import Literal

from pydantic import BaseModel


class HealthResponse(BaseModel):
    """Standard liveness response payload."""

    status: Literal["ok"]
    service: str
    environment: str
    version: str


class ReadinessResponse(BaseModel):
    """Readiness probe payload."""

    status: Literal["ready", "not_ready"]
    service: str
    environment: str
    database: Literal["ok", "skipped", "unavailable"]
