from fastapi import WebSocket
from collections import defaultdict


class ConnectionManager:
    def __init__(self):
        self.active_connections: dict[str, list[WebSocket]] = {}

    async def connect(self, user_id: str, websocket: WebSocket):
        # No accept() here — caller is responsible for that
        uid = str(user_id)
        if uid not in self.active_connections:
            self.active_connections[uid] = []
        self.active_connections[uid].append(websocket)

    def disconnect(self, user_id: str, websocket: WebSocket):
        uid = str(user_id)
        if uid in self.active_connections:
            self.active_connections[uid].discard(websocket) if hasattr(self.active_connections[uid], 'discard') else None
            try:
                self.active_connections[uid].remove(websocket)
            except ValueError:
                pass
            if not self.active_connections[uid]:
                del self.active_connections[uid]  # ← clean up empty keys

    async def send_personal_message(self, user_id: str, data: dict):
        connections = self.active_connections.get(str(user_id), [])
        for connection in connections:
            await connection.send_json(data)

manager = ConnectionManager()