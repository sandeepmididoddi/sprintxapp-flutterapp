from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Settings for the isolated AI & MCP service.

    Note: By architecture rule, this service never receives PostgreSQL or Redis credentials.
    All platform data access goes through authenticated internal APIs.
    """

    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    service_name: str = "sprintx-ai"
    service_version: str = "0.1.0"
    environment: str = "local"
    cors_origins: str = "http://127.0.0.1:8080,http://localhost:8080,http://localhost:3000"

    core_api_base_url: str = "http://127.0.0.1:8000/api/v1"
    gemini_api_key: str = ""
    gemini_model: str = "gemini-2.0-flash"
    request_timeout_seconds: float = 8.0
    rate_limit_per_minute: int = 30

    @property
    def cors_origin_list(self) -> list[str]:
        return [item.strip() for item in self.cors_origins.split(",") if item.strip()]


@lru_cache
def get_settings() -> Settings:
    return Settings()
