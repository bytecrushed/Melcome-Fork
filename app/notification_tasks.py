# notification_tasks.py
from celery_app import celery
from firebase_client import send_fcm_to_token, send_fcm_multicast
from celery.utils.log import get_task_logger
from database import get_db
import models
logger = get_task_logger(__name__)


from database import SessionLocal

@celery.task(bind=True, name="send_fcm_task")
def send_fcm_task(self, user_ids: list[int], title: str, body: str, data: dict):
    db = next(get_db())

    print(user_ids)

    try:
        for user_id in user_ids:
            user = db.query(models.User).filter(models.User.id == user_id).first()
            if not user:
                print(f"User {user_id} not found")
                continue

            token = user.fcm_token
            if not token:
                print(f"User {user_id} has no FCM token")
                continue

            try:
                send_fcm_to_token(user_id, token, title, body, data)
                print(f"Delivered to {user_id}")

            except Exception as e:
                print(f"FCM error for user {user_id}: {e}")
                # continue even if one token fails
                continue

    finally:
        db.close()
