"""Aggregated router for /api/v1/."""

from fastapi import APIRouter

from app.api.v1.admin import router as admin_router
from app.api.v1.admin_ops import router as admin_ops_router
from app.api.v1.auth import router as auth_router
from app.api.v1.comm import router as comm_router
from app.api.v1.ecosystem import router as ecosystem_router
from app.api.v1.events import router as events_router
from app.api.v1.health import router as health_router
from app.api.v1.integrations import router as integrations_router
from app.api.v1.memberships import router as memberships_router
from app.api.v1.mentor_applications import router as mentor_applications_router
from app.api.v1.mentors import router as mentors_router
from app.api.v1.payment_methods import router as payment_methods_router
from app.api.v1.payments import router as payments_router
from app.api.v1.social import router as social_router
from app.api.v1.tracking_sync import router as tracking_sync_router
from app.api.v1.users import router as users_router

api_v1_router = APIRouter()
api_v1_router.include_router(health_router)
api_v1_router.include_router(auth_router)
api_v1_router.include_router(users_router)
api_v1_router.include_router(social_router)
api_v1_router.include_router(comm_router)
api_v1_router.include_router(ecosystem_router)
api_v1_router.include_router(events_router)
api_v1_router.include_router(tracking_sync_router)
api_v1_router.include_router(mentor_applications_router)
api_v1_router.include_router(mentors_router)
api_v1_router.include_router(memberships_router)
api_v1_router.include_router(payment_methods_router)
api_v1_router.include_router(payments_router)
api_v1_router.include_router(integrations_router)
api_v1_router.include_router(admin_router)
api_v1_router.include_router(admin_ops_router)
