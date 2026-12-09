
from celery import Celery
from celery.schedules import crontab
import os

from config import settings

CELERY_RESULT_BACKEND = os.getenv("CELERY_RESULT_BACKEND", "rpc://")


celery = Celery(
    "shift_scheduler",
    broker=settings.CELERY_BROKER_URL,
    backend=CELERY_RESULT_BACKEND,
    include=["tasks", "notification_tasks"]
)

celery.conf.timezone = "UTC"
celery.conf.beat_schedule = {
    "generate-recurring-shifts-daily": {
        "task": "tasks.generate_recurring_shifts",
        "schedule": crontab(minute=5, hour=0)
    }
}




# import tasks 
# import notification_tasks