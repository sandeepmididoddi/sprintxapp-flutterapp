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

    cors_origins: list[str] = ["http://localhost:3000", "http://localhost:3001"]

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
