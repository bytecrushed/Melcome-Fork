from pydantic import BaseModel, constr, condecimal, EmailStr, confloat, Field
from datetime import datetime
from datetime import date, time, datetime
from typing import Optional, List, Dict, Any
from enum import Enum



class ShiftAssign(BaseModel):
    guard_id: int
    post_name: str
    postcode: constr(min_length=5, max_length=10)


class ShiftOut(BaseModel):
    id: int
    guard_id: int
    post_name: str
    postcode: str
    lat: float
    lon: float
    clock_in_time: Optional[datetime]

    class Config:
        orm_mode = True

class ClockInData(BaseModel):
    assign_id: int
    user_id: int
    guard_lat: float
    guard_lon: float
    

class UserCreate(BaseModel):
    email: EmailStr

class UserTOAssign(BaseModel):
    shift_id: int


class UserTOAssignResponse(BaseModel):
    id: int
    profile_pic: str | None = None
    name: str
    license_type: Optional[str]

    class Config:
        orm_mode = True


class ShiftResponseUpdate(BaseModel):
    response: str  # accept or reject

class LoginInput(BaseModel):
    identifier: str  # email or username
    password: str
    user_token: Optional[str] = None
    user_os: Optional[str] = None


class RefreshInput(BaseModel):
    refresh_token: str



class ShiftBase(BaseModel):
    place_name: str
    address: Optional[str] = None
    company: Optional[str] = None
    postcode: str
    latitude: Optional[str] = None
    longitude: Optional[str] = None
    description: Optional[str] = None
    picture: Optional[str] = None
    face_validation: Optional[bool] = None
    start: datetime
    end: datetime
    created_by: Optional[int] = None
    is_recurring: bool = False


class ShiftCreate(ShiftBase):
    pass



class AssignedStaff(BaseModel):
    full_name: Optional[str]
    profile_pic: Optional[str]
    phone: Optional[str]

    class Config:
        orm_mode = True




class ShiftAssignmentOut(BaseModel):
    id: int
    user_id: int
    response: str
    active: bool
    assigned_at: datetime
    user: AssignedStaff   # Only these fields will be returned

    class Config:
        orm_mode = True




class ShiftDetails(ShiftBase):
    id: int
    assignments: List[ShiftAssignmentOut]

    class Config:
        orm_mode = True




class ShiftOut(ShiftBase):
    id: int
    parent_id: Optional[int] = None

    class Config:
        orm_mode = True


class ShiftAssignRequest(BaseModel):
    shift_id: int
    staff_ids: List[int]
    #assigned_by: int



class NotificationRequest(BaseModel):
    staff_ids: List[int]
    title: str
    message: str


# class UpdateShift(BaseModel):
#     shift_id: int
#     start: datetime
#     end: datetime


class AllShifts(BaseModel):
    id: int
    company: Optional[str] = None 
    place_name: str
    postcode: str
    start: Optional[datetime] 
    end: Optional[datetime]

    class Config:
        orm_mode = True


class ShiftAssignedResponse(BaseModel):
    id: int                      # from Shift
    assign_id: int                      # from Shift
    place_name: Optional[str]
    company: Optional[str]
    postcode: Optional[str]
    latitude: Optional[str]
    longitude: Optional[str]
    start: datetime
    end: datetime
    status: Optional[str]        # from ShiftAssignment

    clock_in_time: Optional[datetime] = None
    clock_out_time: Optional[datetime] = None
    attendance_status: Optional[str] = None  # from Attendance

    class Config:
        orm_mode = True


class UserDetail(BaseModel):
    id: int
    staff_id: str
    full_name: Optional[str]
    profile_pic: Optional[str]
    license_type: Optional[str]
    email: Optional[str]

    class Config:
        orm_mode = True


class PaginatedUserResponse(BaseModel):
    total: int
    page: int
    page_size: int
    has_next: bool
    next_url: Optional[str] = None
    previous_url: Optional[str] = None
    items: List[UserDetail]


class ShiftDetail(BaseModel):
    id: int
    place_name: str
    company: Optional[str]
    postcode: str
    latitude: Optional[str]
    longitude: Optional[str]
    start: datetime
    end: datetime

    class Config:
        orm_mode = True


class AttendanceDetail(BaseModel):
    id: int
    clock_in_time: Optional[datetime]
    clock_in_lat: Optional[float]
    clock_in_lon: Optional[float]
    clock_out_time: Optional[datetime]
    clock_out_lat: Optional[float]
    clock_out_lon: Optional[float]
    status: str
    checked: Optional[bool] = None

    class Config:
        orm_mode = True


class ShiftAssignmentDetail(BaseModel):
    assignment_id: int
    assigned_at: datetime
    response: Optional[str]
    status: Optional[str]
    user: UserDetail
    shift: ShiftDetail
    attendance: Optional[AttendanceDetail]

    class Config:
        orm_mode = True


class LocationBase(BaseModel):
    place_name: Optional[str] = None
    postcode: Optional[str] = None
    company: Optional[str] = None
    address: Optional[str] = None  # Make this Optional
    latitude: float
    longitude: float
    color: Optional[str] = None

class LocationCreate(LocationBase):
    pass



class LocationOut(BaseModel):
    id: int
    place_name: str
    postcode: str
    company: str
    picture: Optional[str] = None 
    address: Optional[str] = None  # Make this Optional
    latitude: float
    longitude: float
    color: Optional[str] = None
    class Config:
        orm_mode = True



class PaginatedLocations(BaseModel):
    total: int
    page: int
    page_size: int
    total_pages: int
    data: List[LocationOut]
    next_url: Optional[str] = None
    prev_url: Optional[str] = None






class PasswordChange(BaseModel):
    password: str




class UserResponse(BaseModel):
    # Basic info (all optional)
    id: Optional[int] = None
    staff_id: Optional[str] = None
    email: Optional[str] = None
    is_active: Optional[bool] = None
    role: Optional[str] = None
    profile_status: Optional[str] = None
    created_at: Optional[datetime] = None
    
    # Decrypted personal data
    full_name: Optional[str] = None
    prefered_name: Optional[str] = None
    dob: Optional[str] = None
    address: Optional[str] = None
    phone: Optional[str] = None
    ni: Optional[str] = None
    utr: Optional[str] = None
    share_code: Optional[str] = None
    emergency_cntat_name: Optional[str] = None
    emergency_cntact_num: Optional[str] = None
    
    # Non-sensitive fields
    badge: Optional[str] = None
    fcm_token: Optional[str] = None
    user_os: Optional[str] = None
    badge_exp: Optional[date] = None
    driving_status: Optional[str] = None
    has_other_job: Optional[bool] = None
    pension_payments: Optional[bool] = None
    job_circumstance: Optional[str] = None
    work_preference: Optional[str] = None
    license_type: Optional[str] = None
    relationship_wit_cntat: Optional[str] = None
    is_completed: bool
    default_pass_changed: Optional[bool] = None
    credit_check_consent: Optional[bool] = None
    history_confirmed: Optional[bool] = None
    h_s_policy: bool
    complaints_policy: Optional[bool] = None
    quality_policy: Optional[bool] = None
    
    # File paths
    badge_pic: Optional[str] = None
    profile_pic: Optional[str] = None
    identity: Optional[str] = None
    right_to_wrk: Optional[str] = None
    ni_utr: Optional[str] = None
    brit_share_id: Optional[str] = None
    cv: Optional[str] = None

    class Config:
        from_attributes = True





class NotificationBase(BaseModel):
    title: str = Field(..., max_length=255)
    message: str
    notification_type: str = "info"
    recipient_id: Optional[int] = None
    recipient_type: str = "user"
    data: Optional[Dict[str, Any]] = None

class NotificationCreate(NotificationBase):
    pass

class NotificationResponse(NotificationBase):
    id: int
    is_read: bool
    push_sent: bool
    push_success: bool
    created_at: datetime
    read_at: Optional[datetime]

    class Config:
        from_attributes = True

class NotificationUpdate(BaseModel):
    is_read: Optional[bool] = None

class NotificationStats(BaseModel):
    total: int
    unread: int
    read: int









class VerificationRequest(BaseModel):
    status: str
    subject: Optional[str] = None
    message: Optional[str] = None
    # File uploads
    badge_pic: Optional[bool] = None
    profile_pic: Optional[bool] = None
    identity: Optional[bool] = None
    ni_utr: Optional[bool] = None
    brit_share_id: Optional[bool] = None
    right_work: Optional[bool] = None
    cv: Optional[bool] = None
    declaration: Optional[bool] = None
    health_questionaire: Optional[bool] = None

    # Personal data
    full_name: Optional[bool] = None
    licence_type: Optional[bool] = None
    prefered_name: Optional[bool] = None
    address: Optional[bool] = None
    phone: Optional[bool] = None
    emergency_contact: Optional[bool] = None
    emergency_number: Optional[bool] = None
    badge: Optional[bool] = None
    relationship_wit_cntat: Optional[bool] = None
    badge_exp: Optional[bool] = None
    dob: Optional[bool] = None
    driving_status: Optional[bool] = None
    # Consent flags
    has_other_job: Optional[bool] = None
    pension_payment: Optional[bool] = None
    credit_check: Optional[bool] = None
    history_confirmed: Optional[bool] = None
    h_s_policy: Optional[bool] = None
    complaints_policy: Optional[bool] = None
    quality_policy: Optional[bool] = None
    # Other data
    job_circumstance: Optional[bool] = None
    work_preference: Optional[bool] = None
    ni: Optional[bool] = None
    utr: Optional[bool] = None
    share_code: Optional[bool] = None






class ShiftUpdate(BaseModel):
    start: Optional[datetime] = None
    end: Optional[datetime] = None
    description: Optional[str] = None
    is_recurring: Optional[bool] = None
    





class SingleNotification(BaseModel):
    user_id: int
    title: str
    body: str
    data: Optional[Dict] = None


class MultiNotification(BaseModel):
    user_ids: List[int]
    title: str
    body: str
    data: Optional[Dict] = None



# class IncidenceItem(BaseModel):
#     id: int
#     shift_id: int
#     place_name: str
#     profile_pic: Optional[str]
#     full_name: str
#     created_at: datetime

#     class Config:
#         orm_mode = True


# class PaginatedIncidences(BaseModel):
#     count: int
#     page: int
#     page_size: int
#     next: Optional[str]
#     previous: Optional[str]
#     results: List[IncidenceItem]


class NotificationRequestToAll(BaseModel):
    title: str
    message: str
    data: Optional[dict] = None  




class CreateRotaSchema(BaseModel):
    name: str
    week_start: date
    week_end: date

class CreateRotaShiftSchema(BaseModel):
    location_id: int
    description: str
    start: datetime
    end: datetime

class AssignStaffSchema(BaseModel):
    user_id: int

class AdminAttendanceUpdateSchema(BaseModel):
    clock_in_time: Optional[datetime] = None
    clock_out_time: Optional[datetime] = None