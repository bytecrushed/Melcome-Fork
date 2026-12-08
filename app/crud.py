from sqlalchemy.orm import Session
from datetime import timedelta, datetime
import models, schemas
from fastapi import HTTPException, Depends
from uuid import uuid4
from core.auth import get_current_user
from database import get_db



def create_shift(db: Session, shift_in: schemas.ShiftCreate, parent_id=None):

    # if shift_in.start.date() < date.today():
    #      raise HTTPException(status_code=400, detail="Shift date must be today or in the future")

    # Optional: Validate that start_time is before end_time
    # if shift_in.start >= shift_in.end:
    #     raise HTTPException(status_code=400, detail="Shift start time must be before end time")
    
    shift = models.Shift(**shift_in.dict(), parent_id=parent_id)
    db.add(shift)
    db.commit()
    db.refresh(shift)
    return shift

def list_shifts(db: Session):
    return db.query(models.Shift).order_by(models.Shift.start).all()

# def get_shift(db: Session, shift_id: int):
#     return db.query(models.Shift).filter(models.Shift.id == shift_id).first()


from sqlalchemy.orm import joinedload



def update_shift(db: Session, shift: models.Shift, data: schemas.ShiftUpdate):
    for k, v in data.dict(exclude_unset=True).items():
        setattr(shift, k, v)
    db.add(shift)
    db.commit()
    db.refresh(shift)
    return shift

def get_recurring_parents(db: Session):
    return db.query(models.Shift).filter(
        models.Shift.is_recurring==True,
        models.Shift.parent_id==None
    ).all()

def latest_child(db: Session, parent_id: int):
    return db.query(models.Shift).filter(
        models.Shift.parent_id==parent_id
    ).order_by(models.Shift.start.desc()).first()




