"""Real-time WebSocket broadcast hub for instant Admin -> Mobile/Web updates."""

import asyncio
import json
from datetime import UTC, datetime
from typing import Any

from fastapi import WebSocket


class LiveBroadcastHub:
    """In-memory async pub/sub hub for Pilot; swap to Redis Pub/Sub when auto-scaling."""

    def __init__(self) -> None:
        self._connections: set[WebSocket] = set()
        self._lock = asyncio.Lock()

    async def connect(self, ws: WebSocket) -> None:
        await ws.accept()
        async with self._lock:
            self._connections.add(ws)

    async def disconnect(self, ws: WebSocket) -> None:
        async with self._lock:
            self._connections.discard(ws)

    @property
    def client_count(self) -> int:
        return len(self._connections)

    async def broadcast(self, event_type: str, payload: dict[str, Any]) -> int:
        message = json.dumps(
            {
                "type": event_type,
                "payload": payload,
                "timestamp": datetime.now(UTC).isoformat(),
            }
        )
        dead: list[WebSocket] = []
        sent = 0
        async with self._lock:
            targets = list(self._connections)
        for ws in targets:
            try:
                await ws.send_text(message)
                sent += 1
            except Exception:
                dead.append(ws)
        if dead:
            async with self._lock:
                for ws in dead:
                    self._connections.discard(ws)
        return sent


live_hub = LiveBroadcastHub()
