import logging
import os
from datetime import datetime, timedelta

import crud
import models
import schemas
from database import SessionLocal


HORIZON_WEEKS = int(os.getenv("GENERATION_HORIZON_WEEKS", 4))
logger = logging.getLogger(__name__)


def generate_recurring_shifts():
    logger.info("Recurring shift generation started")
    db = SessionLocal()
    try:
        parents = crud.get_recurring_parents(db)
        logger.info("Found %s recurring parent shifts", len(parents))

        horizon = datetime.utcnow() + timedelta(weeks=HORIZON_WEEKS)
        for parent in parents:
            if not parent.is_recurring:
                continue

            assignments = (
                db.query(models.ShiftAssignment)
                .filter(models.ShiftAssignment.shift_id == parent.id)
                .all()
            )
            if not assignments:
                logger.info(
                    "Parent shift %s has no staff; skipping recurring generation",
                    parent.id,
                )
                continue

            last = crud.latest_child(db, parent.id)
            last_start = last.start if last else parent.start
            duration = (last.end - last.start) if last else (parent.end - parent.start)
            next_start = last_start + timedelta(weeks=1)

            while next_start <= horizon:
                exists = (
                    db.query(models.Shift)
                    .filter(
                        models.Shift.parent_id == parent.id,
                        models.Shift.start == next_start,
                    )
                    .first()
                )
                if exists:
                    logger.info(
                        "Shift already exists for parent %s at %s",
                        parent.id,
                        next_start,
                    )
                    next_start += timedelta(weeks=1)
                    continue

                try:
                    child_schema = schemas.ShiftCreate(
                        place_name=parent.place_name,
                        address=parent.address,
                        company=parent.company,
                        postcode=parent.postcode,
                        latitude=parent.latitude,
                        longitude=parent.longitude,
                        description=parent.description,
                        face_validation=parent.face_validation,
                        start=next_start,
                        end=next_start + duration,
                        created_by=parent.created_by,
                        is_recurring=False,
                    )
                    child_shift = models.Shift(
                        **child_schema.dict(),
                        parent_id=parent.id,
                    )
                    db.add(child_shift)
                    db.flush()

                    db.add_all(
                        models.ShiftAssignment(
                            shift_id=child_shift.id,
                            user_id=assignment.user_id,
                            assigned_at=datetime.utcnow(),
                            assigned_by=assignment.assigned_by,
                        )
                        for assignment in assignments
                    )
                    db.commit()
                    logger.info(
                        "Created recurring child shift %s for parent %s at %s",
                        child_shift.id,
                        parent.id,
                        next_start,
                    )
                except Exception:
                    db.rollback()
                    logger.exception(
                        "Failed creating recurring shift for parent %s at %s",
                        parent.id,
                        next_start,
                    )
                    raise

                next_start += timedelta(weeks=1)
    except Exception:
        db.rollback()
        logger.exception("Recurring shift generation failed")
        raise
    finally:
        db.close()
        logger.info("Recurring shift generation finished")


if __name__ == "__main__":
    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
    )
    generate_recurring_shifts()
