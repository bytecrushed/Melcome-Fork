from sqlalchemy.ext.mutable import MutableDict
from sqlalchemy import (
    Boolean,
    Column,
    Date,
    DateTime,
    Float,
    ForeignKey,
    Index,
    Integer,
    JSON,
    String,
    Text,
    Time,
    UniqueConstraint,
)
from sqlalchemy.orm import relationship
from sqlalchemy.ext.declarative import declarative_base
from datetime import datetime, timezone
from sqlalchemy.sql import func
from sqlalchemy import *


Base = declarative_base()


def utc_now():
    return datetime.now(timezone.utc)



class User(Base):
    __tablename__ = "users"
    id = Column(Integer, primary_key=True, index=True)
    staff_id = Column(String, unique=True, index=True, nullable=False)

    # Encrypted database columns
    _encrypted_full_name = Column('full_name', String, nullable=True)
    _encrypted_prefered_name = Column('prefered_name', String, nullable=True)
    _encrypted_dob = Column('dob', String, nullable=True)
    _encrypted_address = Column('address', String, nullable=True)
    _encrypted_phone = Column('phone', String, nullable=True)
    _encrypted_ni = Column('ni', String, nullable=True)
    _encrypted_utr = Column('utr', String, nullable=True)
    _encrypted_share_code = Column('share_code', String, nullable=True)
    _encrypted_emergency_cntact_num = Column('emergency_cntact_num', String, nullable=True)
    _encrypted_emergency_cntat_name = Column('emergency_cntat_name', String, nullable=True)

    # ... [all your other non-sensitive fields remain the same] ...
    password_hash = Column(String, nullable=True)
    email = Column(String, unique=True)
    is_active = Column(Boolean, default=False)
    role = Column(String, default="guard")
    profile_status = Column(String, default="pending")
    badge = Column(String, nullable=True)
    fcm_token = Column(String, nullable=True)
    search_full_name = Column(String, index=True)
    user_os = Column(String, nullable=True)
    badge_exp = Column(Date, nullable=True)
    badge_pic = Column(String, nullable=True)

    declaration = Column(String, nullable=True)
    health_questionaire = Column(String, nullable=True)
    complaints_policiy_doc = Column(String, nullable=True)
    environmental_policy = Column(String, nullable=True)
    data_protection_policy = Column(String, nullable=True)
    quality_policy_doc = Column(String, nullable=True)
    health_safety_policy = Column(String, nullable=True)


    identity = Column(String, nullable=True)
    driving_status = Column(String)
    has_other_job = Column(Boolean, default=False, nullable=True)
    pension_payments = Column(Boolean, default=False, nullable=True)
    job_circumstance = Column(String, nullable=True)
    work_preference = Column(String, nullable=True)
    profile_pic = Column(String, nullable=True)
    right_to_wrk = Column(String, nullable=True)
    ni_utr = Column(String, nullable=True)
    license_type = Column(String, nullable=True)
    brit_share_id = Column(String, nullable=True)
    relationship_wit_cntat = Column(String, nullable=True)
    is_completed = Column(Boolean, default=False)
    default_pass_changed = Column(Boolean, default=False, nullable=True)
    first_login_at = Column(DateTime(timezone=True), nullable=True)
    cv = Column(String, nullable=True)
    credit_check_consent = Column(Boolean, default=False, nullable=True)
    history_confirmed = Column(Boolean, default=False, nullable=True)
    h_s_policy = Column(Boolean, default=False)
    complaints_policy = Column(Boolean, default=False, nullable=True)
    quality_policy = Column(Boolean, default=False, nullable=True)
    
    created_at = Column(DateTime(timezone=True),server_default=func.now()
)

    verification_checks = relationship(
    "VerificationCheck",
    foreign_keys="[VerificationCheck.user_id]",
    backref="user",
    passive_deletes=True,)  # IMPORTANT: tells SQLAlchemy not to emit extra DELETE statements



    # CORRECTED property getters/setters
    @property
    def full_name(self):
        from core.encryption import encryption_service
        return encryption_service.decrypt_string(self._encrypted_full_name) if self._encrypted_full_name else None
    
    @full_name.setter
    def full_name(self, value):
        from core.encryption import encryption_service
        self._encrypted_full_name = encryption_service.encrypt_string(value) if value else None

    @property
    def prefered_name(self):
        from core.encryption import encryption_service
        return encryption_service.decrypt_string(self._encrypted_prefered_name) if self._encrypted_prefered_name else None
    
    @prefered_name.setter
    def prefered_name(self, value):
        from core.encryption import encryption_service
        self._encrypted_prefered_name = encryption_service.encrypt_string(value) if value else None

    @property
    def dob(self):
        from core.encryption import encryption_service
        decrypted = encryption_service.decrypt_string(self._encrypted_dob) if self._encrypted_dob else None
        return decrypted
    
    @dob.setter
    def dob(self, value):
        from core.encryption import encryption_service
        self._encrypted_dob = encryption_service.encrypt_string(str(value)) if value else None

    @property
    def address(self):
        from core.encryption import encryption_service
        return encryption_service.decrypt_string(self._encrypted_address) if self._encrypted_address else None
    
    @address.setter
    def address(self, value):
        from core.encryption import encryption_service
        self._encrypted_address = encryption_service.encrypt_string(value) if value else None

    @property
    def phone(self):
        from core.encryption import encryption_service
        return encryption_service.decrypt_string(self._encrypted_phone) if self._encrypted_phone else None
    
    @phone.setter
    def phone(self, value):
        from core.encryption import encryption_service
        self._encrypted_phone = encryption_service.encrypt_string(value) if value else None

    @property
    def ni(self):
        from core.encryption import encryption_service
        return encryption_service.decrypt_string(self._encrypted_ni) if self._encrypted_ni else None
    
    @ni.setter
    def ni(self, value):
        from core.encryption import encryption_service
        self._encrypted_ni = encryption_service.encrypt_string(value) if value else None

    @property
    def utr(self):
        from core.encryption import encryption_service
        return encryption_service.decrypt_string(self._encrypted_utr) if self._encrypted_utr else None

    @utr.setter
    def utr(self, value):
        from core.encryption import encryption_service
        self._encrypted_utr = encryption_service.encrypt_string(value) if value else None

    @property
    def share_code(self):
        from core.encryption import encryption_service
        return encryption_service.decrypt_string(self._encrypted_share_code) if self._encrypted_share_code else None

    @share_code.setter
    def share_code(self, value):
        from core.encryption import encryption_service
        self._encrypted_share_code = encryption_service.encrypt_string(value) if value else None

    @property
    def emergency_cntat_name(self):
        from core.encryption import encryption_service
        return encryption_service.decrypt_string(self._encrypted_emergency_cntat_name) if self._encrypted_emergency_cntat_name else None

    @emergency_cntat_name.setter
    def emergency_cntat_name(self, value):
        from core.encryption import encryption_service
        self._encrypted_emergency_cntat_name = encryption_service.encrypt_string(value) if value else None

    @property
    def emergency_cntact_num(self):
        from core.encryption import encryption_service
        return encryption_service.decrypt_string(self._encrypted_emergency_cntact_num) if self._encrypted_emergency_cntact_num else None

    @emergency_cntact_num.setter
    def emergency_cntact_num(self, value):

        from core.encryption import encryption_service
        self._encrypted_emergency_cntact_num = encryption_service.encrypt_string(value) if value else None


    def decrypt_all_fields(self):
        """Force decryption of all encrypted fields"""
        fields_to_decrypt = [
            'full_name', 'prefered_name', 'dob', 'address', 'phone', 
            'ni', 'utr', 'share_code', 'emergency_cntat_name', 'emergency_cntact_num'
        ]
        
        for field in fields_to_decrypt:
            # Access each property to trigger decryption
            getattr(self, field)




class Rota(Base):
    __tablename__ = "rotas"

    id = Column(Integer, primary_key=True)
    name = Column(String, nullable=False)
    week_start = Column(Date, nullable=False)
    week_end = Column(Date, nullable=False)

    status = Column(
        String,
        default="draft"
    )
    # draft
    # published

    created_by = Column(
        Integer,
        ForeignKey("users.id", ondelete="CASCADE")
    )

    created_at = Column(
        DateTime(timezone=True),
        server_default=func.now()
    )

    shifts = relationship(
        "RotaShift",
        back_populates="rota",
        cascade="all, delete-orphan"
    )


class RotaShift(Base):
    __tablename__ = "rota_shifts"

    id = Column(Integer, primary_key=True)
    
    rota_id = Column(
        Integer,
        ForeignKey("rotas.id", ondelete="CASCADE")
    )

    location_id = Column(
        Integer,
        ForeignKey("location_templates.id")
    )

    start = Column(
        DateTime(timezone=True),
        nullable=False
    )

    end = Column(
        DateTime(timezone=True),
        nullable=False
    )

    description = Column(Text, nullable=True)

    status = Column(
        String,
        default="planned"
    )
    # planned
    # published
    # cancelled

    published_shift_id = Column(
        Integer,
        ForeignKey("shifts.id"),
        nullable=True
    )

    rota = relationship(
        "Rota",
        back_populates="shifts"
    )

    location = relationship(
        "LocationTemplate"
    )

    staff = relationship(
        "RotaShiftStaff",
        back_populates="rota_shift",
        cascade="all, delete-orphan"
    )


class RotaShiftStaff(Base):
    __tablename__ = "rota_shift_staff"
    id = Column(Integer, primary_key=True)

    rota_shift_id = Column(
        Integer,
        ForeignKey("rota_shifts.id", ondelete="CASCADE")
    )

    user_id = Column(
        Integer,
        ForeignKey("users.id")
    )

    status = Column(
        String,
        default="assigned"
    )
    # assigned
    # cancelled

    rota_shift = relationship(
        "RotaShift",
        back_populates="staff"
    )

    user = relationship("User")




class Shift(Base):
    __tablename__ = "shifts"
    id = Column(Integer, primary_key=True)
    place_name = Column(String, nullable=False)
    address = Column(String, nullable=True)
    company = Column(String, nullable=True)
    postcode = Column(String, nullable=False)
    status = Column(String, nullable=True)
    picture = Column(String, nullable=True)
    description = Column(Text, nullable=True)
    face_validation = Column(Boolean, default=False)
    latitude = Column(String, nullable=True)
    is_recurring = Column(Boolean, default=False)
    longitude = Column(String, nullable=True)

    start = Column(DateTime(timezone=True), nullable=False)
    end = Column(DateTime(timezone=True), nullable=False)

    #start = Column(DateTime, default=datetime.utcnow)
    #end = Column(DateTime, default=datetime.utcnow)
    created_by = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"))
    assignments = relationship("ShiftAssignment", back_populates="shift", cascade="all, delete-orphan")

    # Recurrence
    parent_id = Column(Integer, ForeignKey("shifts.id"), nullable=True)
    parent = relationship("Shift", remote_side=[id], backref="children")
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    


class ShiftAssignment(Base):
    __tablename__ = "shift_assignments"
    id = Column(Integer, primary_key=True)
    shift_id = Column(Integer, ForeignKey("shifts.id", ondelete="CASCADE"))
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"))
    assigned_at = Column(DateTime(timezone=True),server_default=func.now())
    assigned_by = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"))
    shift = relationship("Shift", back_populates="assignments")
    status = Column(String, default="pending")
    user = relationship("User", foreign_keys=[user_id], backref="assignments")
    assigned_by_user = relationship("User", foreign_keys=[assigned_by])
    active = Column(Boolean, default=True) 



class Attendance(Base):
    __tablename__ = "attendances"
    id = Column(Integer, primary_key=True)
    assign_id = Column(Integer, ForeignKey("shift_assignments.id", ondelete="CASCADE"))
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"))
    clock_in_time = Column(DateTime(timezone=True), nullable=True)
    clock_in_lat = Column(Float, nullable=True)
    clock_in_lon = Column(Float, nullable=True)
    clock_out_time = Column(DateTime(timezone=True), nullable=True)
    clock_out_lat = Column(Float, nullable=True)
    clock_out_lon = Column(Float, nullable=True)
    face = Column(String, nullable=True)
    status = Column(String, default="pending")  # pending, completed, missed, etc.
    checked = Column(Boolean, default=False)


class LocationTemplate(Base):
    __tablename__ = "location_templates"
    id = Column(Integer, primary_key=True)
    place_name = Column(String)
    company = Column(String)
    address = Column(String)
    picture = Column(String, nullable=True)
    postcode = Column(String)
    latitude = Column(Float)
    longitude = Column(Float)
    color = Column(String, nullable=True)


class WorkArea(Base):
    __tablename__ = "work_area"
    id = Column(Integer, primary_key=True)
    area = Column(String)



class VerificationCheck(Base):
    __tablename__ = "verification_checks"
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    verified_by = Column(
        Integer,
        ForeignKey("users.id", ondelete="SET NULL"),
        nullable=True
    )
    


    checks = Column(MutableDict.as_mutable(JSON), default=lambda: {
        "badge_pic": {"submitted": False, "verified": False},
        "profile_pic": {"submitted": False, "verified": False},
        "identity": {"submitted": False, "verified": False},
        "ni_utr": {"submitted": False, "verified": False},
        "brit_share_id": {"submitted": False, "verified": False},
        "right_to_wrk": {"submitted": False, "verified": False},
        "cv": {"submitted": False, "verified": False},
        "full_name": {"submitted": False, "verified": False},
        "prefered_name": {"submitted": False, "verified": False},
        "address": {"submitted": False, "verified": False},
        "phone": {"submitted": False, "verified": False},
        "emergency_contact": {"submitted": False, "verified": False},
        "emergency_number": {"submitted": False, "verified": False},
        "ni": {"submitted": False, "verified": False},
        "utr": {"submitted": False, "verified": False},
        "share_code": {"submitted": False, "verified": False},
        "dob": {"submitted": False, "verified": False},
        "licence_type": {"submitted": False, "verified": False},
        "badge": {"submitted": False, "verified": False},
        "badge_exp": {"submitted": False, "verified": False},
        "driving_status": {"submitted": False, "verified": False},
        "job_circumstance": {"submitted": False, "verified": False},
        "work_preference": {"submitted": False, "verified": False},
        "relationship_wit_cntat": {"submitted": False, "verified": False},
        "has_other_job": {"submitted": False, "verified": False},
        "pension_payment": {"submitted": False, "verified": False},
        "credit_check": {"submitted": False, "verified": False},
        "history_confirmed": {"submitted": False, "verified": False},
        "h_s_policy": {"submitted": False, "verified": False},
        "quality_policy": {"submitted": False, "verified": False},
        "complaints_policy": {"submitted": False, "verified": False},
        "declaration": {"submitted": False, "verified": False},
        "health_questionaire": {"submitted": False, "verified": False},
        "complaints_policiy_doc": {"submitted": False, "verified": False},
        "environmental_policy": {"submitted": False, "verified": False},
        "data_protection_policy": {"submitted": False, "verified": False},
        "quality_policy_doc": {"submitted": False, "verified": False},
        "health_safety_policy": {"submitted": False, "verified": False},
        })
    
    is_current = Column(Boolean, default=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now())



class Notification(Base):
    __tablename__ = "notifications"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, index=True)  # link to your user table
    title = Column(String, nullable=False)
    body = Column(String, nullable=False)
    data = Column(JSON, nullable=True)
    is_read = Column(Boolean, default=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())


class PushNotificationOutbox(Base):
    __tablename__ = "push_notification_outbox"
    __table_args__ = (
        Index("ix_push_notification_outbox_ready", "status", "available_at"),
        UniqueConstraint(
            "notification_id",
            name="uq_push_notification_outbox_notification_id",
        ),
    )

    id = Column(Integer, primary_key=True)
    notification_id = Column(
        Integer,
        ForeignKey("notifications.id", ondelete="CASCADE"),
        nullable=False,
    )
    status = Column(
        String(16), nullable=False, default="pending", server_default="pending"
    )
    attempts = Column(Integer, nullable=False, default=0, server_default="0")
    available_at = Column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    locked_until = Column(DateTime(timezone=True), nullable=True)
    lock_token = Column(String(36), nullable=True)
    last_error = Column(String(64), nullable=True)
    created_at = Column(
        DateTime(timezone=True), nullable=False, server_default=func.now()
    )
    completed_at = Column(DateTime(timezone=True), nullable=True)


class UserStatusHistory(Base):
    __tablename__ = "user_status_history"
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(ForeignKey("users.id"), nullable=False)
    old_status = Column(String, nullable=False)
    current_status = Column(String, nullable=False)
    reason = Column(Text, nullable=True)
    changed_by = Column(ForeignKey("users.id"), nullable=True)  # HR/Admin
    changed_at = Column(DateTime(timezone=True), server_default=func.now())




class ClockLocationFailure(Base):
    __tablename__ = "clock_in_location_failures"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    assign_id = Column(Integer, ForeignKey("shift_assignments.id"), nullable=False)
    staff_name = Column(String, nullable=False)
    shift_location = Column(String, nullable=False)
    shift_lat = Column(Float, nullable=False)
    shift_lon = Column(Float, nullable=False)
    guard_lat = Column(Float, nullable=False)
    guard_lon = Column(Float, nullable=False)
    distance_meters = Column(Float, nullable=False)
    allowed_radius = Column(Float, nullable=False)
    direction = Column(String, nullable=False)  # "clock_in" | "clock_out"
    attempted_at = Column(DateTime(timezone=True), server_default=func.now())




