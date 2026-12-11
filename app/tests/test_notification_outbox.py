import os
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

import pytest
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker


APP_DIR = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(APP_DIR))

for key, value in {
    "DATABASE_URL": "sqlite://",
    "ASYNC_DATABASE_URL": "sqlite+aiosqlite://",
    "POSTGRES_DB": "test",
    "POSTGRES_USER": "test",
    "POSTGRES_PASSWORD": "test",
}.items():
    os.environ[key] = value

import models
import notification_service
import notification_worker


@pytest.fixture
def session_factory(monkeypatch):
    engine = create_engine("sqlite://")
    tables = [
        models.User.__table__,
        models.Notification.__table__,
        models.PushNotificationOutbox.__table__,
    ]
    models.Base.metadata.create_all(engine, tables=tables)
    factory = sessionmaker(bind=engine, autoflush=False, autocommit=False)
    monkeypatch.setattr(notification_service, "SessionLocal", factory)
    monkeypatch.setattr(notification_worker, "SessionLocal", factory)
    yield factory
    engine.dispose()


def _create_user(session_factory, token="fcm-token"):
    with session_factory() as db:
        db.add(models.User(staff_id="GUARD-OUTBOX", fcm_token=token))
        db.commit()
        return db.query(models.User.id).scalar()


def test_notification_is_persisted_and_delivered_from_outbox(
    session_factory, monkeypatch
):
    user_id = _create_user(session_factory)
    sent = []
    monkeypatch.setattr(
        notification_worker,
        "_send_push",
        lambda *args: sent.append(args),
    )

    assert notification_service.NotificationService.notify_single(
        user_id, "Title", "Body", {"kind": "test"}
    ) == (1, True)
    assert notification_worker.process_next_job()

    with session_factory() as db:
        job = db.query(models.PushNotificationOutbox).one()
        assert job.status == "delivered"
        assert job.attempts == 1
    assert len(sent) == 1
    assert sent[0][0] == "fcm-token"


def test_failed_push_is_durable_and_scheduled_for_retry(
    session_factory, monkeypatch
):
    user_id = _create_user(session_factory)

    def fail_push(*args):
        raise RuntimeError("temporary provider failure")

    monkeypatch.setattr(notification_worker, "_send_push", fail_push)
    notification_service.NotificationService.notify_single(user_id, "Title", "Body")

    assert notification_worker.process_next_job()

    with session_factory() as db:
        job = db.query(models.PushNotificationOutbox).one()
        assert job.status == "pending"
        assert job.attempts == 1
        assert job.last_error == "RuntimeError"
        assert job.locked_until is None


def test_expired_worker_lease_is_reclaimed_after_restart(
    session_factory, monkeypatch
):
    user_id = _create_user(session_factory)
    notification_service.NotificationService.notify_single(user_id, "Title", "Body")
    with session_factory() as db:
        job = db.query(models.PushNotificationOutbox).one()
        job.status = "processing"
        job.attempts = 1
        job.locked_until = datetime.now(timezone.utc) - timedelta(seconds=1)
        job.lock_token = "previous-worker"
        db.commit()

    sent = []
    monkeypatch.setattr(
        notification_worker,
        "_send_push",
        lambda *args: sent.append(args),
    )
    assert notification_worker.process_next_job()

    with session_factory() as db:
        job = db.query(models.PushNotificationOutbox).one()
        assert job.status == "delivered"
        assert job.attempts == 2
    assert len(sent) == 1
