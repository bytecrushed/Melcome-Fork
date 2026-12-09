# notification_service.py
from notification_tasks import send_fcm_task
from database import SessionLocal
import models


class NotificationService:

    @staticmethod
    def _notify(user_ids, title, body, data=None):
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
                return

            db.add_all(notifications)
            db.commit()
            notification_ids = [notification.id for notification in notifications]
        finally:
            db.close()

        send_fcm_task.delay(notification_ids=notification_ids)

    @staticmethod
    def notify_single(user_id, title, body, data=None):
        NotificationService._notify([user_id], title, body, data)

    @staticmethod
    def notify_multiple(user_ids, title, body, data=None):
        NotificationService._notify(user_ids, title, body, data)
