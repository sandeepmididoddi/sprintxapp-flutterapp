"""Pluggable Firebase ID token verifier (keeps unit tests fully offline)."""

import logging
from functools import lru_cache
from typing import Protocol

from app.core.config import get_settings
from app.schemas.identity import VerifiedIdentity

logger = logging.getLogger(__name__)


class TokenVerificationError(Exception):
    """Raised when a bearer token is missing, invalid, expired, or verifier is unconfigured."""


class TokenVerifier(Protocol):
    async def verify_id_token(self, token: str) -> VerifiedIdentity: ...


class FirebaseTokenVerifier:
    """Verifies Firebase ID tokens using Firebase Admin SDK."""

    def __init__(
        self,
        project_id: str,
        credentials_path: str = "",
        check_revoked: bool = False,
    ) -> None:
        self._project_id = project_id
        self._credentials_path = credentials_path
        self._check_revoked = check_revoked
        self._app = None

    def _ensure_app(self):
        if self._app is not None:
            return self._app

        if not self._project_id and not self._credentials_path:
            raise TokenVerificationError("Firebase authentication is not configured")

        from pathlib import Path

        import firebase_admin
        from firebase_admin import credentials

        try:
            self._app = firebase_admin.get_app()
        except ValueError:
            if self._credentials_path:
                cred_path = Path(self._credentials_path)
                if not cred_path.exists():
                    raise TokenVerificationError(
                        "Configured Firebase credentials file was not found"
                    ) from None
                cred = credentials.Certificate(str(cred_path))
                options = {"projectId": self._project_id} if self._project_id else None
                self._app = firebase_admin.initialize_app(cred, options=options)
            else:
                self._app = firebase_admin.initialize_app(options={"projectId": self._project_id})
        return self._app

    async def verify_id_token(self, token: str) -> VerifiedIdentity:
        from firebase_admin import auth as fb_auth

        app = self._ensure_app()
        try:
            decoded = fb_auth.verify_id_token(
                token,
                app=app,
                check_revoked=self._check_revoked,
            )
        except Exception as exc:
            logger.warning("Firebase token verification failed: %s", type(exc).__name__)
            raise TokenVerificationError("Invalid or expired authentication token") from exc

        uid = decoded.get("uid")
        if not uid:
            raise TokenVerificationError("Token missing subject UID")

        return VerifiedIdentity(
            provider="firebase",
            provider_uid=str(uid),
            email=decoded.get("email"),
            email_verified=bool(decoded.get("email_verified", False)),
            display_name=decoded.get("name"),
        )


@lru_cache
def get_token_verifier() -> TokenVerifier:
    settings = get_settings()
    return FirebaseTokenVerifier(
        project_id=settings.firebase_project_id,
        credentials_path=settings.firebase_credentials_path,
        check_revoked=settings.firebase_check_revoked,
    )
