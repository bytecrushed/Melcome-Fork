from fastapi import APIRouter, WebSocket, WebSocketDisconnect, Depends, Query
from core.websocket_manager import manager
from services.redis_pubsub import publish_admin_notification
from database import get_db
from jose import jwt, JWTError
from sqlalchemy.orm import Session
import models
from core.auth import SECRET_KEY, ALGORITHM

router = APIRouter(
    prefix="/ws",  # This prefix will be added to all routes in this router
    tags=["ws"],   # This groups all these routes under "users" in the docs
)



@router.websocket("/admin/{admin_id}")
async def admin_websocket(
    websocket: WebSocket,
    admin_id: str,
    token: str = Query(...),
    db: Session = Depends(get_db)
):
    # Auth BEFORE accept
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        user_id: str = payload.get("sub")
        if user_id is None:
            await websocket.close(code=4001)
            return
        user = db.query(models.User).filter(models.User.id == int(user_id)).first()
        if not user or user.role != "admin":
            await websocket.close(code=4003)
            return
        if str(user.id) != str(admin_id):
            await websocket.close(code=4003)
            return
    except JWTError:
        await websocket.close(code=4001)
        return

    await websocket.accept()          # ← accept only after auth passes
    await manager.connect(admin_id, websocket)
    try:
        while True:
            await websocket.receive_text()
    except WebSocketDisconnect:
        manager.disconnect(admin_id, websocket)



@router.post("/test-notification/{admin_id}")
async def test_notification(
    admin_id: int
):

    notification_data = {
        "admin_id": admin_id,
        "type": "test_notification",
        "title": "Test Notification",
        "body": "WebSocket notification working successfully",
        "message": "Hello Admin"
    }


    # PUBLISH TO REDIS
    send = await publish_admin_notification(
        notification_data
    )

    if send:
        print('Notification published to Redis successfully')


    return {
        "success": True,
        "message": "Notification sent"
    }




