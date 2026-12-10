# notification_service.py
import logging

from kombu.exceptions import OperationalError

from notification_tasks import send_fcm_task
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
            db.commit()
            notification_ids = [notification.id for notification in notifications]
        finally:
            db.close()

        try:
            send_fcm_task.delay(notification_ids=notification_ids)
        except OperationalError:
            logger.exception(
                "Saved in-app notifications %s, but could not queue push delivery",
                notification_ids
            )
            return len(notification_ids), False

        return len(notification_ids), True

    @staticmethod
    def notify_single(user_id, title, body, data=None) -> tuple[int, bool]:
        return NotificationService._notify([user_id], title, body, data)

    @staticmethod
    def notify_multiple(user_ids, title, body, data=None) -> tuple[int, bool]:
        return NotificationService._notify(user_ids, title, body, data)
