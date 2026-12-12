
from fastapi import APIRouter, Depends, Query, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from .async_db import get_async_db
from .attendance_analytics import get_staff_monthly_analytics
import models
from sqlalchemy import case, func   
from typing import List, Optional
from core.auth import get_current_user 
# analytics/routers/admin_analytics.py
from database import get_db, engine
from redis_client import redis_client, CURRENT_MONTH_TTL, PAST_MONTH_TTL
from .attendance_analytics import get_admin_monthly_workforce
from sqlalchemy.ext.asyncio import AsyncSession
import json
from datetime import date, datetime, timezone, time
from sqlalchemy.orm import Session, joinedload
from core.encryption import encryption_service





router = APIRouter(prefix="/attendance", tags=["Attendance"])


@router.get("/staff/{user_id}")
async def staff_monthly_analytics(
    user_id: int,
    year: int | None = None,
    month: int | None = None,
    db: AsyncSession = Depends(get_async_db),
    current_user=Depends(get_current_user),
):
    if current_user.id != user_id and current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Not authorized")

    # default to current month
    today = datetime.utcnow()
    if not year:
        year = today.year
    if not month:
        month = today.month

    data = await get_staff_monthly_analytics(user_id, year, month, db)
    return data




# @router.get("/daily")
# def get_daily_attendance(
#     shift_date: date = Query(..., description="Date in YYYY-MM-DD format"),
#     db: Session = Depends(get_db),
#     current_user: models.User = Depends(get_current_user),
# ):
#     if current_user.role != "admin":
#         raise HTTPException(status_code=403, detail="Admin access only")

#     day_start = datetime.combine(shift_date, time.min).replace(tzinfo=timezone.utc)
#     day_end   = datetime.combine(shift_date, time.max).replace(tzinfo=timezone.utc)

#     shifts = (
#         db.query(models.Shift)
#         .filter(
#             models.Shift.start >= day_start,
#             models.Shift.start <= day_end,
#         )
#         .options(
#             joinedload(models.Shift.assignments)
#             .joinedload(models.ShiftAssignment.user)
#         )
#         .all()
#     )

#     result = []
#     for shift in shifts:
#         shift_data = {
#             "shift_id": shift.id,
#             "place_name": shift.place_name,
#             "address": shift.address,
#             "company": shift.company,
#             "start": shift.start.isoformat(),
#             "end": shift.end.isoformat(),
#             "staff": []
#         }

#         for assignment in shift.assignments:
#             if not assignment.active:
#                 continue

#             user = assignment.user

#             attendance = (
#                 db.query(models.Attendance)
#                 .filter(models.Attendance.assign_id == assignment.id)
#                 .first()
#             )

#             staff_entry = {
#                 "assignment_id": assignment.id,
#                 "user_id": user.id,
#                 "staff_id": user.staff_id,
#                 "name": user.full_name,
#                 "profile_pic": user.profile_pic,
#                 "assignment_status": assignment.status,
#                 "attendance": None
#             }

#             if attendance:
#                 staff_entry["attendance"] = {
#                     "id": attendance.id,
#                     "status": attendance.status,
#                     "checked": attendance.checked,
#                     "clock_in_time": attendance.clock_in_time.isoformat() if attendance.clock_in_time else None,
#                     "clock_out_time": attendance.clock_out_time.isoformat() if attendance.clock_out_time else None,
#                 }
#             else:
#                 now = datetime.now(timezone.utc)
#                 staff_entry["attendance"] = {
#                     "status": "missed" if now > shift.end else "pending",
#                     "clock_in_time": None,
#                     "clock_out_time": None,
#                 }

#             shift_data["staff"].append(staff_entry)

#         result.append(shift_data)

#     return {
#         "date": str(shift_date),
#         "total_shifts": len(result),
#         "shifts": result
#     }


@router.get("/daily")
def get_daily_attendance(
    shift_date: date = Query(..., description="Date in YYYY-MM-DD format"),
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Admin access only")

    day_start = datetime.combine(shift_date, time.min).replace(tzinfo=timezone.utc)
    day_end   = datetime.combine(shift_date, time.max).replace(tzinfo=timezone.utc)

    results = (
        db.query(
            models.ShiftAssignment.id.label("assignment_id"),
            models.ShiftAssignment.status.label("assignment_status"),
            models.Shift.id.label("shift_id"),
            models.Shift.place_name,
            models.Shift.company,
            models.Shift.address,
            models.Shift.postcode,
            models.Shift.picture,
            models.Shift.start,
            models.Shift.end,
            models.User.id.label("user_id"),
            models.User.staff_id,
            models.User._encrypted_full_name,
            models.User.profile_pic,
            models.Attendance.id.label("attendance_id"),
            models.Attendance.status.label("attendance_status"),
            models.Attendance.clock_in_time,
            models.Attendance.clock_out_time,
        )
        .join(models.Shift, models.ShiftAssignment.shift_id == models.Shift.id)
        .join(models.User, models.ShiftAssignment.user_id == models.User.id)
        .outerjoin(models.Attendance, models.Attendance.assign_id == models.ShiftAssignment.id)
        .filter(
            models.ShiftAssignment.active == True,
            models.Shift.start >= day_start,
            models.Shift.start <= day_end,
        )
        .order_by(
            # completed first, then others
            case(
                (models.Attendance.status == "completed", 0),
                else_=1
            ),
            models.Shift.start.asc()
        )
        .all()
    )

    items = []
    for r in results:
        decrypted_name = encryption_service.decrypt_string(r._encrypted_full_name) if r._encrypted_full_name else None
        items.append({
            "assignment_id": r.assignment_id,
            "assignment_status": r.assignment_status,
            "shift_id": r.shift_id,
            "place_name": r.place_name,
            "company": r.company,
            "address": r.address,
            "postcode": r.postcode,
            "picture": r.picture,
            "start": r.start.isoformat() if r.start else None,
            "end": r.end.isoformat() if r.end else None,
            "user_id": r.user_id,
            "staff_id": r.staff_id,
            "full_name": decrypted_name,
            "profile_pic": r.profile_pic,
            "attendance_id": r.attendance_id,
            "attendance_status": r.attendance_status,
            "clock_in_time": r.clock_in_time.isoformat() if r.clock_in_time else None,
            "clock_out_time": r.clock_out_time.isoformat() if r.clock_out_time else None,
        })

    return {
        "date": str(shift_date),
        "total": len(items),
        "items": items
    }





@router.get("/admin/location-failures")
async def get_location_failures(
    date: Optional[date] = Query(None),  # e.g. 2026-05-27
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Admin access required")

    query = db.query(models.ClockLocationFailure)

    if date:
        query = query.filter(
            func.date(models.ClockLocationFailure.attempted_at) == date
        )

    failures = query.order_by(models.ClockLocationFailure.attempted_at.desc()).all()

    return failures