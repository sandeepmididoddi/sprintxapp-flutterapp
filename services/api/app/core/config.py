"""Environment-driven settings for SprintX Core API."""

from functools import lru_cache

from pydantic import field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Application settings loaded from environment variables."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    service_name: str = "sprintx-api"
    version: str = "0.1.0"
    environment: str = "local"
    log_level: str = "INFO"
    api_prefix: str = "/api/v1"

    database_url: str = (
        "postgresql+asyncpg://sprintx:sprintx_local_dev_only@localhost:5432/sprintx_db"
    )
    database_sync_url: str = (
        "postgresql+psycopg://sprintx:sprintx_local_dev_only@localhost:5432/sprintx_db"
    )
    db_check_on_ready: bool = False

    firebase_project_id: str = ""
    firebase_credentials_path: str = ""
    firebase_check_revoked: bool = False

    razorpay_key_id: str = ""
    razorpay_key_secret: str = ""
    razorpay_webhook_secret: str = ""

    # Phase 6B: Mentors Marketplace & Pilot Free-Tier Controls
    pilot_max_bookings_per_user_day: int = 3
    mentor_commission_top_percent: int = 15
    mentor_commission_standard_percent: int = 10
    mentor_cancel_refund_hours: int = 24

    # Google Calendar / Meet OAuth (empty => interactive preview fallback)
    google_client_id: str = ""
    google_client_secret: str = ""
    google_redirect_uri: str = ""

    # Notion OAuth (empty => interactive preview fallback)
    notion_client_id: str = ""
    notion_client_secret: str = ""
    notion_redirect_uri: str = ""

    # Phase 8: Transactional Email Outbox & Private KYC Storage
    # Set EMAIL_PROVIDER=smtp with SMTP_* credentials in production / staging.
    email_provider: str = "console_outbox"
    email_from: str = "no-reply@sprintx.dev"
    admin_alert_email: str = "admin@sprintxapp.com"
    smtp_host: str = ""
    smtp_port: int = 587
    smtp_user: str = ""
    smtp_pass: str = ""
    kyc_storage_dir: str = "storage/private_kyc"

    # Universal QR verification & 1-hour event reminder settings
    # Override in production with PUBLIC_VERIFY_BASE_URL=https://api.sprintxapp.com
    public_verify_base_url: str = "http://127.0.0.1:8000"
    admin_checkin_passcode: str = "sprintx-admin"

    @property
    def google_oauth_configured(self) -> bool:
        return bool(self.google_client_id and self.google_client_secret)

    @property
    def notion_oauth_configured(self) -> bool:
        return bool(self.notion_client_id and self.notion_client_secret)

    cors_origins: list[str] = [
        "http://localhost:3000",
        "http://localhost:3001",
        "http://localhost:8080",
        "http://127.0.0.1:8080",
        "http://localhost:8081",
        "http://127.0.0.1:8081",
    ]

    @field_validator("cors_origins", mode="before")
    @classmethod
    def parse_cors_origins(cls, value: str | list[str]) -> list[str]:
        if isinstance(value, str):
            return [origin.strip() for origin in value.split(",") if origin.strip()]
        return value


@lru_cache
def get_settings() -> Settings:
    """Return cached settings instance."""
    return Settings()
