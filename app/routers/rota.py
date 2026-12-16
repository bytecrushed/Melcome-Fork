import copy
import sys
from pathlib import Path
# Add the parent directory (app) to Python path
app_dir = Path(__file__).resolve().parent.parent
sys.path.append(str(app_dir))
from fastapi import APIRouter, HTTPException, Depends, status, UploadFile, File, Form, Query, Request, BackgroundTasks
import schemas
from fastapi.responses import FileResponse
import models
from core.auth import get_current_user
import os
from database import get_db
from sqlalchemy.orm import Session, selectinload
from typing import List, Optional
from datetime import date
from sqlalchemy.orm.attributes import flag_modified
from notification_service import NotificationService
import calendar
from datetime import datetime, timezone
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session



# Create an instance of APIRouter
router = APIRouter(
    prefix="/rota",  # This prefix will be added to all routes in this router
    tags=["rota"],   # This groups all these routes under "rotas" in the docs
)


#create rota 
@router.post("/create-rota")
def create_rota(
    payload: schemas.CreateRotaSchema,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):
    rota = models.Rota(
        name=payload.name,
        week_start=payload.week_start,
        week_end=payload.week_end,
        created_by=current_user.id
    )

    db.add(rota)
    db.commit()
    db.refresh(rota)
    return rota



#create rota shift 
@router.post("/rotas/{rota_id}/shifts")
def create_rota_shift(
    rota_id: int,
    payload: schemas.CreateRotaShiftSchema,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):
    
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to carryout this operation"
        )

    rota_shift = models.RotaShift(
        rota_id=rota_id,
        location_id=payload.location_id,
        description = payload.description,
        start=payload.start,
        end=payload.end
    )

    db.add(rota_shift)
    db.commit()
    db.refresh(rota_shift)

    return rota_shift



#delete rota shift
@router.delete("/rota-shifts/{rota_shift_id}")
def delete_rota_shift(
    rota_shift_id: int,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to carryout this operation"
        )

    rota_shift = (
        db.query(models.RotaShift)
        .filter(models.RotaShift.id == rota_shift_id)
        .first()
    )

    if not rota_shift:
        raise HTTPException(
            status_code=404,
            detail="Rota shift not found."
        )

    rota = rota_shift.rota

    if rota.status == "published":
        raise HTTPException(
            status_code=400,
            detail="Cannot delete a published rota shift. Cancel the shift instead."
        )

    db.delete(rota_shift)
    db.commit()

    return {
        "message": "Rota shift deleted successfully."
    }



#assign staff to rota shift
@router.post("/rota-shifts/{rota_shift_id}/staff")
def assign_staff(
    rota_shift_id: int,
    payload: schemas.AssignStaffSchema,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):

    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to carry out this operation."
        )

    rota_shift = (
        db.query(models.RotaShift)
        .filter(models.RotaShift.id == rota_shift_id)
        .first()
    )

    if not rota_shift:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Rota shift not found."
        )

    existing_assignment = (
        db.query(models.RotaShiftStaff)
        .filter(
            models.RotaShiftStaff.rota_shift_id == rota_shift_id,
            models.RotaShiftStaff.user_id == payload.user_id,
            models.RotaShiftStaff.status != "cancelled"
        )
        .first()
    )

    if existing_assignment:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Staff member has already been assigned to this shift."
        )

    staff = models.RotaShiftStaff(
        rota_shift_id=rota_shift_id,
        user_id=payload.user_id
    )

    db.add(staff)
    db.commit()
    db.refresh(staff)

    return staff



@router.post("/{rota_id}/publish")
def publish_rota(
    rota_id: int,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):
    try:
        # ----------------------------
        # Get rota
        # ----------------------------
        rota = (
            db.query(models.Rota)
            .filter(models.Rota.id == rota_id)
            .first()
        )

        if not rota:
            raise HTTPException(
                status_code=404,
                detail="Rota not found."
            )

        # ----------------------------
        # Prevent duplicate publishing
        # ----------------------------
        if rota.status == "published":
            raise HTTPException(
                status_code=400,
                detail="This rota has already been published."
            )

        # ----------------------------
        # Publish every rota shift
        # ----------------------------
        for rota_shift in rota.shifts:

            # Ignore cancelled draft shifts
            if rota_shift.status == "cancelled":
                continue

            location = rota_shift.location

            # ----------------------------
            # Create live Shift
            # ----------------------------
            shift = models.Shift(
                place_name=location.place_name,
                company=location.company,
                address=location.address,
                postcode=location.postcode,
                latitude=location.latitude,
                longitude=location.longitude,
                description=rota_shift.description,
                picture=location.picture,
                start=rota_shift.start,
                end=rota_shift.end,
                created_by=current_user.id
            )
            db.add(shift)
            # Generates shift.id without committing
            db.flush()

            # ----------------------------
            # Create live assignments
            # ----------------------------
            for rota_staff in rota_shift.staff:

                if rota_staff.status == "cancelled":
                    continue

                assignment = models.ShiftAssignment(
                    shift_id=shift.id,
                    user_id=rota_staff.user_id,
                    assigned_by=current_user.id,
                    active=True,
                    status="pending",
                    assigned_at=datetime.utcnow()
                )

                db.add(assignment)
                NotificationService.notify_single(user_id=rota_staff.user_id, title="Shift Assigned", body=f"Shift assigned. check calender and respond immediately. Ignored shift will be assigned to other staff", data=None)

            # ----------------------------
            # Link draft shift to live shift
            # ----------------------------
            rota_shift.published_shift_id = shift.id
            rota_shift.status = "published"

        # ----------------------------
        # Mark rota published
        # ----------------------------
        rota.status = "published"

        # ----------------------------
        # Commit everything
        # ----------------------------
        db.commit()

        return {
            "message": "Rota published successfully."
        }

    except HTTPException:
        db.rollback()
        raise
    except Exception as e:
        db.rollback()

        raise HTTPException(
            status_code=500,
            detail=f"Failed to publish rota. {str(e)}"
        )


@router.post("/{rota_id}/unpublish")
def unpublish_rota(
    rota_id: int,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorised to carry out this operation."
        )

    try:
        rota = db.query(models.Rota).filter(models.Rota.id == rota_id).first()
        if not rota:
            raise HTTPException(status_code=404, detail="Rota not found.")

        if rota.status != "published":
            raise HTTPException(status_code=400, detail="This rota is not published.")

        published_ids = [rs.published_shift_id for rs in rota.shifts if rs.published_shift_id]
        if published_ids:
            has_attendance = (
                db.query(models.Attendance.id)
                .join(models.ShiftAssignment, models.Attendance.assign_id == models.ShiftAssignment.id)
                .filter(models.ShiftAssignment.shift_id.in_(published_ids))
                .first()
            )
            if has_attendance:
                raise HTTPException(
                    status_code=400,
                    detail="Cannot unpublish: staff have already clocked in on one or more shifts."
                )

            db.query(models.ShiftAssignment).filter(
                models.ShiftAssignment.shift_id.in_(published_ids)
            ).delete(synchronize_session=False)
            db.query(models.Shift).filter(
                models.Shift.id.in_(published_ids)
            ).delete(synchronize_session=False)

        for rs in rota.shifts:
            rs.published_shift_id = None
            if rs.status != "cancelled":
                rs.status = "planned"

        rota.status = "draft"
        db.commit()
        return {"message": "Rota unpublished successfully."}

    except HTTPException:
        db.rollback()
        raise
    except Exception as e:
        db.rollback()
        raise HTTPException(
            status_code=500,
            detail=f"Failed to unpublish rota: {str(e)}"
        )



#delete staff from rota shift
@router.delete("/rota-shifts/{rota_shift_id}/staff/{user_id}")
def remove_staff_from_draft(
    rota_shift_id: int,
    user_id: int,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):

    if current_user.role != "admin":
        raise HTTPException(
            status_code=403,
            detail="Not authorized."
        )

    rota_shift = (
        db.query(models.RotaShift)
        .filter(models.RotaShift.id == rota_shift_id)
        .first()
    )

    if not rota_shift:
        raise HTTPException(
            status_code=404,
            detail="Rota shift not found."
        )

    if rota_shift.rota.status == "published":
        raise HTTPException(
            status_code=400,
            detail="Cannot remove staff from a published rota. Use the unassign endpoint."
        )

    assignment = (
        db.query(models.RotaShiftStaff)
        .filter(
            models.RotaShiftStaff.rota_shift_id == rota_shift_id,
            models.RotaShiftStaff.user_id == user_id
        )
        .first()
    )

    if not assignment:
        raise HTTPException(
            status_code=404,
            detail="Staff is not assigned to this rota shift."
        )

    db.delete(assignment)
    db.commit()

    return {
        "message": "Staff removed from draft shift."
    }



#fetch rota with shifts and staff
@router.get("/rotas/{rota_id}")
def get_rota(
    rota_id: int,
    db: Session = Depends(get_db)
):

    rota = (
        db.query(models.Rota)
        .options(
            selectinload(models.Rota.shifts)
            .selectinload(models.RotaShift.location),

            selectinload(models.Rota.shifts)
            .selectinload(models.RotaShift.staff)
            .selectinload(models.RotaShiftStaff.user)
        )
        .filter(models.Rota.id == rota_id)
        .first()
    )

    if not rota:
        raise HTTPException(
            status_code=404,
            detail="Rota not found"
        )

    locations = []

    for rota_shift in rota.shifts:

        location_data = {
            "rota_shift_id": rota_shift.id,
            "published_shift_id": rota_shift.published_shift_id,

            "location": {
                "id": rota_shift.location.id,
                "place_name": rota_shift.location.place_name,
                "company": rota_shift.location.company,
                "address": rota_shift.location.address,
                "postcode": rota_shift.location.postcode,
                "latitude": rota_shift.location.latitude,
                "longitude": rota_shift.location.longitude,
                "picture": rota_shift.location.picture,
                "color": rota_shift.location.color
            },

            "start": rota_shift.start,
            "end": rota_shift.end,
            "description": rota_shift.description,
            "status": rota_shift.status,

            "staff": []
        }

        for staff in rota_shift.staff:

            location_data["staff"].append({

                "rota_staff_id": staff.id,

                "user": {
                    "id": staff.user.id,
                    "name": staff.user.full_name
                },

                "status": staff.status

            })

        locations.append(location_data)

    return {

        "id": rota.id,

        "name": rota.name,

        "status": rota.status,

        "week_start": rota.week_start,

        "week_end": rota.week_end,

        "locations": locations

    }


#fetch all rotas for a given month and year
@router.get("/rotas")
def get_rotas(
    year: int,
    month: int,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):

    if month < 1 or month > 12:
        raise HTTPException(
            status_code=400,
            detail="Invalid month."
        )

    first_day = date(year, month, 1)

    last_day = date(
        year,
        month,
        calendar.monthrange(year, month)[1]
    )

    rotas = (
        db.query(models.Rota)
        .filter(
            models.Rota.week_start >= first_day,
            models.Rota.week_start <= last_day
        )
        .order_by(models.Rota.week_start)
        .all()
    )

    results = []

    for rota in rotas:

        results.append({
            "id": rota.id,
            "name": rota.name,
            "status": rota.status,
            "week_start": rota.week_start,
            "week_end": rota.week_end
        })

    return results



#Add shift to published rota
@router.post("/published/rotas/{rota_id}/shifts")
def add_shift_to_published_rota(
    rota_id: int,
    payload: schemas.CreateRotaShiftSchema,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):

    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorised to carry out this operation."
        )

    try:
        # -----------------------------------------
        # Get rota
        # -----------------------------------------
        rota = (
            db.query(models.Rota)
            .filter(models.Rota.id == rota_id)
            .first()
        )

        if not rota:
            raise HTTPException(
                status_code=404,
                detail="Rota not found."
            )

        if rota.status != "published":
            raise HTTPException(
                status_code=400,
                detail="This endpoint can only be used for published rotas."
            )

        # -----------------------------------------
        # Get location
        # -----------------------------------------
        location = (
            db.query(models.LocationTemplate)
            .filter(
                models.LocationTemplate.id == payload.location_id
            )
            .first()
        )

        if not location:
            raise HTTPException(
                status_code=404,
                detail="Location not found."
            )

        # -----------------------------------------
        # Create live Shift
        # -----------------------------------------
        shift = models.Shift(

            place_name=location.place_name,
            company=location.company,
            address=location.address,
            postcode=location.postcode,
            latitude=location.latitude,
            longitude=location.longitude,
            description=payload.description,
            start=payload.start,
            end=payload.end,

            created_by=current_user.id
        )

        db.add(shift)

        # Generates shift.id
        db.flush()

        # -----------------------------------------
        # Create rota shift
        # -----------------------------------------
        rota_shift = models.RotaShift(

            rota_id=rota.id,

            location_id=location.id,

            start=payload.start,

            end=payload.end,

            status="published",

            published_shift_id=shift.id

        )

        db.add(rota_shift)

        db.commit()

        db.refresh(rota_shift)

        return {

            "message": "Shift added successfully.",

            "rota_shift_id": rota_shift.id,

            "shift_id": shift.id

        }

    except HTTPException:

        db.rollback()
        raise

    except Exception as e:

        db.rollback()

        raise HTTPException(
            status_code=500,
            detail=str(e)
        )


#Assign staff to published rota shift
@router.post("/published/rota-shifts/{rota_shift_id}/staff")
def assign_staff_to_published_shift(
    rota_shift_id: int,
    payload: schemas.AssignStaffSchema,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):

    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorised to carry out this operation."
        )

    try:

        # -------------------------------------------------------
        # Get rota shift
        # -------------------------------------------------------
        rota_shift = (
            db.query(models.RotaShift)
            .filter(models.RotaShift.id == rota_shift_id)
            .first()
        )

        if not rota_shift:
            raise HTTPException(
                status_code=404,
                detail="Rota shift not found."
            )

        # -------------------------------------------------------
        # Ensure rota is published
        # -------------------------------------------------------
        if rota_shift.rota.status != "published":
            raise HTTPException(
                status_code=400,
                detail="This endpoint can only be used for published rotas."
            )

        # -------------------------------------------------------
        # Cannot assign to cancelled shift
        # -------------------------------------------------------
        if rota_shift.status == "cancelled":
            raise HTTPException(
                status_code=400,
                detail="Cannot assign staff to a cancelled shift."
            )

        # -------------------------------------------------------
        # Verify staff exists
        # -------------------------------------------------------
        user = (
            db.query(models.User)
            .filter(models.User.id == payload.user_id)
            .first()
        )

        if not user:
            raise HTTPException(
                status_code=404,
                detail="Staff member not found."
            )

        # -------------------------------------------------------
        # Prevent duplicate rota assignment
        # -------------------------------------------------------
        existing_rota_assignment = (
            db.query(models.RotaShiftStaff)
            .filter(
                models.RotaShiftStaff.rota_shift_id == rota_shift.id,
                models.RotaShiftStaff.user_id == payload.user_id,
                models.RotaShiftStaff.status != "cancelled"
            )
            .first()
        )

        if existing_rota_assignment:
            raise HTTPException(
                status_code=400,
                detail="Staff member is already assigned to this rota shift."
            )

        # -------------------------------------------------------
        # Get live shift
        # -------------------------------------------------------
        shift = (
            db.query(models.Shift)
            .filter(
                models.Shift.id == rota_shift.published_shift_id
            )
            .first()
        )

        if not shift:
            raise HTTPException(
                status_code=404,
                detail="Published shift not found."
            )

        # -------------------------------------------------------
        # Prevent duplicate live assignment
        # -------------------------------------------------------
        existing_shift_assignment = (
            db.query(models.ShiftAssignment)
            .filter(
                models.ShiftAssignment.shift_id == shift.id,
                models.ShiftAssignment.user_id == payload.user_id,
                models.ShiftAssignment.active == True
            )
            .first()
        )

        if existing_shift_assignment:
            raise HTTPException(
                status_code=400,
                detail="Staff member is already assigned to this shift."
            )

        # -------------------------------------------------------
        # Create rota assignment
        # -------------------------------------------------------
        rota_staff = models.RotaShiftStaff(
            rota_shift_id=rota_shift.id,
            user_id=payload.user_id,
            status="assigned"
        )

        db.add(rota_staff)

        # -------------------------------------------------------
        # Create live assignment
        # -------------------------------------------------------
        assignment = models.ShiftAssignment(
            shift_id=shift.id,
            user_id=payload.user_id,
            assigned_by=current_user.id,
            status="pending",
            active=True
        )

        db.add(assignment)

        db.commit()

        db.refresh(rota_staff)

        return {
            "message": "Staff assigned successfully.",
            "rota_shift_staff_id": rota_staff.id,
            "shift_assignment_id": assignment.id
        }

    except HTTPException:
        db.rollback()
        raise

    except Exception as e:
        db.rollback()

        raise HTTPException(
            status_code=500,
            detail=f"Failed to assign staff. {str(e)}"
        )

#Edit draft/unpublished rota shift
@router.put("/rota-shifts/{rota_shift_id}")
def edit_draft_rota_shift(
    rota_shift_id: int,
    payload: schemas.ShiftUpdate,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorised to carry out this operation."
        )
    rota_shift = (
        db.query(models.RotaShift)
        .filter(models.RotaShift.id == rota_shift_id)
        .first()
    )
    if not rota_shift:
        raise HTTPException(status_code=404, detail="Rota shift not found.")

    if payload.start is not None:
        rota_shift.start = payload.start
    if payload.end is not None:
        rota_shift.end = payload.end
    if payload.description is not None:
        rota_shift.description = payload.description

    db.commit()
    db.refresh(rota_shift)
    return {
        "rota_shift_id": rota_shift.id,
        "start": rota_shift.start,
        "end": rota_shift.end,
        "description": rota_shift.description,
    }


#Edit published rota shift
@router.put("/published/rota-shifts/{rota_shift_id}")
def edit_published_rota_shift(
    rota_shift_id: int,
    payload: schemas.ShiftUpdate,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorised to carry out this operation."
        )
    try:
        # ---------------------------------------
        # Get rota shift
        # ---------------------------------------
        rota_shift = (
            db.query(models.RotaShift)
            .filter(
                models.RotaShift.id == rota_shift_id
            )
            .first()
        )

        if not rota_shift:
            raise HTTPException(
                status_code=404,
                detail="Rota shift not found."
            )

        # ---------------------------------------
        # Ensure rota is published
        # ---------------------------------------
        if rota_shift.rota.status != "published":
            raise HTTPException(
                status_code=400,
                detail="This endpoint can only edit published rota shifts."
            )

        # ---------------------------------------
        # Get live shift
        # ---------------------------------------
        shift = (
            db.query(models.Shift)
            .filter(
                models.Shift.id == rota_shift.published_shift_id
            )
            .first()
        )

        if not shift:
            raise HTTPException(
                status_code=404,
                detail="Published shift not found."
            )

        # ---------------------------------------
        # Update rota shift
        # ---------------------------------------

        if payload.start:
            rota_shift.start = payload.start
            shift.start = payload.start
        if payload.end:
            rota_shift.end = payload.end
            shift.end = payload.end

        if payload.description:
            rota_shift.description = payload.description
            shift.description = payload.description

        # ---------------------------------------
        # Update live shift
        # ---------------------------------------
        
        
        db.commit()

        db.refresh(rota_shift)

        return {

            "message": "Published shift updated successfully.",

            "rota_shift_id": rota_shift.id,

            "shift_id": shift.id

        }

    except HTTPException:

        db.rollback()
        raise

    except Exception as e:

        db.rollback()

        raise HTTPException(
            status_code=500,
            detail=str(e)
        )


#Cancel published rota shift
@router.patch("/published/rota-shifts/{rota_shift_id}/cancel")
def cancel_published_rota_shift(
    rota_shift_id: int,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):

    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorised to carry out this operation."
        )

    try:

        # ---------------------------------------------------
        # Get rota shift
        # ---------------------------------------------------
        rota_shift = (
            db.query(models.RotaShift)
            .filter(
                models.RotaShift.id == rota_shift_id
            )
            .first()
        )

        if not rota_shift:
            raise HTTPException(
                status_code=404,
                detail="Rota shift not found."
            )

        # ---------------------------------------------------
        # Ensure rota has been published
        # ---------------------------------------------------
        rota = rota_shift.rota

        if rota.status != "published":
            raise HTTPException(
                status_code=400,
                detail="This endpoint is only available for published rotas."
            )

        # ---------------------------------------------------
        # Already cancelled?
        # ---------------------------------------------------
        if rota_shift.status == "cancelled":
            raise HTTPException(
                status_code=400,
                detail="Shift has already been cancelled."
            )

        # ---------------------------------------------------
        # Find live shift
        # ---------------------------------------------------
        shift = (
            db.query(models.Shift)
            .filter(
                models.Shift.id == rota_shift.published_shift_id
            )
            .first()
        )

        if not shift:
            raise HTTPException(
                status_code=404,
                detail="Published shift not found."
            )

        # ---------------------------------------------------
        # Cancel rota shift
        # ---------------------------------------------------
        rota_shift.status = "cancelled"

        # ---------------------------------------------------
        # Cancel live shift
        # ---------------------------------------------------
        shift.status = "cancelled"

        # ---------------------------------------------------
        # Cancel rota staff assignments
        # ---------------------------------------------------
        for rota_staff in rota_shift.staff:

            if rota_staff.status != "cancelled":
                rota_staff.status = "cancelled"

        # ---------------------------------------------------
        # Cancel live shift assignments
        # ---------------------------------------------------
        for assignment in shift.assignments:

            assignment.status = "cancelled"
            assignment.active = False

        db.commit()

        return {

            "message": "Shift cancelled successfully.",

            "rota_shift_id": rota_shift.id,

            "shift_id": shift.id

        }

    except HTTPException:

        db.rollback()
        raise

    except Exception as e:

        db.rollback()

        raise HTTPException(
            status_code=500,
            detail=f"Failed to cancel shift. {str(e)}"
        )


#unassign staff from published rota shift
@router.patch("/published/rota-shifts/{rota_shift_id}/staff/{user_id}/cancel")
def cancel_staff_assignment_from_published_shift(
    rota_shift_id: int,
    user_id: int,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):

    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorised to carry out this operation."
        )

    try:
        # -------------------------------------------------------
        # Get rota shift
        # -------------------------------------------------------
        rota_shift = (
            db.query(models.RotaShift)
            .filter(models.RotaShift.id == rota_shift_id)
            .first()
        )

        if not rota_shift:
            raise HTTPException(
                status_code=404,
                detail="Rota shift not found."
            )

        # -------------------------------------------------------
        # Ensure rota is published
        # -------------------------------------------------------
        if rota_shift.rota.status != "published":
            raise HTTPException(
                status_code=400,
                detail="This endpoint is only available for published rotas."
            )

        # -------------------------------------------------------
        # Cannot modify cancelled shift
        # -------------------------------------------------------
        if rota_shift.status == "cancelled":
            raise HTTPException(
                status_code=400,
                detail="Cannot modify a cancelled shift."
            )

        # -------------------------------------------------------
        # Find rota staff assignment
        # -------------------------------------------------------
        rota_staff = (
            db.query(models.RotaShiftStaff)
            .filter(
                models.RotaShiftStaff.rota_shift_id == rota_shift.id,
                models.RotaShiftStaff.user_id == user_id
            )
            .first()
        )

        if not rota_staff:
            raise HTTPException(
                status_code=404,
                detail="Staff member is not assigned to this rota shift."
            )

        if rota_staff.status == "cancelled":
            raise HTTPException(
                status_code=400,
                detail="Staff assignment has already been cancelled."
            )

        # -------------------------------------------------------
        # Get live shift
        # -------------------------------------------------------
        shift = (
            db.query(models.Shift)
            .filter(
                models.Shift.id == rota_shift.published_shift_id
            )
            .first()
        )

        if not shift:
            raise HTTPException(
                status_code=404,
                detail="Published shift not found."
            )

        # -------------------------------------------------------
        # Find live assignment
        # -------------------------------------------------------
        assignment = (
            db.query(models.ShiftAssignment)
            .filter(
                models.ShiftAssignment.shift_id == shift.id,
                models.ShiftAssignment.user_id == user_id,
                models.ShiftAssignment.active == True
            )
            .first()
        )

        if not assignment:
            raise HTTPException(
                status_code=404,
                detail="Active shift assignment not found."
            )

        # -------------------------------------------------------
        # Cancel rota assignment
        # -------------------------------------------------------
        rota_staff.status = "cancelled"

        # -------------------------------------------------------
        # Cancel live assignment
        # -------------------------------------------------------
        assignment.status = "cancelled"
        assignment.active = False

        db.commit()

        return {
            "message": "Staff assignment cancelled successfully.",
            "rota_shift_id": rota_shift.id,
            "shift_id": shift.id,
            "user_id": user_id
        }

    except HTTPException:
        db.rollback()
        raise

    except Exception as e:
        db.rollback()

        raise HTTPException(
            status_code=500,
            detail=f"Failed to cancel staff assignment. {str(e)}"
        )




#delete rota draft
@router.delete("/rotas/{rota_id}")
def delete_rota(
    rota_id: int,
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):

    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorised to carry out this operation."
        )

    try:

        # -----------------------------------------
        # Get rota
        # -----------------------------------------
        rota = (
            db.query(models.Rota)
            .filter(models.Rota.id == rota_id)
            .first()
        )

        if not rota:
            raise HTTPException(
                status_code=404,
                detail="Rota not found."
            )

        # -----------------------------------------
        # Prevent deletion after publication
        # -----------------------------------------
        if rota.status == "published":
            raise HTTPException(
                status_code=400,
                detail="Published rotas cannot be deleted."
            )

        # -----------------------------------------
        # Delete draft rota
        # -----------------------------------------
        db.delete(rota)

        db.commit()

        return {
            "message": "Draft rota deleted successfully."
        }

    except HTTPException:
        db.rollback()
        raise

    except Exception as e:

        db.rollback()

        raise HTTPException(
            status_code=500,
            detail=f"Failed to delete rota. {str(e)}"
        )