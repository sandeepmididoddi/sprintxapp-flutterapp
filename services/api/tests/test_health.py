"""Phase 1 Foundation tests for SprintX Core API."""

from fastapi.testclient import TestClient

from app.main import app


def test_liveness_returns_ok_and_request_id() -> None:
    client = TestClient(app)
    response = client.get("/api/v1/health")

    assert response.status_code == 200
    assert response.headers.get("X-Request-ID")
    body = response.json()
    assert body["status"] == "ok"
    assert body["service"] == "sprintx-api"
    assert body["version"] == "0.1.0"


def test_readiness_skips_db_when_disabled() -> None:
    from app.core.config import Settings, get_settings

    app.dependency_overrides[get_settings] = lambda: Settings(db_check_on_ready=False)
    try:
        client = TestClient(app)
        response = client.get("/api/v1/health/ready")
    finally:
        app.dependency_overrides.pop(get_settings, None)

    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "ready"
    assert body["database"] == "skipped"


def test_unknown_route_uses_standard_error_envelope() -> None:
    client = TestClient(app)
    response = client.get("/api/v1/does-not-exist", headers={"X-Request-ID": "test-req-123"})

    assert response.status_code == 404
    assert response.headers["X-Request-ID"] == "test-req-123"
    body = response.json()
    assert body["error"]["code"] == "HTTP_404"
    assert body["error"]["request_id"] == "test-req-123"
