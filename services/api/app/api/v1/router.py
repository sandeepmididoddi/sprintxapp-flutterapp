"""Aggregated router for /api/v1/."""

from fastapi import APIRouter

from app.api.v1.auth import router as auth_router
from app.api.v1.comm import router as comm_router
from app.api.v1.ecosystem import router as ecosystem_router
from app.api.v1.events import router as events_router
from app.api.v1.health import router as health_router
from app.api.v1.social import router as social_router
from app.api.v1.users import router as users_router

api_v1_router = APIRouter()
api_v1_router.include_router(health_router)
api_v1_router.include_router(auth_router)
api_v1_router.include_router(users_router)
api_v1_router.include_router(social_router)
api_v1_router.include_router(comm_router)
api_v1_router.include_router(ecosystem_router)
api_v1_router.include_router(events_router)
