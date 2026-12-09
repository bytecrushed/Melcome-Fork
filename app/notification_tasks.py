# notification_tasks.py
from celery_app import celery
from firebase_client import send_fcm_to_token
from celery.utils.log import get_task_logger
from database import SessionLocal
import models
logger = get_task_logger(__name__)


@celery.task(bind=True, name="send_fcm_task")
def send_fcm_task(self, notification_ids: list[int]):
    db = SessionLocal()
    try:
        for notification_id in notification_ids:
            notification = (
                db.query(models.Notification)
                .filter(models.Notification.id == notification_id)
                .first()
            )
            if not notification:
                logger.warning("Cannot deliver missing notification %s", notification_id)
                continue

            user = db.query(models.User).filter(
                models.User.id == notification.user_id
            ).first()
            if not user:
                logger.warning(
                    "Cannot deliver notification %s for missing user %s",
                    notification_id,
                    notification.user_id
                )
                continue

            token = user.fcm_token
            if not token:
                logger.info(
                    "Stored notification %s for user %s without FCM delivery: no token",
                    notification.id,
                    notification.user_id
                )
                continue

            try:
                send_fcm_to_token(
                    token,
                    notification.title,
                    notification.body,
                    notification.data,
                    notification_id=notification.id
                )
                logger.info(
                    "Delivered notification %s to user %s",
                    notification.id,
                    notification.user_id
                )
            except Exception:
                logger.exception(
                    "FCM delivery failed for user %s",
                    notification.user_id
                )

    finally:
        db.close()
