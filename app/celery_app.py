
import os
from celery import Celery
from celery.schedules import crontab

import sys
import os




RABBIT_URL = os.getenv("RABBIT_URL", "amqp://guest:guest@localhost:5672//")
CELERY_RESULT_BACKEND = os.getenv("CELERY_RESULT_BACKEND", "rpc://")




celery = Celery(
    "shift_scheduler",
    broker=RABBIT_URL,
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