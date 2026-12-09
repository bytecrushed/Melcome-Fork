# notification_tasks.py
from celery_app import celery
from firebase_client import send_fcm_to_token
from celery.utils.log import get_task_logger
from database import SessionLocal
import models
logger = get_task_logger(__name__)


@celery.task(bind=True, name="send_fcm_task")
def send_fcm_task(self, user_ids: list[int], title: str, body: str, data: dict):
    db = SessionLocal()
    try:
        for user_id in user_ids:
            user = db.query(models.User).filter(models.User.id == user_id).first()
            if not user:
                logger.warning("Cannot notify missing user %s", user_id)
                continue

            notification = models.Notification(
                user_id=user_id,
                title=title,
                body=body,
                data=data or {}
            )
            db.add(notification)
            db.commit()
            db.refresh(notification)

            token = user.fcm_token
            if not token:
                logger.info(
                    "Stored notification %s for user %s without FCM delivery: no token",
                    notification.id,
                    user_id
                )
                continue

            try:
                send_fcm_to_token(
                    token,
                    title,
                    body,
                    data,
                    notification_id=notification.id
                )
                logger.info("Delivered notification %s to user %s", notification.id, user_id)
            except Exception:
                logger.exception("FCM delivery failed for user %s", user_id)

    finally:
        db.close()
