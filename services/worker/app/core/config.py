"""Environment-driven settings for SprintX Background Worker."""

from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    service_name: str = "sprintx-worker"
    version: str = "0.1.0"
    environment: str = "local"
    log_level: str = "INFO"
    aws_region: str = "ap-south-1"
    sqs_queue_url: str = ""
    worker_poll_interval_seconds: int = 5


@lru_cache
def get_settings() -> Settings:
    return Settings()
