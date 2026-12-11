# notification_service.py
import logging

from database import SessionLocal
import models

logger = logging.getLogger(__name__)


class NotificationService:

    @staticmethod
    def _notify(user_ids, title, body, data=None) -> tuple[int, bool]:
        db = SessionLocal()
        try:
            existing_user_ids = {
                user_id
                for (user_id,) in db.query(models.User.id)
                .filter(models.User.id.in_(user_ids))
                .all()
            }
            notifications = [
                models.Notification(
                    user_id=user_id,
                    title=title,
                    body=body,
                    data=data or {}
                )
                for user_id in user_ids
                if user_id in existing_user_ids
            ]
            if not notifications:
                return 0, False

            db.add_all(notifications)
            db.flush()
            db.add_all(
                models.PushNotificationOutbox(notification_id=notification.id)
                for notification in notifications
            )
            db.commit()
            notification_count = len(notifications)
        finally:
            db.close()

        logger.info(
            "Queued %s push notifications in the database outbox",
            notification_count,
        )
        return notification_count, True

    @staticmethod
    def notify_single(user_id, title, body, data=None) -> tuple[int, bool]:
        return NotificationService._notify([user_id], title, body, data)

    @staticmethod
    def notify_multiple(user_ids, title, body, data=None) -> tuple[int, bool]:
        return NotificationService._notify(user_ids, title, body, data)
