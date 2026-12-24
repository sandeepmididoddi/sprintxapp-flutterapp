from fastapi.testclient import TestClient

from app.core.privacy import rate_limiter, redact_pii
from app.main import create_app


def _client() -> TestClient:
    rate_limiter.reset()
    return TestClient(create_app())


def test_health_endpoints() -> None:
    client = _client()
    live = client.get("/api/v1/health/live")
    assert live.status_code == 200
    assert live.json()["status"] == "ok"

    ready = client.get("/api/v1/health/ready")
    assert ready.status_code == 200
    assert ready.json()["db_access"] == "disabled_by_architecture"


def test_pii_redaction_strips_email_phone_and_tokens() -> None:
    cleaned, count = redact_pii(
        "Email founder@sprintx.in or call +91 9876543210 with Bearer abc.def.ghi token"
    )
    assert "founder@sprintx.in" not in cleaned
    assert "9876543210" not in cleaned
    assert "abc.def.ghi" not in cleaned
    assert count == 3


def test_pitch_draft_redacts_pii_and_returns_fallback() -> None:
    client = _client()
    resp = client.post(
        "/api/v1/ai/pitch-draft",
        json={
            "startup_name": "GreenCharge",
            "problem": "EV fleets lose hours charging; reach founder@greencharge.in",
            "solution": "3-minute modular battery swapping",
            "stage": "SEED",
        },
        headers={"X-Caller-Id": "test-user-1"},
    )
    assert resp.status_code == 200
    body = resp.json()
    assert body["provider"] == "local_fallback"
    assert body["pii_redacted_count"] >= 1
    assert "founder@greencharge.in" not in body["pitch_blurb"]


def test_mcp_scope_and_confirmation_guard() -> None:
    client = _client()
    tools = client.get("/api/v1/ai/mcp/tools")
    assert tools.status_code == 200
    names = {item["name"] for item in tools.json()["tools"]}
    assert {"discover_startups", "summarize_event", "draft_sprint_pitch"} == names

    # Missing scope -> 403
    forbidden = client.post(
        "/api/v1/ai/mcp/invoke",
        json={
            "tool_name": "draft_sprint_pitch",
            "scopes": ["read:startups"],
            "arguments": {
                "startup_name": "Quantum.ai",
                "problem": "High edge latency for robotics",
                "solution": "Compact quantized inference runtime",
            },
        },
    )
    assert forbidden.status_code == 403

    # Scope granted but unconfirmed -> confirmation_required
    unconfirmed = client.post(
        "/api/v1/ai/mcp/invoke",
        json={
            "tool_name": "draft_sprint_pitch",
            "scopes": ["write:drafts"],
            "confirmed": False,
            "arguments": {
                "startup_name": "Quantum.ai",
                "problem": "High edge latency for robotics",
                "solution": "Compact quantized inference runtime",
            },
        },
    )
    assert unconfirmed.status_code == 200
    assert unconfirmed.json()["status"] == "confirmation_required"

    # Confirmed -> succeeds
    ok = client.post(
        "/api/v1/ai/mcp/invoke",
        json={
            "tool_name": "draft_sprint_pitch",
            "scopes": ["write:drafts"],
            "confirmed": True,
            "arguments": {
                "startup_name": "Quantum.ai",
                "problem": "High edge latency for robotics",
                "solution": "Compact quantized inference runtime",
            },
        },
    )
    assert ok.status_code == 200
    assert ok.json()["status"] == "ok"
    assert "Quantum.ai" in ok.json()["pitch_blurb"]


def test_discover_and_event_summary() -> None:
    client = _client()
    discover = client.post("/api/v1/ai/discover", json={"query": "battery", "stage": "Seed"})
    assert discover.status_code == 200
    assert discover.json()["results"][0]["name"] == "GreenCharge"

    summary = client.post(
        "/api/v1/ai/event-summary",
        json={
            "title": "AI & Robotics Summit",
            "details": "Founders demo autonomous systems and meet seed investors at T-Hub.",
        },
    )
    assert summary.status_code == 200
    assert "AI & Robotics Summit" in summary.json()["summary"]
