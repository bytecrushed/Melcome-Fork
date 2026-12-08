from sqladmin import Admin, ModelView
from fastapi import FastAPI, APIRouter, Form, Depends, Request, Response, HTTPException, status
from models import User, ClockLocationFailure, Shift, ShiftAssignment, Attendance, LocationTemplate, VerificationCheck, Notification, UserStatusHistory, Rota, RotaShift, RotaShiftStaff
from database import engine, get_db
from sqlalchemy.orm import Session
from passlib.context import CryptContext
from fastapi.responses import HTMLResponse, RedirectResponse
import models
from datetime import datetime, timedelta
from core.auth import verify_password, create_access_token
from sqladmin import Admin
from admin_auth import AdminAuth
from jose import jwt

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")


class UserAdmin(ModelView, model=User):
    column_list = [User.id, User.email, User.staff_id]
    column_searchable_list = [User.email, User.staff_id]
    column_sortable_list = [User.id, User.email]
    can_delete = True
    icon = "fa fa-user"


class NotificationAdmin(ModelView, model=Notification):
    column_list = [Notification.id, Notification.user_id, Notification.title, Notification.body]
    # column_searchable_list = [User.email, User.staff_id]
    # column_sortable_list = [User.id, User.email]
    can_delete = True
    icon = "fa fa-user"


class LocationAdmin(ModelView, model=LocationTemplate):
    column_list = [LocationTemplate.id, LocationTemplate.place_name, LocationTemplate.postcode, LocationTemplate.company]
    form_columns = [LocationTemplate.place_name, LocationTemplate.postcode, LocationTemplate.company, LocationTemplate.longitude, LocationTemplate.latitude]


class VerificationAdmin(ModelView, model=VerificationCheck):
    column_list = [VerificationCheck.id, VerificationCheck.user_id, VerificationCheck.checks, VerificationCheck.verified_by]
    




class UserStatusHistoryeAdmin(ModelView, model=UserStatusHistory):
    column_list = [UserStatusHistory.id, UserStatusHistory.user_id, UserStatusHistory.current_status, UserStatusHistory.reason, UserStatusHistory.old_status ]
    form_columns = [UserStatusHistory.id, UserStatusHistory.user_id, UserStatusHistory.current_status, UserStatusHistory.reason, UserStatusHistory.old_status ]



class ShiftAdmin(ModelView, model=Shift):
    column_list = [
        Shift.id,
        Shift.place_name,
        Shift.postcode,
        Shift.status,
        Shift.start,
        Shift.end,
        Shift.created_by
    ]

    column_labels = {
        Shift.id: "ID",
        Shift.place_name: "Place Name",
        Shift.postcode: "Postcode",
        Shift.status: "Status",
        Shift.start: "Start Time",
        Shift.end: "End Time",
        Shift.created_by: "Created By",
    }

    column_sortable_list = [ Shift.start, Shift.end]
    form_excluded_columns = [Shift.assignments]




class ShiftAssignmentAdmin(ModelView, model=ShiftAssignment):
    column_list = [
        ShiftAssignment.id,
        ShiftAssignment.shift_id,
        ShiftAssignment.user_id,
        ShiftAssignment.assigned_by,
        ShiftAssignment.assigned_at,
        ShiftAssignment.status
    ]

    column_labels = {
        ShiftAssignment.id: "ID",
        ShiftAssignment.shift_id: "Shift",
        ShiftAssignment.user_id: "User",
        ShiftAssignment.assigned_by: "Assigned By",
        ShiftAssignment.assigned_at: "Assigned At",
        ShiftAssignment.status: "Status",
    }

    column_sortable_list = [
        ShiftAssignment.assigned_at,
        ShiftAssignment.status,
    ]

    form_excluded_columns = [
        ShiftAssignment.shift,
        ShiftAssignment.user,
        ShiftAssignment.assigned_by_user
    ]



class AttendanceAdmin(ModelView, model=Attendance):
    column_list = [
        Attendance.id,
        Attendance.assign_id,
        Attendance.user_id,
        Attendance.clock_in_time,
        Attendance.clock_in_lat,
        Attendance.clock_in_lon,
        Attendance.clock_out_time,
        Attendance.clock_out_lat,
        Attendance.clock_out_lon,
        Attendance.status,
    ]

    column_searchable_list = [Attendance.user_id, Attendance.assign_id, Attendance.status]
    column_sortable_list = [Attendance.id, Attendance.clock_in_time, Attendance.clock_out_time]
    can_delete = True
    name = "Attendance"
    name_plural = "Attendances"
    icon = "fa-solid fa-calendar-check"


class ClockLocationFailureAdmin(ModelView, model=ClockLocationFailure):
    column_list = [ClockLocationFailure.id, ClockLocationFailure.assign_id, ClockLocationFailure.staff_name, ClockLocationFailure.shift_location, ClockLocationFailure.attempted_at]
    form_columns = [ClockLocationFailure.id, ClockLocationFailure.assign_id, ClockLocationFailure.staff_name, ClockLocationFailure.shift_location, ClockLocationFailure.attempted_at]


class RotaAdmin(ModelView, model=Rota):
    column_list = [Rota.id, Rota.name, Rota.week_start, Rota.week_end, Rota.status]
    form_columns = [Rota.name, Rota.week_start, Rota.week_end, Rota.status]


class RotaShiftAdmin(ModelView, model=RotaShift):
    column_list = [RotaShift.id, RotaShift.rota_id, RotaShift.location_id, RotaShift.start, RotaShift.end, RotaShift.description, RotaShift.status]
    form_columns = [RotaShift.id, RotaShift.rota_id, RotaShift.location_id, RotaShift.start, RotaShift.end, RotaShift.description, RotaShift.status]


class RotaShiftStaffAdmin(ModelView, model=RotaShiftStaff):
    column_list = [RotaShiftStaff.id, RotaShiftStaff.rota_shift_id, RotaShiftStaff.user_id, RotaShiftStaff.status]
    form_columns = [RotaShiftStaff.id, RotaShiftStaff.rota_shift_id, RotaShiftStaff.user_id, RotaShiftStaff.status]


def setup_admin(app: FastAPI):
    authentication_backend = AdminAuth(secret_key="SUPER_SECRET_ADMIN_KEY")

    admin = Admin(
    app,
    engine,
    authentication_backend=authentication_backend
    )

    #admin = Admin(app, engine)
    admin.add_view(UserAdmin)
    admin.add_view(ShiftAdmin)
    admin.add_view(ShiftAssignmentAdmin)
    admin.add_view(AttendanceAdmin)
    admin.add_view(LocationAdmin)
    admin.add_view(VerificationAdmin)
    admin.add_view(NotificationAdmin)
    admin.add_view(UserStatusHistoryeAdmin)
    admin.add_view(ClockLocationFailureAdmin)
    admin.add_view(RotaAdmin)
    admin.add_view(RotaShiftAdmin)
    admin.add_view(RotaShiftStaffAdmin)
    




