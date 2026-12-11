import logging
import time
from datetime import datetime, timedelta, timezone
from uuid import uuid4

from sqlalchemy import and_, or_

from database import SessionLocal
import models


logger = logging.getLogger(__name__)
POLL_INTERVAL_SECONDS = 2
LEASE_DURATION_SECONDS = 300
MAX_ATTEMPTS = 8
RETRY_BASE_SECONDS = 30
RETRY_MAX_SECONDS = 1800


class PermanentDeliveryError(Exception):
    pass


def _send_push(token, title, body, data, notification_id):
    from firebase_client import send_fcm_to_token

    send_fcm_to_token(
        token,
        title,
        body,
        data,
        notification_id=notification_id,
    )


def _claim_next_job() -> tuple[int, str, int] | None:
    db = SessionLocal()
    try:
        now = datetime.now(timezone.utc)
        job = (
            db.query(models.PushNotificationOutbox)
            .filter(
                models.PushNotificationOutbox.available_at <= now,
                or_(
                    models.PushNotificationOutbox.status == "pending",
                    and_(
                        models.PushNotificationOutbox.status == "processing",
                        or_(
                            models.PushNotificationOutbox.locked_until.is_(None),
                            models.PushNotificationOutbox.locked_until <= now,
                        ),
                    ),
                ),
            )
            .order_by(models.PushNotificationOutbox.id)
            .with_for_update(skip_locked=True)
            .first()
        )
        if job is None:
            db.rollback()
            return None

        lock_token = str(uuid4())
        job.status = "processing"
        job.attempts += 1
        job.locked_until = now + timedelta(seconds=LEASE_DURATION_SECONDS)
        job.lock_token = lock_token
        db.commit()
        return job.id, lock_token, job.attempts
    except Exception:
        db.rollback()
        raise
    finally:
        db.close()


def _load_delivery(job_id: int, lock_token: str):
    db = SessionLocal()
    try:
        job = (
            db.query(models.PushNotificationOutbox)
            .filter(
                models.PushNotificationOutbox.id == job_id,
                models.PushNotificationOutbox.status == "processing",
                models.PushNotificationOutbox.lock_token == lock_token,
            )
            .first()
        )
        if job is None:
            return None

        notification = (
            db.query(models.Notification)
            .filter(models.Notification.id == job.notification_id)
            .first()
        )
        if notification is None:
            raise PermanentDeliveryError("notification_missing")

        user = (
            db.query(models.User)
            .filter(models.User.id == notification.user_id)
            .first()
        )
        if user is None:
            raise PermanentDeliveryError("user_missing")
        if not user.fcm_token:
            return None

        return (
            user.fcm_token,
            notification.title,
            notification.body,
            notification.data,
            notification.id,
        )
    finally:
        db.close()


def _complete_job(job_id: int, lock_token: str, status: str, error: str | None = None):
    db = SessionLocal()
    try:
        job = (
            db.query(models.PushNotificationOutbox)
            .filter(
                models.PushNotificationOutbox.id == job_id,
                models.PushNotificationOutbox.status == "processing",
                models.PushNotificationOutbox.lock_token == lock_token,
            )
            .first()
        )
        if job is None:
            logger.warning("Outbox job %s lease expired before completion", job_id)
            return

        job.status = status
        job.last_error = error
        job.locked_until = None
        job.lock_token = None
        job.completed_at = datetime.now(timezone.utc)
        db.commit()
    except Exception:
        db.rollback()
        raise
    finally:
        db.close()


def _retry_or_fail(job_id: int, lock_token: str, attempt: int, error: Exception):
    db = SessionLocal()
    try:
        job = (
            db.query(models.PushNotificationOutbox)
            .filter(
                models.PushNotificationOutbox.id == job_id,
                models.PushNotificationOutbox.status == "processing",
                models.PushNotificationOutbox.lock_token == lock_token,
            )
            .first()
        )
        if job is None:
            logger.warning("Outbox job %s lease expired before retry scheduling", job_id)
            return

        job.last_error = type(error).__name__
        job.locked_until = None
        job.lock_token = None
        if attempt >= MAX_ATTEMPTS:
            job.status = "failed"
            job.completed_at = datetime.now(timezone.utc)
            logger.error("Outbox job %s failed after %s attempts", job_id, attempt)
        else:
            delay = min(
                RETRY_BASE_SECONDS * (2 ** (attempt - 1)),
                RETRY_MAX_SECONDS,
            )
            job.status = "pending"
            job.available_at = datetime.now(timezone.utc) + timedelta(seconds=delay)
        db.commit()
    except Exception:
        db.rollback()
        raise
    finally:
        db.close()


def process_next_job() -> bool:
    claimed = _claim_next_job()
    if claimed is None:
        return False

    job_id, lock_token, attempt = claimed
    try:
        delivery = _load_delivery(job_id, lock_token)
        if delivery is None:
            _complete_job(job_id, lock_token, "skipped")
            logger.info("Skipped push outbox job %s without an active recipient token", job_id)
            return True

        token, title, body, data, notification_id = delivery
        _send_push(
            token,
            title,
            body,
            data,
            notification_id,
        )
    except PermanentDeliveryError as exc:
        _complete_job(job_id, lock_token, "failed", str(exc))
        logger.error("Push outbox job %s cannot be delivered: %s", job_id, exc)
    except Exception as exc:
        logger.exception("Push outbox job %s delivery attempt %s failed", job_id, attempt)
        _retry_or_fail(job_id, lock_token, attempt, exc)
    else:
        _complete_job(job_id, lock_token, "delivered")
        logger.info("Delivered push outbox job %s", job_id)

    return True


def run_worker():
    logger.info("Starting PostgreSQL notification outbox worker")
    while True:
        try:
            processed = process_next_job()
        except Exception:
            logger.exception("Notification outbox worker iteration failed")
            time.sleep(POLL_INTERVAL_SECONDS)
            continue

        if not processed:
            time.sleep(POLL_INTERVAL_SECONDS)


if __name__ == "__main__":
    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
    )
    run_worker()
