from fastapi import FastAPI, Depends, HTTPException, APIRouter, Request, status, UploadFile, File, Form
from sqlalchemy.orm import Session
from database import SessionLocal, engine
import crud, models, schemas
from datetime import date
from datetime import datetime, timezone
from sqlalchemy import func, select
from fastapi import Query
from core.auth import get_current_user, generate_random_password, generate_unique_staff_id, verify_password, create_access_token, create_refresh_token, REFRESH_SECRET_KEY, ALGORITHM
from typing import List, Optional
from database import get_db, engine
from utils import haversine
from config import settings
from core.file_upload import file_uploader
from core.encryption import encryption_service
from services.redis_pubsub import publish_admin_notification
from utils import to_uk_time
from notification_service import NotificationService




router = APIRouter(
    prefix="/shifts",  # This prefix will be added to all routes in this router
    tags=["shifts"],   # This groups all these routes under "users" in the docs
)

#admin role
@router.post("/shift_create", response_model=schemas.ShiftOut)
def create_shift(payload: schemas.ShiftCreate, db: Session=Depends(get_db), current_user = Depends(get_current_user)):
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to view this profile"
        )
    if not payload.created_by:
        payload.created_by = current_user.id
    parent_shift = crud.create_shift(db, payload)

    if parent_shift.is_recurring:
        duration = parent_shift.end - parent_shift.start
        for week_idx in range(1, 5):
            next_start = parent_shift.start + timedelta(weeks=week_idx)
            child = models.Shift(
                place_name=parent_shift.place_name,
                address=parent_shift.address,
                company=parent_shift.company,
                postcode=parent_shift.postcode,
                latitude=parent_shift.latitude,
                longitude=parent_shift.longitude,
                description=parent_shift.description,
                picture=parent_shift.picture,
                face_validation=parent_shift.face_validation,
                start=next_start,
                end=next_start + duration,
                created_by=parent_shift.created_by,
                is_recurring=False,
                parent_id=parent_shift.id,
            )
            db.add(child)
        db.commit()

    return parent_shift



#current_user=Depends(get_current_user)
@router.get("/my_shifts_by_date", response_model=list[schemas.ShiftAssignedResponse])
def fetch_user_shifts(
    shift_date: date = Query(None, description="Optional filter by shift date in YYYY-MM-DD format"),
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user)
):
    query = db.query(models.ShiftAssignment).join(models.Shift).filter(
        models.ShiftAssignment.user_id == current_user.id
    )

    if shift_date:
        query = query.filter(func.date(models.Shift.start) == shift_date)
    assignments = query.all()

    if not assignments:
        # raise HTTPException(status_code=404, detail="No shifts found for user")
        return []

    shift_data = []
    for assignment in assignments:
        shift = assignment.shift

        attendance = (
            db.query(models.Attendance)
            .filter_by(assign_id=assignment.id, user_id= current_user.id)
            .first()
        )

        shift_data.append({
            "id": shift.id,
            "assign_id": assignment.id,
            "place_name": shift.place_name,
            "company": shift.company,
            "description": shift.description,
            "face_validation": shift.face_validation,
            "postcode": shift.postcode,
            "latitude": shift.latitude,
            "longitude": shift.longitude,
            "start": shift.start,
            "end": shift.end,
            "status": assignment.status,
            "clock_in_time":  attendance.clock_in_time if attendance and attendance.clock_in_time else None,
            "clock_out_time": attendance.clock_out_time if attendance and attendance.clock_out_time else None,
            "attendance_status": attendance.status if attendance else None,
        })

    return shift_data



#staff role: own shifts (with attendance) across a date range, newest first
@router.get("/my_shifts_range")
def fetch_user_shifts_range(
    start: date = Query(..., description="Range start (inclusive), YYYY-MM-DD"),
    end: date = Query(..., description="Range end (inclusive), YYYY-MM-DD"),
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user)
):
    if end < start or (end - start).days > 92:
        raise HTTPException(status_code=400, detail="Invalid date range (max 92 days)")

    rows = (
        db.query(models.ShiftAssignment, models.Shift, models.Attendance)
        .join(models.Shift, models.ShiftAssignment.shift_id == models.Shift.id)
        .outerjoin(
            models.Attendance,
            (models.Attendance.assign_id == models.ShiftAssignment.id)
            & (models.Attendance.user_id == current_user.id),
        )
        .filter(
            models.ShiftAssignment.user_id == current_user.id,
            func.date(models.Shift.start) >= start,
            func.date(models.Shift.start) <= end,
        )
        .order_by(models.Shift.start.desc())
        .all()
    )

    return [
        {
            "id": shift.id,
            "assign_id": assignment.id,
            "place_name": shift.place_name,
            "company": shift.company,
            "postcode": shift.postcode,
            "start": shift.start,
            "end": shift.end,
            "status": assignment.status,
            "clock_in_time": attendance.clock_in_time if attendance else None,
            "clock_out_time": attendance.clock_out_time if attendance else None,
            "attendance_status": attendance.status if attendance else None,
        }
        for assignment, shift, attendance in rows
    ]


#staff role
@router.get("/my_shift_detail")
def get_shift(shift_id: int, db: Session = Depends(get_db), current_user = Depends(get_current_user)):
    # ---- 1. Query shift ----
    shift = db.query(models.Shift).filter(models.Shift.id == shift_id).first()
    staff_assignment = db.query(models.ShiftAssignment).filter(models.ShiftAssignment.shift_id == shift_id, models.ShiftAssignment.user_id == current_user.id).first()
    

    if not shift or not staff_assignment:
        raise HTTPException(status_code=404, detail="Shift not found")

    # ---- 2. Query assigned users ----
    assignments = (
        db.query(models.ShiftAssignment)
        .filter(models.ShiftAssignment.shift_id == shift_id)
        .all()
    )

    assigned_users = []
    user_assign_id = None  # important for finding attendance record

    for assignment in assignments:
        user = assignment.user
        if user:

            # decrypt for display
            user.decrypt_all_fields()

            assigned_users.append({
                "user_id": user.id,
                "full_name": user.full_name,
                "phone": user.phone,
                "profile_pic": user.profile_pic
            })

            # check if this assignment belongs to the logged-in user
            if user.id == current_user.id:
                user_assign_id = assignment.id

    # ---- 3. Query attendance for the logged-in user ----
    attendance_data = None
    if user_assign_id:
        attendance = (
            db.query(models.Attendance)
            .filter(
                models.Attendance.assign_id == user_assign_id,
                models.Attendance.user_id == current_user.id
            )
            .first()
        )

        if attendance:
            attendance_data = {
                "attendance_id": attendance.id,
                "clock_in_time": attendance.clock_in_time if attendance and attendance.clock_in_time else None,
                "clock_in_lat": attendance.clock_in_lat,
                "clock_in_lon": attendance.clock_in_lon,
                "clock_out_time": attendance.clock_out_time if attendance and attendance.clock_out_time else None,
                "clock_out_lat": attendance.clock_out_lat,
                "clock_out_lon": attendance.clock_out_lon,
                "face": attendance.face,
                "status": attendance.status,
                "checked": attendance.checked
            }

    # ---- 4. Build the shift dictionary ----
    shift_data = {
        "id": shift.id,
        "place_name": shift.place_name,
        "picture": shift.picture,
        "address": shift.address,
        "company": shift.company,
        "postcode": shift.postcode,
        "latitude": shift.latitude,
        "longitude": shift.longitude,
        "description": shift.description,
        "face_validation": shift.face_validation,
        "start": shift.start if shift.start else None,
        "end": shift.end if shift.end else None,
        "created_by": shift.created_by,
        "is_recurring": shift.is_recurring,
        "assigned_users": assigned_users,
        "user_attendance": attendance_data,  # ⬅️ added here
        "staff_assignment_id":staff_assignment.id,
        "response":staff_assignment.status
    }

    db.commit()
    db.refresh(staff_assignment)

    return shift_data



# admin endpoint to fetch all assigned shifts
@router.get("/all_assigned_by_date")
def get_accepted_assigned_shifts(
    request: Request,
    shift_date: date = Query(..., description="Filter by shift date in YYYY-MM-DD"),
    page: int = Query(1, ge=1),
    page_size: int = Query(50, ge=1, le=100),
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    # Only admin can view
    if current_user.role != "admin":
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Admin access only")

    # Base query
    base_query = db.query(
        models.ShiftAssignment.id,
        models.ShiftAssignment.shift_id,
        models.ShiftAssignment.status.label("shift_assignment_status"),
        models.Shift.place_name,
        models.Shift.picture,
        models.Shift.postcode,
        models.Shift.start,
        models.Shift.end,
        models.User.id.label("user_id"), 
        models.User._encrypted_full_name,  # fetch encrypted column
        models.User.profile_pic,
        models.Attendance.clock_in_time,
        models.Attendance.clock_out_time,
    ).join(
        models.Shift, models.ShiftAssignment.shift_id == models.Shift.id
    ).join(
        models.User, models.ShiftAssignment.user_id == models.User.id
    #here
    ).outerjoin(
        models.Attendance, models.Attendance.assign_id == models.ShiftAssignment.id

    ).filter(
        func.date(models.Shift.start) == shift_date
    ).order_by(
    models.Shift.start.desc()
    )

    # Total count
    total = base_query.count()

    # Apply pagination
    results = base_query.offset((page - 1) * page_size).limit(page_size).all()

    # Build pagination URLs
    base_url = str(request.url).split("?")[0]

    def build_url(page_number: int):
        return f"{base_url}?shift_date={shift_date}&page={page_number}&page_size={page_size}"

    next_page = build_url(page + 1) if (page * page_size) < total else None
    previous_page = build_url(page - 1) if page > 1 else None

    # Decrypt names for response
    items = []
    for r in results:
        decrypted_name = encryption_service.decrypt_string(r._encrypted_full_name) if r._encrypted_full_name else None
        items.append({
            "id": r.id,
            "user_id": r.user_id,
            "shift_id": r.shift_id,
            "shift_assignment_status": r.shift_assignment_status,
            "place_name": r.place_name,
            "picture": r.picture,
            "postcode": r.postcode,
            "start": r.start if r.start else None,
            "end": r.end if r.end else None,
            "full_name": decrypted_name,
            "profile_pic": r.profile_pic,
            "clock_in_time": r.clock_in_time,
            "clock_out_time": r.clock_out_time
        })

    return {
        "total": total,
        "page": page,
        "page_size": page_size,
        "next_page": next_page,
        "previous_page": previous_page,
        "items": items
    }



#admin endpoint to view assigned shift details
@router.get("/admin/{shift_id}/{assignment_id}")
def admin_get_assigned_shift_details(
    shift_id: int,
    assignment_id: int,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user)
):
    # ---- 1. Only admin allowed ----
    if current_user.role != "admin":
        raise HTTPException(
            status_code=403,
            detail="Not authorized to view assignment details"
        )
    # ---- 2. Fetch shift ----
    shift = db.query(models.Shift).filter(models.Shift.id == shift_id).first()
    if not shift:
        raise HTTPException(status_code=404, detail="Shift not found")

    # ---- 3. Fetch the specific assignment ----
    staff_assignment = (
        db.query(models.ShiftAssignment)
        .filter(
            models.ShiftAssignment.id == assignment_id,
            models.ShiftAssignment.shift_id == shift_id
        )
        .first()
    )
    if not staff_assignment:
        raise HTTPException(status_code=404, detail="Assignment not found for this shift")

    # Staff assigned
    staff_user = staff_assignment.user
    if not staff_user:
        raise HTTPException(status_code=404, detail="Assigned staff user not found")

    # Decrypt for display
    staff_user.decrypt_all_fields()

    # ---- 4. Fetch all users assigned to same shift ----
    assignments = (
        db.query(models.ShiftAssignment)
        .filter(models.ShiftAssignment.shift_id == shift_id)
        .all()
    )

    assigned_users = []
    for assignment in assignments:
        user = assignment.user
        if not user:
            continue

        user.decrypt_all_fields()

        assigned_users.append({
            "user_id": user.id,
            "full_name": user.full_name,
            "phone": user.phone,
            "profile_pic": user.profile_pic
        })

    # ---- 5. Attendance for this specific assignment ----
    attendance = (
        db.query(models.Attendance)
        .filter(
            models.Attendance.assign_id == staff_assignment.id,
            models.Attendance.user_id == staff_user.id
        )
        .first()
    )

    attendance_data = None
    if attendance:
        attendance_data = {
            "attendance_id": attendance.id,
            "clock_in_time": attendance.clock_in_time if attendance and attendance.clock_in_time else None,
            "clock_in_lat": attendance.clock_in_lat,
            "clock_in_lon": attendance.clock_in_lon,
            "clock_out_time": attendance.clock_out_time if attendance and attendance.clock_out_time else None,
            "clock_out_lat": attendance.clock_out_lat,
            "clock_out_lon": attendance.clock_out_lon,
            "face": attendance.face,
            "status": attendance.status,
            "checked": attendance.checked
        }




    # ---- 6. Final response (mirrors staff version) ----
    shift_data = {
        "id": shift.id,
        "place_name": shift.place_name,
        "picture": shift.picture,
        "address": shift.address,
        "company": shift.company,
        "postcode": shift.postcode,
        "latitude": shift.latitude,
        "longitude": shift.longitude,
        "description": shift.description,
        "face_validation": shift.face_validation,
        "start": shift.start if shift.start else None,
        "end": shift.end if shift.end else None,
        "created_by": shift.created_by,
        "is_recurring": shift.is_recurring,

        # all users assigned to this shift
        "assigned_users": assigned_users,

        # attendance of selected staff
        "user_attendance": attendance_data,

        # specific assignment details
        "staff_assignment_id": staff_assignment.id,
        "status": staff_assignment.status,

        # selected staff info
        "staff_user": {
            "user_id": staff_user.id,
            "full_name": staff_user.full_name,
            "phone": staff_user.phone,
            "profile_pic": staff_user.profile_pic
        }
    }

    return shift_data



router.patch("/shift_update/{shift_id}", response_model=schemas.ShiftOut)
def update_shift(shift_id: int, payload: schemas.ShiftUpdate, db: Session=Depends(get_db), current_user = Depends(get_current_user)):
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to carryout this operation"
        )
    shift = crud.get_shift(db, shift_id)
    if not shift:
        raise HTTPException(404, "Shift not found")
    return crud.update_shift(db, shift, payload)


router.get("/shift_list", response_model=list[schemas.ShiftOut])
def list_shifts(db: Session=Depends(get_db)):
    return crud.list_shifts(db)


@router.get("/{shift_id}")
def get_shift(shift_id: int, db: Session=Depends(get_db), current_user = Depends(get_current_user)):
    return crud.get_shift(db, shift_id, current_user)



#fetch all staff to assign shift with pagination
@router.get("/{shift_id}/users_not_assigned")
def get_users_not_assigned_to_shift(
    shift_id: int,
    request: Request,
    page: int = Query(1, ge=1, description="Page number"),
    page_size: int = Query(10, ge=1, le=100, description="Items per page"),
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user)
):
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to carry out this operation"
        )

    # Subquery: user IDs assigned to this shift
    subquery = (
        select(models.ShiftAssignment.user_id)
        .where(models.ShiftAssignment.shift_id == shift_id, models.ShiftAssignment.status != "cancelled")
        .subquery()
    )

    # Base query
    # base_query = db.query(models.User).filter(models.User.id.notin_(subquery))

    base_query = (db.query(models.User).filter(models.User.id.notin_(subquery),models.User.profile_status == "confirmed",))


    # Total count
    total = base_query.count()

    # Pagination
    users = (
        base_query
        .offset((page - 1) * page_size)
        .limit(page_size)
        .all()
    )

    # Compute next/previous page URLs
    base_url = str(request.url).split('?')[0]

    def build_url(page_number: int):
        return f"{base_url}?page={page_number}&page_size={page_size}"

    next_page = build_url(page + 1) if (page * page_size) < total else None
    previous_page = build_url(page - 1) if page > 1 else None

    return {
        "total": total,
        "page": page,
        "page_size": page_size,
        "next_page": next_page,
        "previous_page": previous_page,
        "items": [
            schemas.UserTOAssignResponse(
                id=u.id,
                profile_pic=u.profile_pic,
                license_type=u.license_type,
                name=f"{u.full_name or ''}".strip()
            )
            for u in users
        ]
    }



#search staff by name to assign shift
@router.get("/search/{shift_id}/users_not_assigned")
def get_users_not_assigned_to_shift(
    shift_id: int,
    request: Request,
    page: int = Query(1, ge=1, description="Page number"),
    page_size: int = Query(10, ge=1, le=100, description="Items per page"),
    search: str | None = Query(None, description="Search users by full name"),
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user)
):
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to carry out this operation"
        )

    # Subquery: user IDs assigned to this shift
    subquery = (
        select(models.ShiftAssignment.user_id)
        .where(models.ShiftAssignment.shift_id == shift_id, models.ShiftAssignment.status != "cancelled")
        .subquery()
    )

    # Base query: users NOT assigned to the shift
    base_query = (db.query(models.User).filter(models.User.id.notin_(subquery),models.User.profile_status == "confirmed",))

    # Apply search
    if search:
        base_query = base_query.filter(models.User.search_full_name.ilike(f"%{search}%"))

    # Total results count
    total = base_query.count()

    # Pagination
    users = (
        base_query
        .offset((page - 1) * page_size)
        .limit(page_size)
        .all()
    )

    # Base URL (without query params)
    base_url = str(request.url).split("?")[0]

    # Build URL while preserving search filter
    def build_url(page_number: int):
        params = f"page={page_number}&page_size={page_size}"
        if search:
            params += f"&search={search}"
        return f"{base_url}?{params}"

    next_page = build_url(page + 1) if (page * page_size) < total else None
    previous_page = build_url(page - 1) if page > 1 else None

    return {
        "total": total,
        "page": page,
        "page_size": page_size,
        "next_page": next_page,
        "previous_page": previous_page,
        "items": [
            schemas.UserTOAssignResponse(
                id=u.id,
                profile_pic=u.profile_pic,
                license_type=u.license_type,
                name=f"{u.full_name or ''}".strip()
            )
            for u in users
        ]
    }




#assign shift to selected staff
@router.post("/assign_shifts")
def assign_shift(data: schemas.ShiftAssignRequest, db: Session = Depends(get_db), current_user = Depends(get_current_user)):
    #check if current_user is admin

    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to carryout this operation"
        )

    # 1. Check if shift exists
    shift = db.query(models.Shift).filter(models.Shift.id == data.shift_id).first()
    if not shift:
        raise HTTPException(status_code=404, detail="Shift not found")

    # 2. Ensure the shift date is in the future
    today = date.today()
    if shift.start.date() < today:
        raise HTTPException(status_code=400, detail="Cannot assign staff to a past shift")

    # 3. Validate staff IDs
    users = db.query(models.User).filter(models.User.id.in_(data.staff_ids)).all()
    found_ids = {user.id for user in users}
    missing_ids = set(data.staff_ids) - found_ids
    if missing_ids:
        raise HTTPException(status_code=400, detail=f"Invalid user IDs: {list(missing_ids)}")

    # 4. Check already assigned staff to prevent duplication
    existing = db.query(models.ShiftAssignment).filter(
        models.ShiftAssignment.shift_id == data.shift_id,
        models.ShiftAssignment.user_id.in_(data.staff_ids)
    ).all()

    already_assigned_ids = {a.user_id for a in existing}
    new_user_ids = set(data.staff_ids) - already_assigned_ids

    if not new_user_ids:
        return {"msg": "All users are already assigned to this shift"}
    
    count = 0
    
    for user_id in new_user_ids:
        new_assignments = models.ShiftAssignment(
            shift_id=data.shift_id,
            user_id=user_id,
            assigned_by=current_user.id,
            assigned_at=datetime.utcnow()
        )

        db.add(new_assignments)

        NotificationService.notify_single(user_id=user_id,title="Shift Assigned", body=f"Shift assigned. check calender and respond immediately. Ignored shift will be assigned to other staff",data=None)

        count+=1
    db.commit()

    return {
        "msg": f"{count} user(s) assigned successfully",
        "assigned_user_ids": list(new_user_ids)
    }



@router.post("/assign_shift_all")
def assign_shift_to_all_unassigned(
    shift_id: int,
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user)
):
    # 1. Only admin can assign
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to carry out this operation"
        )

    # 2. Check if shift exists
    shift = db.query(models.Shift).filter(models.Shift.id == shift_id).first()
    if not shift:
        raise HTTPException(status_code=404, detail="Shift not found")

    # 3. Ensure the shift date is in the future
    from datetime import date
    today = date.today()
    if shift.start.date() < today:
        raise HTTPException(status_code=400, detail="Cannot assign staff to a past shift")

    # 4. Find all users not yet assigned to this shift
    subquery = (
        select(models.ShiftAssignment.user_id)
        .where(models.ShiftAssignment.shift_id == shift_id)
        .subquery()
    )

    unassigned_users = db.query(models.User).filter(models.User.id.notin_(subquery)).all()
    if not unassigned_users:
        return {"msg": "All users are already assigned to this shift"}
    
    count = 0
    
    for user in unassigned_users:
        assignment = models.ShiftAssignment(
            shift_id=shift_id,
            user_id=user.id,
            assigned_by=current_user.id,
            assigned_at=datetime.utcnow()
        )
        db.add(assignment)
        count +=1

        # Trigger a notification task immediately for this assignment
        NotificationService.notify_single(user_id=user.id,title="Shift Assigned", body="Check your calender for new Shift",data=None)

    db.commit()

    return {
        "msg": f"{count} user(s) assigned successfully",
        "assigned_user_ids": [user.id for user in unassigned_users]
    }




@router.get("/staff/{user_id}/calendar")
def staff_calendar(
    user_id: int,
    start: datetime = Query(..., description="Start date in YYYY-MM-DD format"),
    end: datetime = Query(..., description="End date in YYYY-MM-DD format"),
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user)
):
    # Ensure user can only view their own calendar or admin
    if current_user.id != user_id and current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Not authorized")

    end = end + timedelta(days=1)

    # Query all shifts (parent or child) assigned to the user in the date range
    assigned_shifts = (
        db.query(models.Shift)
        .join(models.ShiftAssignment)
        .filter(models.ShiftAssignment.user_id == user_id)
        .filter(models.Shift.start >= start)
        .filter(models.Shift.start < end)
        .order_by(models.Shift.start.asc())
        .all()
    )

    # Build calendar structure by weekday (0=Monday)
    calendar = {i: [] for i in range(7)}
    for s in assigned_shifts:
        weekday = s.start.weekday()
        calendar[weekday].append({
            "assignment_id": next(
                (a.id for a in s.assignments if a.user_id == user_id), None
            ),
            "shift_id": s.id,
            "postcode": s.postcode,
            "place_name": s.place_name,
            "start": s.start,
            "end": s.end,
            "is_recurring": s.is_recurring,
            "parent_id": s.parent_id
        })

    return {
        "user_id": user_id,
        "calendar": calendar
    }





#admin cancel a staff shift
@router.patch("/{shift_id}/unassign/{staff_id}")
def unassign_staff_from_shift(
    shift_id: int,
    staff_id: int,
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user)
):
    """
    Unassign (cancel) a staff from a shift and all child shifts of that shift.
    Only affects the specified staff.
    """

    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to carry out this operation"
        )

    # 1️⃣ Get the shift
    shift = db.query(models.Shift).filter(models.Shift.id == shift_id).first()
    if not shift:
        raise HTTPException(status_code=404, detail="Shift not found")

    # 2️⃣ Determine parent shift
    parent_id = shift.id if shift.parent_id is None else shift.parent_id

    # 3️⃣ Get all related shift IDs (parent + children)
    shift_ids = [parent_id]
    child_shifts = (
        db.query(models.Shift.id)
        .filter(models.Shift.parent_id == parent_id)
        .all()
    )
    shift_ids.extend([s.id for s in child_shifts])

    # 4️⃣ Cancel assignments instead of deleting
    updated_count = (
        db.query(models.ShiftAssignment)
        .filter(models.ShiftAssignment.shift_id.in_(shift_ids))
        .filter(models.ShiftAssignment.user_id == staff_id)
        .filter(models.ShiftAssignment.status.in_(["pending", "accepted"]))
        .update(
            {
                models.ShiftAssignment.status: "cancelled",
            },
            synchronize_session=False
        )
    )

    db.commit()
    if updated_count == 0:
        return {"message": "No active assignments found for this staff on this shift"}

    NotificationService.notify_single(
        user_id=staff_id,
        title="Shift Cancelled",
        body=(
            f"Your shift at {shift.place_name} {shift.place_name} has been Cancelled. Please check your updated schedule."
        ),
        data=None
    )

    return {
        "message": "shift Cancelled Successfully",
        "cancelled_assignments": updated_count
    }



#staff cancel shift
@router.put("/{shift_id}/cancel")
def staff_cancel_shift(
    shift_id: int,
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user)  # staff
):
    # 1️⃣ Get the shift
    shift = db.query(models.Shift).filter(models.Shift.id == shift_id).first()
    if not shift:
        raise HTTPException(status_code=404, detail="Shift not found")
    # 1️⃣ Ensure assignment exists
    assignment = (
        db.query(models.ShiftAssignment)
        .filter(models.ShiftAssignment.shift_id == shift_id)
        .filter(models.ShiftAssignment.user_id == current_user.id)
        .first()
    )

    admin = db.query(models.User).filter(models.User.role == "admin").order_by(models.User.id.asc()).first()

    if not assignment:
        raise HTTPException(status_code=404, detail="You are not assigned to this shift")

    # 2️⃣ Already cancelled?
    if assignment.status == "cancelled":
        return {"message": "Shift already cancelled"}

    # 3️⃣ Update status
    assignment.status = "cancelled"
    assignment.cancelled_at = datetime.utcnow()

    db.commit()
    
    # 4️⃣ Notify admin (optional)

    NotificationService.notify_single(user_id=admin.id, title="Clock In", body=f"{current_user._encrypted_full_name} cancelled their shift at {shift.postcode} {shift.place_name}", data=None)
    
    return {"message": "Shift successfully cancelled"}




#clock in here
@router.post("/clock-in")
async def clock_in(
    assign_id: int = Form(...),
    guard_lat: float = Form(...),
    guard_lon: float = Form(...),
    face: Optional[UploadFile] = File(None),
    db: Session = Depends(get_db), 
    current_user=Depends(get_current_user)
    ):
    shift_assigned = db.query(models.ShiftAssignment).filter(models.ShiftAssignment.id == assign_id, models.ShiftAssignment.user_id == current_user.id).first()
    existing_attendance = db.query(models.Attendance).filter(
        models.Attendance.assign_id == assign_id,
        models.Attendance.user_id == current_user.id
    ).first()

    #admin = db.query(models.User).filter(models.User.role == "admin").order_by(models.User.id.asc()).first()

    admins = (db.query(models.User).filter(models.User.role == "admin").all())

    pic = None
    if not shift_assigned:
        raise HTTPException(status_code=404, detail="Shift not found")
    
    if existing_attendance:
        raise HTTPException(
            status_code=400,
            detail="You have already clocked in for this shift and not clocked out.")
    try:
        shift_lat, shift_lon = shift_assigned.shift.latitude, shift_assigned.shift.longitude
        max_distance=settings.CLOCKIN_RADIUS_METERS
        print(settings.CLOCKIN_RADIUS_METERS)
        dist = haversine(float(guard_lat), float(guard_lon), float(shift_lat), float(shift_lon))

        if dist > max_distance:
            save_location_failure(db,user_id=current_user.id,staff_name=current_user.search_full_name,assign_id=assign_id,shift_location=f"{shift_assigned.shift.postcode} - {shift_assigned.shift.place_name}",
            shift_lat=shift_lat,
            shift_lon=shift_lon,
            guard_lat=guard_lat,
            guard_lon=guard_lon,
            distance_meters=dist,
            allowed_radius=settings.CLOCKIN_RADIUS_METERS,
            direction="clock_in",
            admins=admins,
            )
            raise ValueError(f"Too far from assigned location: {dist:.1f} meters")
        
        if face:
            pic = await file_uploader.save_encrypted_file(face, "face")
        else:
            print('No face detected')
        
        clock_in = models.Attendance(
            clock_in_time = datetime.now(timezone.utc),
            user_id = current_user.id,
            assign_id = assign_id,
            clock_in_lon  = guard_lon,
            clock_in_lat = guard_lat,
            face = pic if pic else None,
            status = 'ongoing'
        )

        shift_assigned.status = "ongoing"
        db.add(clock_in)
        db.commit()
        db.refresh(clock_in)
        for admin in admins:
            NotificationService.notify_single(user_id=admin.id, title="Clock In", body=f"{current_user.search_full_name} clocked in at {shift_assigned.shift.postcode} {shift_assigned.shift.place_name}",data=None)
        return {"Message": "Guard Clock in Successful"}
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))
    



#staff clock-out
@router.post("/clock-out")
def clock_out(
    data: schemas.ClockInData,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):
    attendance = db.query(models.Attendance).filter(
        models.Attendance.assign_id == data.assign_id,
        models.Attendance.user_id == current_user.id,
        models.Attendance.clock_in_time.isnot(None),
        models.Attendance.clock_out_time.is_(None),
        models.Attendance.status == "ongoing"
    ).first()

    admins = (db.query(models.User).filter(models.User.role == "admin").all())

    if not attendance:
        raise HTTPException(
            status_code=400,
            detail="No active attendance record found for clock-out."
        )

    shift_assignment = db.query(models.ShiftAssignment).filter(
        models.ShiftAssignment.id == data.assign_id,
        models.ShiftAssignment.user_id == current_user.id
    ).first()

    if not shift_assignment:
        raise HTTPException(status_code=404, detail="Shift assignment not found.")

    try:
        shift_lat = shift_assignment.shift.latitude
        shift_lon = shift_assignment.shift.longitude
        max_distance = settings.CLOCKIN_RADIUS_METERS
        dist = haversine(
            float(data.guard_lat),
            float(data.guard_lon),
            float(shift_lat),
            float(shift_lon)
        )

        if dist > max_distance:
            save_location_failure(db,user_id=current_user.id,staff_name=current_user.search_full_name,assign_id=data.assign_id,shift_location=f"{shift_assignment.shift.postcode} - {shift_assignment.shift.place_name}",
            shift_lat=shift_lat,
            shift_lon=shift_lon,
            guard_lat=data.guard_lat,
            guard_lon=data.guard_lon,
            distance_meters=dist,
            allowed_radius=settings.CLOCKIN_RADIUS_METERS,
            direction="clock_out",
            admins=admins,
            )
            raise ValueError(f"Too far from assigned location: {dist:.1f} meters")

        attendance.clock_out_time = datetime.now(timezone.utc)
        attendance.clock_out_lat = data.guard_lat
        attendance.clock_out_lon = data.guard_lon
        attendance.status = "completed"
        shift_assignment.status = "completed"
        db.commit()
        db.refresh(attendance)

        for admin in admins:
            NotificationService.notify_single(user_id=admin.id, title="Clock Out", body=f"{current_user.search_full_name} clocked out at {shift_assignment.shift.postcode} {shift_assignment.shift.place_name}",data=None)

        return {"message": "Clock-out successful"}
    except ValueError as ve:
        raise HTTPException(status_code=400, detail=str(ve))
    except Exception as e:
        db.rollback()
        raise HTTPException(status_code=500, detail="Clock-out failed.")
    




def save_location_failure(
    db: Session,
    *,
    user_id: int,
    staff_name: str,
    assign_id: int,
    shift_location: str,
    shift_lat: float,
    shift_lon: float,
    guard_lat: float,
    guard_lon: float,
    distance_meters: float,
    allowed_radius: float,
    direction: str,        # "clock_in" | "clock_out"
    admins: list,
) -> models.ClockLocationFailure:
    record = models.ClockLocationFailure(
        user_id=user_id,
        assign_id=assign_id,
        staff_name=staff_name,
        shift_location=shift_location,
        shift_lat=shift_lat,
        shift_lon=shift_lon,
        guard_lat=guard_lat,
        guard_lon=guard_lon,
        distance_meters=distance_meters,
        allowed_radius=allowed_radius,
        direction=direction,
    )
    db.add(record)
    db.commit()

    action = "clock in" if direction == "clock_in" else "clock out"
    for admin in admins:
        NotificationService.notify_single(
            user_id=admin.id,
            title="Location Failure",
            body=f"{staff_name} failed to {action} at {shift_location} — {distance_meters:.1f}m away (limit {allowed_radius:.0f}m)",
            data=None,
        )

        print('notification sent to admin')

    return record




from sqlalchemy import and_, or_




@router.put("/admin/edit_shift/{shift_id}")
def update_shift(
    shift_id: int,
    payload: schemas.ShiftUpdate,              # contains optional fields: place_name, address, postcode, company, start, end, etc.
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user)
):
    # --- auth ---
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Not authorized")

    # --- fetch parent shift ---
    shift = db.query(models.Shift).filter(models.Shift.id == shift_id).first()
    if not shift:
        raise HTTPException(status_code=404, detail="Shift not found")

    # save original parent times (used to compute deltas for children)
    orig_parent_start = shift.start
    orig_parent_end = shift.end

    # --- update parent fields (always allowed) ---

    if payload.description is not None:
        shift.description = payload.description

    # only overwrite start/end if provided in payload
    new_parent_start = payload.start if payload.start is not None else shift.start
    new_parent_end   = payload.end if payload.end is not None else shift.end

    # update times on parent if provided
    if payload.start is not None:
        shift.start = payload.start
    if payload.end is not None:
        shift.end = payload.end
    if payload.is_recurring is not None:
        shift.is_recurring = payload.is_recurring

    db.commit()
    db.refresh(shift)

    # -----------------------------------------------------
    # propagate changes to future children ONLY IF:
    #  - parent is recurring (shift.is_recurring == True)
    #  - and there are future children (child.start >= now)
    #  - and either metadata changed OR times changed
    # -----------------------------------------------------
    if shift.is_recurring:
        now = datetime.utcnow()

        # collect future children (never modify past child shifts)
        future_children = (
            db.query(models.Shift)
            .filter(models.Shift.parent_id == shift.id)
            .filter(models.Shift.start >= now)
            .all()
        )

        # If there are children, compute deltas relative to original parent times.
        # We only change child times if admin provided start/end in payload.
        for child in future_children:
            # apply metadata changes (always mirror metadata)
            if payload.place_name is not None:
                child.place_name = payload.place_name
            if payload.address is not None:
                child.address = payload.address
            if payload.postcode is not None:
                child.postcode = payload.postcode
            if payload.company is not None:
                child.company = payload.company

            # apply time shift only when admin provided either start or end in payload
            if payload.start is not None and payload.end is not None:
                # compute relative offset (child date offset relative to original parent)
                delta_start = child.start - orig_parent_start
                delta_end   = child.end   - orig_parent_end

                # new child times = new_parent_time + delta
                child.start = new_parent_start + delta_start
                child.end   = new_parent_end + delta_end

        db.commit()

    return {
        "message": "Shift updated successfully",
        "shift_id": shift.id,
        "recurring_applied": shift.is_recurring
    }






@router.post("/notify-staff")
def notify_staff(payload: schemas.SingleNotification):
    NotificationService.notify_single(
        user_id=payload.user_id,
        title=payload.title,
        body=payload.body,
        data=payload.data,
    )
    return {"message": "Notification scheduled"}


@router.post("/notify-single")
def notify_single(payload: schemas.SingleNotification):
    NotificationService.notify_single(
        user_id=payload.user_id,
        title=payload.title,
        body=payload.body,
        data=payload.data
    )
    return {"message": "Notification scheduled"}



@router.post("/notify-multiple")
def notify_multi(payload: schemas.MultiNotification):
    NotificationService.notify_multiple(
        user_ids=payload.user_ids,
        title=payload.title,
        body=payload.body,
        data=payload.data
    )
    return {"message": "Notifications scheduled"}




from datetime import datetime, timedelta, date



#admin to view all shifts
@router.get("/admin/shifts")
def get_shifts_by_date(
    request: Request,
    shift_date: date = Query(..., example="2026-01-12"),
    page: int = Query(1, ge=1),
    page_size: int = Query(100, ge=1, le=500),
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user)
):
    limit = page_size
    offset = (page - 1) * limit

        # --- auth ---
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Not authorized")


    base_query = (
        db.query(models.Shift)
        .filter(
            func.date(models.Shift.start) == shift_date

        )
        .order_by(models.Shift.start.asc(), models.Shift.id.asc())
    )

    total = base_query.count()

    shifts = (
        base_query
        .offset(offset)
        .limit(limit)
        .all()
    )

    def build_url(page_number: int):
        return str(
            request.url.include_query_params(page=page_number)
        )

    next_url = build_url(page + 1) if offset + limit < total else None
    prev_url = build_url(page - 1) if page > 1 else None

    return {
        "date": shift_date.isoformat(),
        "page": page,
        "page_size": limit,
        "total": total,
        "next": next_url,
        "previous": prev_url,
        "results": [
            {
                "id": s.id,
                "place_name": s.place_name,
                "company": s.company,
                "address": s.address,
                "postcode": s.postcode,
                "latitude": s.latitude,
                "longitude": s.longitude,
                "description": s.description,
                "picture": s.picture,
                "status": s.status,
                "start": s.start.isoformat(),
                "end": s.end.isoformat(),
                "created_by": s.created_by,
                "is_recurring": bool(s.is_recurring),
                "parent_id": s.parent_id,
            }
            for s in shifts
        ],
    }




@router.get("/admin/{shift_id}")
def get_shift_detail(
    shift_id: int,
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user)
):
    
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Not authorized")
    
    shift = (
        db.query(models.Shift)
        .filter(models.Shift.id == shift_id)
        .first()
    )

        # ---- 2. Query assigned users ----
    assignments = (
        db.query(models.ShiftAssignment)
        .filter(models.ShiftAssignment.shift_id == shift_id)
        .all()
    )

    assigned_users = []

    for assignment in assignments:
        user = assignment.user
        if user:

            # decrypt for display
            user.decrypt_all_fields()

            assigned_users.append({
                "user_id": user.id,
                "full_name": user.full_name,
                "phone": user.phone,
                "profile_pic": user.profile_pic
            })

    if not shift:
        raise HTTPException(status_code=404, detail="Shift not found")

    return {
        "id": shift.id,
        "place_name": shift.place_name,
        "address": shift.address,
        "picture": shift.picture,
        "company": shift.company,
        "postcode": shift.postcode,
        "status": shift.status,
        "description": shift.description,
        "picture": shift.picture,
        "latitude": shift.latitude,
        "longitude": shift.longitude,
        "start": shift.start.isoformat(),
        "end": shift.end.isoformat(),

        # Assignments
        "assignments": assigned_users
    }



@router.patch("/{shift_id}/admin-cancel")
def admin_cancel_shift(
    shift_id: int,
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user)
):
    
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Not authorized")
    
    # 1️⃣ Get shift
    shift = db.query(models.Shift).filter(models.Shift.id == shift_id).first()
    if not shift:
        raise HTTPException(status_code=404, detail="Shift not found")

    # 2️⃣ Already cancelled?
    if shift.status == "cancelled":
        return {"message": "Shift already cancelled"}

    # 3️⃣ Cancel shift
    shift.status = "cancelled"
    

    # 4️⃣ Cancel all assignments
    assignments = (
        db.query(models.ShiftAssignment)
        .filter(models.ShiftAssignment.shift_id == shift_id)
        .filter(models.ShiftAssignment.status != "cancelled")
        .all()
    )

    for assignment in assignments:
        assignment.status = "cancelled"

        # 🔔 Optional: notify staff individually
        NotificationService.notify_single(
            title="Shift Cancelled",
            body=f"Your shift at {shift.postcode} {shift.place_name} has been cancelled by admin",
            data={"shift_id": shift.id},
            user_id=assignment.user_id,
        )

    db.commit()

    return {
        "message": "Shift and all assignments successfully cancelled",
        "cancelled_assignments": len(assignments),
    }



@router.patch("/{assignment_id}/respond")
async def respond_to_shift_assignment(
    assignment_id: int,
    payload: schemas.ShiftResponseUpdate,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user),  # staff
):
    # 1️⃣ Find assignment (scoped to current user)
    assignment = (
        db.query(models.ShiftAssignment)
        .filter(
            models.ShiftAssignment.id == assignment_id,
            models.ShiftAssignment.user_id == current_user.id,
        )
        .first()
    )

    if not assignment:
        raise HTTPException(
            status_code=404,
            detail="Shift assignment not found"
        )

    # 2️⃣ Prevent invalid transitions
    if assignment.status == "cancelled":
        raise HTTPException(
            status_code=400,
            detail="This shift assignment has been cancelled"
        )

    if assignment.status == payload.response:
        return {
            "message": f"Shift already {payload.response}",
            "status": assignment.status,
        }

    # 3️⃣ Update status
    assignment.status = payload.response
    db.commit()
    db.refresh(assignment)


    admins = (db.query(models.User).filter(models.User.role == "admin").all())

    for admin in admins:
        NotificationService.notify_single(
            user_id=admin.id,
            title=f"Shift {payload.response}",
            body=(
                f"{current_user.search_full_name} "
                f"{payload.response} the shift at "
                f"{assignment.shift.place_name}"
            ),
            data={
                "assignment_id": assignment.id,
                "shift_id": assignment.shift_id,
            },
        )


        notification_data = {       
            "admin_id": admin.id,
            "type": f"Shift {payload.response}",
            "title": f"Shift {payload.response}",
            "body": f"{current_user.search_full_name} {payload.response} the shift at {assignment.shift.place_name}",
            "message": f"{current_user.search_full_name} {payload.response} the shift at {assignment.shift.place_name}"}

         # PUBLISH TO REDIS
        await publish_admin_notification(notification_data)

    return {
        "message": f"Shift {payload.response}",
        "status": assignment.status,
    }
 


@router.post("/admin/staff-clock-in")
async def admin_clock_in_staff(
    assign_id: int = Form(...),
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Admin access required")

    shift_assigned = db.query(models.ShiftAssignment).filter(
        models.ShiftAssignment.id == assign_id
    ).first()

    if not shift_assigned:
        raise HTTPException(status_code=404, detail="Shift not found")

    existing_attendance = db.query(models.Attendance).filter(
        models.Attendance.assign_id == assign_id
    ).first()

    if existing_attendance:
        raise HTTPException(status_code=400, detail="Staff has already clocked in for this shift")

    try:
        clock_in = models.Attendance(
            clock_in_time=datetime.now(timezone.utc),
            user_id=shift_assigned.user_id,  # derive from shift, not current_user
            assign_id=assign_id,
            status="ongoing"
        )

        shift_assigned.status = "ongoing"
        db.add(clock_in)
        db.commit()
        db.refresh(clock_in)

        NotificationService.notify_single(
            user_id=shift_assigned.user_id,
            title="Clocked In",
            body=f"An admin clocked you in at {shift_assigned.shift.postcode} {shift_assigned.shift.place_name}",
            data=None
        )
        return {"message": "Staff clocked in successfully by admin"}
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))




@router.post("/admin/staff-clock-out")
async def admin_clock_out_staff(
    assign_id: int = Form(...),
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Admin access required")

    shift_assigned = db.query(models.ShiftAssignment).filter(
        models.ShiftAssignment.id == assign_id
    ).first()

    if not shift_assigned:
        raise HTTPException(status_code=404, detail="Shift not found")

    attendance = db.query(models.Attendance).filter(
        models.Attendance.assign_id == assign_id
    ).first()

    if not attendance:
        raise HTTPException(status_code=404, detail="No clock-in record found for this shift")

    if attendance.clock_out_time:
        raise HTTPException(status_code=400, detail="Staff has already clocked out for this shift")

    try:
        attendance.clock_out_time = datetime.now(timezone.utc)
        attendance.status = "completed"
        shift_assigned.status = "completed"

        db.commit()
        db.refresh(attendance)

        NotificationService.notify_single(
            user_id=attendance.user_id,
            title="Clocked Out",
            body=f"An admin clocked you out at {shift_assigned.shift.postcode} {shift_assigned.shift.place_name}",
            data=None
        )

        return {"message": "Staff clocked out successfully by admin"}
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))


@router.put("/admin/attendance/{assign_id}")
async def admin_set_attendance(
    assign_id: int,
    payload: schemas.AdminAttendanceUpdateSchema,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user),
):
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Admin access required")

    shift_assigned = db.query(models.ShiftAssignment).filter(
        models.ShiftAssignment.id == assign_id
    ).first()
    if not shift_assigned:
        raise HTTPException(status_code=404, detail="Shift assignment not found")

    clock_in = payload.clock_in_time
    clock_out = payload.clock_out_time

    if clock_in and clock_in.tzinfo is None:
        clock_in = clock_in.replace(tzinfo=timezone.utc)
    if clock_out and clock_out.tzinfo is None:
        clock_out = clock_out.replace(tzinfo=timezone.utc)

    if clock_out and not clock_in:
        raise HTTPException(status_code=400, detail="Clock-in time is required when setting a clock-out time")
    if clock_in and clock_out and clock_out < clock_in:
        raise HTTPException(status_code=400, detail="Clock-out time cannot be earlier than clock-in time")

    attendance = db.query(models.Attendance).filter(
        models.Attendance.assign_id == assign_id
    ).first()

    if not clock_in and not clock_out:
        if attendance:
            db.delete(attendance)
        if shift_assigned.status in ("ongoing", "completed"):
            shift_assigned.status = "pending"
        db.commit()
        return {
            "message": "Attendance cleared",
            "clock_in_time": None,
            "clock_out_time": None,
            "status": shift_assigned.status,
        }

    new_status = "completed" if clock_out else "ongoing"
    if not attendance:
        attendance = models.Attendance(
            assign_id=assign_id,
            user_id=shift_assigned.user_id,
            clock_in_time=clock_in,
            clock_out_time=clock_out,
            status=new_status,
        )
        db.add(attendance)
    else:
        attendance.clock_in_time = clock_in
        attendance.clock_out_time = clock_out
        attendance.status = new_status

    shift_assigned.status = new_status
    db.commit()
    db.refresh(attendance)

    return {
        "message": "Attendance updated successfully",
        "clock_in_time": attendance.clock_in_time.isoformat() if attendance.clock_in_time else None,
        "clock_out_time": attendance.clock_out_time.isoformat() if attendance.clock_out_time else None,
        "status": shift_assigned.status,
    }
    





