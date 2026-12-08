from firebase_client import send_fcm_multicast, send_fcm_to_token
# from db import get_tokens_for_user_ids
from celery.utils.log import get_task_logger
from typing import List
import os

from datetime import timedelta, datetime
from celery_app import celery 
from database import SessionLocal
import crud, schemas, models


HORIZON_WEEKS = int(os.getenv("GENERATION_HORIZON_WEEKS", 4))

logger = get_task_logger(__name__)



@celery.task(bind=True, max_retries=5, default_retry_delay=10, name="generate_recurring_shifts")
def generate_recurring_shifts(self):
    logger.info("Recurring shift generation started")

    db = SessionLocal()

    try:
        parents = crud.get_recurring_parents(db)
        logger.info(f"Found {len(parents)} recurring parent shifts")

        now = datetime.utcnow()
        horizon = now + timedelta(weeks=HORIZON_WEEKS)

        for parent in parents:
            if not parent.is_recurring:
                continue

                # NEW: only generate recurring shifts for assigned shifts
            parent_assignments = (
                db.query(models.ShiftAssignment)
                .filter(models.ShiftAssignment.shift_id == parent.id)
                .all()
            )

            if len(parent_assignments) == 0:

                logger.info(f"Parent shift {parent.id} has NO staff. Skipping recurring generation.")
                continue

            logger.info(f"Processing parent shift ID={parent.id}")

            last = crud.latest_child(db, parent.id)
            last_start = last.start if last else parent.start
            duration = (parent.end - parent.start) if not last else (last.end - last.start)

            next_start = last_start + timedelta(weeks=1)

            while next_start <= horizon:

                exists = (
                    db.query(models.Shift)
                    .filter(
                        models.Shift.parent_id == parent.id,
                        models.Shift.start == next_start
                    )
                    .first()
                )

                if exists:
                    logger.info(
                        f"Shift already exists for parent={parent.id} at {next_start}. Skipping."
                    )
                    next_start += timedelta(weeks=1)
                    continue

                next_end = next_start + duration

                try:
                    child_shift_schema = schemas.ShiftCreate(
                        place_name=parent.place_name,
                        address=parent.address,
                        company=parent.company,
                        postcode=parent.postcode,
                        latitude=parent.latitude,
                        longitude=parent.longitude,
                        description=parent.description,
                        face_validation=parent.face_validation,
                        start=next_start,
                        end=next_end,
                        created_by=parent.created_by,
                        is_recurring=False,
                    )

                    child_shift = crud.create_shift(
                        db,
                        child_shift_schema,
                        parent_id=parent.id
                    )

                    logger.info(
                        f"Created child shift ID={child_shift.id} "
                        f"for parent={parent.id} at {next_start}"
                    )

                    # copy staff
                    parent_assignments = (
                        db.query(models.ShiftAssignment)
                        .filter(models.ShiftAssignment.shift_id == parent.id)
                        .all()
                    )

                    new_assignments = [
                        models.ShiftAssignment(
                            shift_id=child_shift.id,
                            user_id=assignment.user_id,
                            assigned_at=datetime.utcnow(),
                            assigned_by=assignment.assigned_by
                        )
                        for assignment in parent_assignments
                    ]

                    db.add_all(new_assignments)
                    db.commit()

                    logger.info(
                        f"Copied {len(new_assignments)} staff assignments "
                        f"to child shift ID={child_shift.id}"
                    )

                except Exception as exc:
                    db.rollback()
                    logger.error(
                        f"Failed creating shift for parent={parent.id} at {next_start} -- retrying. Error: {exc}"
                    )
                    raise self.retry(exc=exc)

                next_start += timedelta(weeks=1)

    except Exception as exc:
        logger.critical(f"Task failed entirely: {exc}")
        raise self.retry(exc=exc)

    finally:
        db.close()
        logger.info("Recurring shift generation finished")