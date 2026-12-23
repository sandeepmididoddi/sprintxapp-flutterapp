"""Foundation tests for SprintX Background Worker."""

from app.core.config import Settings


def test_worker_defaults() -> None:
    cfg = Settings()
    assert cfg.service_name == "sprintx-worker"
    assert cfg.aws_region == "ap-south-1"
    assert cfg.worker_poll_interval_seconds > 0
