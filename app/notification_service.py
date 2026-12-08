# notification_service.py
from notification_tasks import send_fcm_task


class NotificationService:

    @staticmethod
    def notify_single(user_id, title, body, data=None):
        send_fcm_task.delay(
            user_ids=[user_id],
            title=title,
            body=body,
            data=data or {}
        )

    @staticmethod
    def notify_multiple(user_ids, title, body, data=None):
        send_fcm_task.delay(
            user_ids=user_ids,
            title=title,
            body=body,
            data=data or {}
        )
