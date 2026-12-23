"""Health and WebSocket heartbeat/broadcast tests for SprintX Realtime Service."""

from fastapi.testclient import TestClient

from app.main import app


def test_realtime_health() -> None:
    client = TestClient(app)
    response = client.get("/health")
    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "ok"
    assert body["service"] == "sprintx-realtime"


def test_websocket_ping_pong_and_broadcast() -> None:
    client = TestClient(app)
    with (
        client.websocket_connect("/ws/chat/conv-1") as ws_a,
        client.websocket_connect("/ws/chat/conv-1") as ws_b,
    ):
        ws_a.send_json({"type": "ping"})
        assert ws_a.receive_json() == {"type": "pong"}

        ws_a.send_json({"client_message_id": "cm-99", "body": "hello sprintx"})
        msg_a = ws_a.receive_json()
        msg_b = ws_b.receive_json()
        assert msg_a["body"] == "hello sprintx"
        assert msg_b["client_message_id"] == "cm-99"
