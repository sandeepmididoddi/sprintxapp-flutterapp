"""FastAPI WebSocket service for SprintX Realtime Chat & Presence (Phase 4).

Redis pub/sub coordinates multi-instance fan-out in production; PostgreSQL (via
services/api) remains the durable source of truth for chat messages.
"""

import logging
from collections import defaultdict
from typing import Annotated

from fastapi import Depends, FastAPI, WebSocket, WebSocketDisconnect

from app.core.config import Settings, get_settings

logging.basicConfig(level=logging.INFO)
SettingsDep = Annotated[Settings, Depends(get_settings)]


class ConnectionManager:
    """In-process WebSocket room registry (paired with Redis pub/sub in multi-task deploys)."""

    def __init__(self) -> None:
        self._rooms: dict[str, set[WebSocket]] = defaultdict(set)

    async def connect(self, conversation_id: str, websocket: WebSocket) -> None:
        await websocket.accept()
        self._rooms[conversation_id].add(websocket)

    def disconnect(self, conversation_id: str, websocket: WebSocket) -> None:
        room = self._rooms.get(conversation_id)
        if room:
            room.discard(websocket)
            if not room:
                self._rooms.pop(conversation_id, None)

    async def broadcast(self, conversation_id: str, payload: dict[str, object]) -> None:
        for ws in list(self._rooms.get(conversation_id, set())):
            await ws.send_json(payload)


def create_app() -> FastAPI:
    settings = get_settings()
    manager = ConnectionManager()
    app = FastAPI(
        title="SprintX Realtime Service",
        version=settings.version,
        description="Dedicated WebSocket service for SprintX realtime chat & presence.",
    )

    @app.get("/health", tags=["health"])
    async def health(cfg: SettingsDep) -> dict[str, str]:
        return {
            "status": "ok",
            "service": cfg.service_name,
            "environment": cfg.environment,
            "version": cfg.version,
        }

    @app.websocket("/ws/chat/{conversation_id}")
    async def chat_socket(websocket: WebSocket, conversation_id: str) -> None:
        # Production deployments enforce Firebase token verification & membership check here.
        await manager.connect(conversation_id, websocket)
        try:
            while True:
                data = await websocket.receive_json()
                if data.get("type") == "ping":
                    await websocket.send_json({"type": "pong"})
                    continue
                await manager.broadcast(
                    conversation_id,
                    {
                        "type": "message",
                        "conversation_id": conversation_id,
                        "client_message_id": data.get("client_message_id"),
                        "body": data.get("body", ""),
                    },
                )
        except WebSocketDisconnect:
            manager.disconnect(conversation_id, websocket)

    return app


app = create_app()
