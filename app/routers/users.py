
import copy
import logging
import sys
from pathlib import Path
# Add the parent directory (app) to Python path
app_dir = Path(__file__).resolve().parent.parent
sys.path.append(str(app_dir))
from fastapi import APIRouter, HTTPException, Depends, status, UploadFile, File, Form, Query, Request, BackgroundTasks
import schemas
from fastapi.responses import FileResponse, Response
import models
from core.auth import get_current_user, generate_random_password, generate_unique_staff_id, verify_password, create_access_token, create_refresh_token, REFRESH_SECRET_KEY, ALGORITHM
from mail_utils import EmailDeliveryError, register_email, reset_password_email
from passlib.hash import bcrypt
from uuid import uuid4
import os
from jose import JWTError, jwt
from database import get_db
from sqlalchemy.orm import Session
from sqlalchemy import and_, func, or_
from typing import List, Optional
from datetime import date
from core.file_upload import file_uploader
from core.encryption import encryption_service
from sqlalchemy.orm.attributes import flag_modified
from notification_service import NotificationService


# Create an instance of APIRouter
router = APIRouter(
    prefix="/users",  # This prefix will be added to all routes in this router
    tags=["users"],   # This groups all these routes under "users" in the docs
)
logger = logging.getLogger(__name__)


def _is_pending_invite(user: models.User) -> bool:
    return (
        user.first_login_at is None
        and user.default_pass_changed is not True
        and user.is_active is not True
        and (
            user.profile_status == "invited"
            or (
                user.profile_status == "pending"
                and user.full_name is None
            )
        )
    )


@router.post("/create-user")
async def admin_create_user(user: schemas.UserCreate, db: Session = Depends(get_db), current_user: models.User = Depends(get_current_user)):

    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to perform this operation"
        )

    existing = db.query(models.User).filter(
        func.lower(models.User.email) == user.email.lower()
    ).first()
    if existing and not _is_pending_invite(existing):
        raise HTTPException(status_code=400, detail="Email already registered")

    password = generate_random_password()
    hashed_password = bcrypt.hash(password)
    if existing:
        invite = existing
    else:
        staff_id = f"GUARD-{generate_unique_staff_id(db)}"
        invite = models.User(
            email=user.email,
            password_hash=hashed_password,
            staff_id=staff_id,
            profile_status="invited",
        )
        db.add(invite)
        db.commit()
        db.refresh(invite)

    try:
        await register_email(invite.email, invite.staff_id, password)
    except EmailDeliveryError as exc:
        logger.exception("Registration email delivery failed")
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail="The invitation email could not be sent. The invite remains pending; try sending it again.",
        ) from exc

    if existing:
        existing.password_hash = hashed_password
        existing.profile_status = "invited"
        db.commit()

    return {"msg": "Invitation email accepted for delivery"}


@router.post("/create-user/manual")
async def admin_create_user_manual(
    user: schemas.UserCreate,
    response: Response,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to perform this operation",
        )

    existing = db.query(models.User).filter(
        func.lower(models.User.email) == user.email.lower()
    ).first()
    if existing and not _is_pending_invite(existing):
        raise HTTPException(status_code=400, detail="Email already registered")

    password = generate_random_password(length=12)
    if existing:
        invite = existing
    else:
        invite = models.User(
            email=user.email,
            staff_id=f"GUARD-{generate_unique_staff_id(db)}",
            profile_status="invited",
        )
        db.add(invite)

    invite.password_hash = bcrypt.hash(password)
    invite.default_pass_changed = False
    invite.is_active = False
    invite.profile_status = "invited"
    db.commit()
    db.refresh(invite)

    response.headers["Cache-Control"] = "no-store"
    response.headers["Pragma"] = "no-cache"
    return {
        "email": invite.email,
        "staff_id": invite.staff_id,
        "temporary_password": password,
        "delivery_method": "manual",
    }


@router.post("/login")
def login_user(data: schemas.LoginInput, db: Session = Depends(get_db)):
    #user = db.query(models.User).filter((models.User.email == data.identifier) | (models.User.staff_id == data.identifier)).first()

    user = (db.query(models.User).filter(or_(func.lower(models.User.email) == data.identifier.lower(),models.User.staff_id == data.identifier,)).first())

    if not user or not verify_password(data.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid credentials"
        )
    access_token = create_access_token(data={"sub": str(user.id)})
    refresh_token = create_refresh_token(data={"sub": str(user.id)})

    # Update only the fields that were actually provided.
    # A web sign-in by a non-admin must not overwrite the device/push token
    # registered by their mobile app.
    is_web_staff_login = data.user_os == "web" and user.role != "admin"
    if data.user_os is not None and not is_web_staff_login:
        user.user_os = data.user_os
    if data.user_token is not None and not is_web_staff_login:
        user.fcm_token = data.user_token
    if user.first_login_at is None:
        user.first_login_at = models.utc_now()
        if user.profile_status == "invited":
            user.profile_status = "pending"

    _ = user.full_name
    _ = user.prefered_name
    _ = user.dob
    _ = user.address
    _ = user.phone
    _ = user.ni
    _ = user.utr
    _ = user.share_code
    _ = user.emergency_cntat_name
    _ = user.emergency_cntact_num

    decrypted = {
        "full_name":user.full_name,
        "emergency_cntact_name":user.emergency_cntat_name,
        "emergency_cntact_num":user.emergency_cntact_num,
        "share_code": user.share_code,
        "ni": user.ni,
        "prefered_name": user.prefered_name,
        "dob": user.dob,
        "address": user.address,
        "phone": user.phone,
        "utr": user.utr
    }

    db.commit()
    db.refresh(user)

            # Get or create verification check
    verification = db.query(models.VerificationCheck).filter(
        models.VerificationCheck.user_id == user.id,
        models.VerificationCheck.is_current == True
    ).first()

    return {
        "access_token": access_token, 
        "refresh_token": refresh_token, 
        "token_type": "bearer", 
        "user_id":user.id, 
        "role":user.role,
        "full_name": user.full_name,
        "pic":user.profile_pic,
        "updated_password":user.default_pass_changed,
        "is_active":user.is_active,
        "profile_status":user.profile_status,
        "verification":verification,
        "user":decrypted
        }


@router.post("/refresh", response_model=dict)
def refresh_token(payload: schemas.RefreshInput):
    try:
        decoded = jwt.decode(payload.refresh_token, REFRESH_SECRET_KEY, algorithms=[ALGORITHM])
        user_id = decoded.get("sub")
        if user_id is None:
            raise HTTPException(status_code=401, detail="Invalid refresh token")
        access_token = create_access_token({"sub": user_id})
        return {"access_token": access_token, "token_type": "bearer"}
    except JWTError:
        raise HTTPException(status_code=403, detail="Invalid or expired refresh token")
    

@router.put("/change-password/{user_id}")
async def change_password(
    user_id: int,
    request: schemas.PasswordChange,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    if current_user.id != user_id and current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to change this password"
        )

    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=400, detail="User Not Found")
    
    hashed_password = bcrypt.hash(request.password)
    user.password_hash = hashed_password
    user.default_pass_changed = True
    db.commit()
    db.refresh(user)

    return {"msg": "Password Updated Successfully"}



@router.post("/reset-password")
async def reset_password(user: schemas.UserCreate, db: Session = Depends(get_db)):

    staff = db.query(models.User).filter(models.User.email == user.email).first()

    if staff:
        password = generate_random_password()
        hashed_password = bcrypt.hash(password)
        staff.password_hash = hashed_password
        db.commit()
        db.refresh(staff)
        try:
            await reset_password_email(staff.email, staff.staff_id, password)
        except EmailDeliveryError as exc:
            logger.exception("Password reset email delivery failed")
            raise HTTPException(
                status_code=status.HTTP_502_BAD_GATEWAY,
                detail="The password reset email could not be sent.",
            ) from exc
        return {"msg": "Password reset email sent"}
    else:
        return {"msg": "Registered email not found"}



#staff update/send profile details
@router.put("/update/{user_id}", status_code=status.HTTP_200_OK)
async def update_user_profile(
    user_id: int,
    # File uploads
    badge_pic: Optional[UploadFile] = File(None),
    profile_pic: Optional[UploadFile] = File(None),
    identity: Optional[UploadFile] = File(None),
    ni_utr: Optional[UploadFile] = File(None),
    brit_share_id: Optional[UploadFile] = File(None),
    right_work: Optional[UploadFile] = File(None),
    cv: Optional[UploadFile] = File(None),


    # File policies
    declaration: Optional[UploadFile] = File(None),
    health_questionaire: Optional[UploadFile] = File(None),
    complaints_policiy_doc: Optional[str] = Form(None),
    environmental_policy: Optional[str] = Form(None),
    data_protection_policy: Optional[str] = Form(None),
    quality_policy_doc: Optional[str] = Form(None),
    health_safety_policy: Optional[str] = Form(None),


    # Personal data (will be encrypted)
    full_name: Optional[str] = Form(None),
    license_type: Optional[str] = Form(None),
    prefered_name: Optional[str] = Form(None),
    address: Optional[str] = Form(None),
    phone: Optional[str] = Form(None),
    emergency_contact: Optional[str] = Form(None),
    emergency_number: Optional[str] = Form(None),
    badge: Optional[str] = Form(None),
    relationship_wit_cntat: Optional[str] = Form(None),
    badge_exp: Optional[date] = Form(None),
    dob: Optional[date] = Form(None),
    driving_status: Optional[str] = Form(None),

    # Consent flags
    has_other_job: Optional[bool] = Form(None),
    pension_payment: Optional[bool] = Form(None),
    credit_check: Optional[bool] = Form(None),
    history_confirmed: Optional[bool] = Form(None),
    h_s_policy: Optional[bool] = Form(None),
    complaints_policy: Optional[bool] = Form(None),
    quality_policy: Optional[bool] = Form(None),

    # Other data
    job_circumstance: Optional[str] = Form(None),
    work_preference: Optional[str] = Form(None),
    ni: Optional[str] = Form(None),
    utr: Optional[str] = Form(None),
    share_code: Optional[str] = Form(None),
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """
    GDPR-compliant user profile update endpoint.
    Encrypts sensitive personal data at the application level.
    """
    # Authorization check
    if current_user.id != user_id and current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to update this profile"
        )
    
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found"
        )
    
    # Lock profile from updates while under review
    if user.profile_status == "reviewing":
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Profile is under review and cannot be updated at this time"
        )

    admins = (db.query(models.User).filter(models.User.role == "admin").all())
   
    # Get or create verification check
    verification = db.query(models.VerificationCheck).filter(
        models.VerificationCheck.user_id == user_id,
        models.VerificationCheck.is_current == True
    ).first()

    if not verification:
        print('no initial verification record for user')
        verification = models.VerificationCheck(user_id=user_id)
        db.add(verification)
        db.commit()
        db.refresh(verification)
    
    try:
        updated_fields = []
        #checks = verification.checks.copy()
        checks = copy.deepcopy(verification.checks)
        # Process file uploads with encryption

        checks["profile_pic"]["submitted"] = True
        checks["profile_pic"]["verified"] = True

        if badge_pic:
            user.badge_pic = await file_uploader.save_encrypted_file(badge_pic, "badge_pic")
            checks["badge_pic"]["submitted"] = True
            checks["badge_pic"]["verified"] = False
            updated_fields.append("badge_pic")
           
        
        if profile_pic:
            user.profile_pic = await file_uploader.save_encrypted_file(profile_pic, "profile_pic")
            checks["profile_pic"]["submitted"] = True
            checks["profile_pic"]["verified"] = False
            updated_fields.append("profile_pic")
            
        
        if identity:
            user.identity = await file_uploader.save_encrypted_file(identity, "identity")
            checks["identity"]["submitted"] = True
            checks["identity"]["verified"] = False
            updated_fields.append("identity")
        
        
        if ni_utr:
            user.ni_utr = await file_uploader.save_encrypted_file(ni_utr, "ni_utr")
            checks["ni_utr"]["submitted"] = True
            checks["ni_utr"]["verified"] = False
            updated_fields.append("ni_utr")
        
        
        if brit_share_id:
            user.brit_share_id = await file_uploader.save_encrypted_file(brit_share_id, "brit_share_id")
            checks["brit_share_id"]["submitted"] = True
            checks["brit_share_id"]["verified"] = False
            updated_fields.append("brit_share_id")
        
        if right_work:
            user.right_to_wrk = await file_uploader.save_encrypted_file(right_work, "right_to_wrk")
            checks["right_to_wrk"]["submitted"] = True
            checks["right_to_wrk"]["verified"] = False
            updated_fields.append("right_to_wrk")
        
        if cv:
            user.cv = await file_uploader.save_encrypted_file(cv, "cv")
            checks["cv"]["submitted"] = True
            checks["cv"]["verified"] = False
            updated_fields.append("cv")


        if declaration:
            user.declaration = await file_uploader.save_encrypted_file(declaration, "declaration")
            checks["declaration"]["submitted"] = True
            checks["declaration"]["verified"] = False
            updated_fields.append("declaration")



        if health_questionaire:
            user.health_questionaire = await file_uploader.save_encrypted_file(health_questionaire, "health_questionaire")
            checks["health_questionaire"]["submitted"] = True
            checks["health_questionaire"]["verified"] = False
            updated_fields.append("health_questionaire")


        
        if complaints_policiy_doc:
            checks["complaints_policiy_doc"]["submitted"] = True
            checks["complaints_policiy_doc"]["verified"] = True
            updated_fields.append("complaints_policiy_doc")


        if environmental_policy:
            checks["environmental_policy"]["submitted"] = True
            checks["environmental_policy"]["verified"] = True
            updated_fields.append("environmental_policy")

                
        if data_protection_policy:
            checks["data_protection_policy"]["submitted"] = True
            checks["data_protection_policy"]["verified"] = True
            updated_fields.append("data_protection_policy")


        if quality_policy_doc:
            checks["quality_policy_doc"]["submitted"] = True
            checks["quality_policy_doc"]["verified"] = True
            updated_fields.append("quality_policy_doc")


        if health_safety_policy:
            checks["health_safety_policy"]["submitted"] = True
            checks["health_safety_policy"]["verified"] = True
            updated_fields.append("health_safety_policy")




        # Update encrypted personal data fields
        if full_name is not None:
            user.full_name = full_name  # Uses property setter for encryption
            user.search_full_name = full_name
            checks["full_name"]["submitted"] = True
            checks["full_name"]["verified"] = False
            updated_fields.append("full_name")

        
        if prefered_name is not None:
            user.prefered_name = prefered_name
            checks["prefered_name"]["submitted"] = True
            checks["prefered_name"]["verified"] = False
            updated_fields.append("prefered_name")

        
        if address is not None:
            user.address = address
            checks["address"]["submitted"] = True
            checks["address"]["verified"] = False
            updated_fields.append("address")

        
        if phone is not None:
            user.phone = phone
            checks["phone"]["submitted"] = True
            checks["phone"]["verified"] = False
            updated_fields.append("phone")

        
        if emergency_contact is not None:
            user.emergency_cntat_name = emergency_contact
            checks["emergency_contact"]["submitted"] = True
            checks["emergency_contact"]["verified"] = False
            updated_fields.append("emergency_contact")

        
        if emergency_number is not None:
            user.emergency_cntact_num = emergency_number
            checks["emergency_number"]["submitted"] = True
            checks["emergency_number"]["verified"] = False
            updated_fields.append("emergency_number")

        
        if ni is not None:
            user.ni = ni
            checks["ni"]["submitted"] = True
            checks["ni"]["verified"] = False
            updated_fields.append("ni")

        
        if utr is not None:
            user.utr = utr
            checks["utr"]["submitted"] = True
            checks["utr"]["verified"] = False
            updated_fields.append("utr")

        
        if share_code is not None:
            user.share_code = share_code
            checks["share_code"]["submitted"] = True
            checks["share_code"]["verified"] = False
            updated_fields.append("share_code")


        
        if dob is not None:
            user.dob = dob.isoformat() if isinstance(dob, date) else str(dob)
            checks["dob"]["submitted"] = True
            checks["dob"]["verified"] = False
            updated_fields.append("dob")


        # Update non-sensitive fields
        if license_type is not None:
            user.license_type = license_type
            checks["licence_type"]["submitted"] = True
            checks["licence_type"]["verified"] = False
            print('licence submitted')
            updated_fields.append("license_type")

        
        if badge is not None:
            user.badge = badge
            checks["badge"]["submitted"] = True
            checks["badge"]["verified"] = False
            updated_fields.append("badge")

        
        if badge_exp is not None:
            user.badge_exp = badge_exp
            checks["badge_exp"]["submitted"] = True
            checks["badge_exp"]["verified"] = False
            updated_fields.append("badge_exp")


        
        if driving_status is not None:
            user.driving_status = driving_status
            checks["driving_status"]["submitted"] = True
            checks["driving_status"]["verified"] = False
            updated_fields.append("driving_status")


        
        if job_circumstance is not None:
            user.job_circumstance = job_circumstance
            checks["job_circumstance"]["submitted"] = True
            checks["job_circumstance"]["verified"] = False
            updated_fields.append("job_circumstance")


        
        if work_preference is not None:
            user.work_preference = work_preference
            checks["work_preference"]["submitted"] = True
            checks["work_preference"]["verified"] = False
            updated_fields.append("work_preference")


        
        if has_other_job is not None:
            user.has_other_job = has_other_job
            checks["has_other_job"]["submitted"] = True
            checks["has_other_job"]["verified"] = False
            updated_fields.append("has_other_job")


        
        if pension_payment is not None:
            user.pension_payments = pension_payment
            checks["pension_payment"]["submitted"] = True
            checks["pension_payment"]["verified"] = False
            updated_fields.append("pension_payment")

        
        if credit_check is not None:
            user.credit_check_consent = credit_check
            checks["credit_check"]["submitted"] = True
            checks["credit_check"]["verified"] = False
            updated_fields.append("credit_check")


        
        if history_confirmed is not None:
            user.history_confirmed = history_confirmed
            checks["history_confirmed"]["submitted"] = True
            checks["history_confirmed"]["verified"] = False
            updated_fields.append("history_confirmed")


        
        if h_s_policy is not None:
            user.h_s_policy = h_s_policy
            checks["h_s_policy"]["submitted"] = True
            checks["h_s_policy"]["verified"] = False
            updated_fields.append("h_s_policy")

        
        if quality_policy is not None:
            user.quality_policy = quality_policy
            checks["quality_policy"]["submitted"] = True
            checks["quality_policy"]["verified"] = False
            updated_fields.append("quality_policy")


        
        if complaints_policy is not None:
            user.complaints_policy = complaints_policy
            checks["complaints_policy"]["submitted"] = True
            checks["complaints_policy"]["verified"] = False
            updated_fields.append("complaints_policy")

        
        if relationship_wit_cntat is not None:
            user.relationship_wit_cntat = relationship_wit_cntat
            checks["relationship_wit_cntat"]["submitted"] = True
            checks["relationship_wit_cntat"]["verified"] = False
            updated_fields.append("relationship_wit_cntat")


        

        # Update profile status
        user.profile_status = "reviewing"

        flag_modified(verification, "checks")
        verification.checks = checks
        #flag_modified(verification, "checks")
        
        db.commit()
        db.refresh(user)
        db.refresh(verification)

        for admin in admins:
            NotificationService.notify_single(user_id=admin.id, title="Staff Verification", body="Check pending staff profile for verification",data=None)

        return {
            "message": "Profile updated successfully",
            "status": "reviewing",
            "user_id": user.id,
            "submitted_fields": updated_fields
        }

    except HTTPException:
        db.rollback()
        raise
    except Exception as e:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Profile update failed: {str(e)}"
        )
    


@router.put("/verify/{user_id}", status_code=status.HTTP_200_OK)
async def verify_user_profile(
    user_id: int,
    verification_data: schemas.VerificationRequest,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """
    GDPR-compliant user profile update endpoint.
    Encrypts sensitive personal data at the application level.
    """
    # Authorization check
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to update this profile"
        )
    
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found"
        )
    
    # Get or create verification check
    verification = db.query(models.VerificationCheck).filter(
        models.VerificationCheck.user_id == user_id,
        models.VerificationCheck.is_current == True
    ).first()

    if not verification:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Verification record not found"
            )

    try:
        verified_fields = []
        checks = copy.deepcopy(verification.checks)

        FIELD_MAP = {
            "badge_pic": "badge_pic",
            "profile_pic": "profile_pic",
            "identity": "identity",
            "ni_utr": "ni_utr",
            "brit_share_id": "brit_share_id",
            "right_work": "right_to_wrk",
            "cv": "cv",
            "full_name": "full_name",
            "prefered_name": "prefered_name",
            "address": "address",
            "phone": "phone",
            "emergency_contact": "emergency_contact",
            "emergency_number": "emergency_number",
            "ni": "ni",
            "utr": "utr",
            "share_code": "share_code",
            "dob": "dob",
            "licence_type": "licence_type",
            "badge": "badge",
            "badge_exp": "badge_exp",
            "driving_status": "driving_status",
            "job_circumstance": "job_circumstance",
            "work_preference": "work_preference",
            "has_other_job": "has_other_job",
            "pension_payment": "pension_payment",
            "credit_check": "credit_check",
            "history_confirmed": "history_confirmed",
            "h_s_policy": "h_s_policy",
            "quality_policy": "quality_policy",
            "complaints_policy": "complaints_policy",
            "relationship_wit_cntat": "relationship_wit_cntat",
            "declaration": "declaration",
            "health_questionaire": "health_questionaire",
        }

        for request_field, checks_key in FIELD_MAP.items():
            value = getattr(verification_data, request_field, None)
            if value is None:
                continue
            if value == True:
                checks[checks_key]["submitted"] = True
                checks[checks_key]["verified"] = True
                verified_fields.append(checks_key)
            elif value == False:
                if not checks[checks_key].get("verified"):

                    checks[checks_key]["verified"] = False
                        

        flag_modified(verification, "checks")
        verification.checks = checks

        verification.verified_by = current_user.id
        user.profile_status = verification_data.status
        if verification_data.status in {"confirmed", "incomplete"}:
            user.is_active = verification_data.status == "confirmed"
        db.commit()
        db.refresh(user)
        db.refresh(verification)

        if verification_data.status == "confirmed":
            NotificationService.notify_single(user_id=user_id, title="Account Verification Successful", body="Your account verification is completed and you are now ready to work.",data=None)
        else:
            NotificationService.notify_single(user_id=user_id, title=verification_data.subject, body=verification_data.message, data=None)
            
        return {
            "message": "Profile updated successfully",
            "status": verification_data.status,
            "user_id": user.id,
            "verified_fields": verified_fields
            }

    except HTTPException:
        db.rollback()
        raise
    except Exception as e:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Profile update failed: {str(e)}"
        )


@router.get("/fetch_user/{user_id}")
def fetch_user_details(
    user_id: int,
    current_user = Depends(get_current_user),
    db: Session = Depends(get_db)
):

    if current_user.id != user_id and current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to view this profile"
        )
    user = db.query(models.User).filter(models.User.id == user_id).first()

    _ = user.full_name
    _ = user.prefered_name
    _ = user.dob
    _ = user.address
    _ = user.phone
    _ = user.ni
    _ = user.utr
    _ = user.share_code
    _ = user.emergency_cntat_name
    _ = user.emergency_cntact_num

    decrypted = {

        "full_name":user.full_name,
        "emergency_cntact_name":user.emergency_cntat_name,
        "emergency_cntact_num":user.emergency_cntact_num,
        "share_code": user.share_code,
        "ni": user.ni,
        "prefered_name": user.prefered_name,
        "dob": user.dob,
        "address": user.address,
        "phone": user.phone,
        "utr": user.utr
    }

        # Get or create verification check
    verification = db.query(models.VerificationCheck).filter(
        models.VerificationCheck.user_id == user_id,
        models.VerificationCheck.is_current == True
    ).first()

    return {
        "user":user,
        "verification":verification,
        "decrypted":decrypted
    }

#fetch all pending staffs
@router.get("/fetch_pending_users", response_model=List[schemas.UserDetail])
def fetch_pending_staffs(
    current_user = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to view this profile"
        )
    users = db.query(models.User).filter(
        or_(
            models.User.profile_status == "reviewing",
            and_(
                models.User.profile_status == "pending",
                models.User.first_login_at.is_not(None),
            ),
        )
    ).all()

    return users

#fetch all invited staffs
@router.get("/fetch_invited_users", response_model=List[schemas.UserDetail])
def fetch_invited_staffs(
    current_user = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to view this profile"
        )
    users = db.query(models.User).filter(
        models.User.profile_status == "invited"
    ).all()

    return users


@router.get("/fetch_users_by_name", response_model=schemas.PaginatedUserResponse)
def fetch_staff_by_name(
    request: Request,
    name: Optional[str] = Query(None, description="Search by username or full name"),
    page: int = Query(1, ge=1),
    page_size: int = Query(10, ge=1, le=100),
    current_user = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    # Get all confirmed users
    all_users = db.query(models.User).filter(models.User.profile_status == "confirmed").all()
    
    if name:
        # Filter in memory
        search_term = name.lower()
        filtered_users = [
            user for user in all_users 
            if user.full_name and search_term in user.full_name.lower()
        ]
        users_to_paginate = filtered_users
        total = len(filtered_users)
    else:
        users_to_paginate = all_users
        total = len(all_users)
    
    # Apply pagination
    start_idx = (page - 1) * page_size
    end_idx = start_idx + page_size
    paginated_users = users_to_paginate[start_idx:end_idx]
    
    # Build pagination URLs
    base_url = str(request.url).split("?")[0]
    params = []
    if name:
        params.append(f"name={name}")
    if page_size != 10:
        params.append(f"page_size={page_size}")
    
    query_string = "&".join(params)
    base_url_with_params = f"{base_url}?{query_string}" if query_string else base_url
    
    next_url = (
        f"{base_url_with_params}&page={page + 1}" if query_string else f"{base_url}?page={page + 1}"
        if (page * page_size) < total else None
    )
    previous_url = (
        f"{base_url_with_params}&page={page - 1}" if query_string else f"{base_url}?page={page - 1}"
        if page > 1 else None
    )
    
    return {
        "total": total,
        "page": page,
        "page_size": page_size,
        "has_next": (page * page_size) < total,
        "next_url": next_url,
        "previous_url": previous_url,
        "items": paginated_users
    }


@router.get("/fetch_all_staff", response_model=schemas.PaginatedUserResponse)
def fetch_staffs(
    request: Request,
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user),
    page: int = Query(1, ge=1)
):
    PAGE_SIZE = 10  # Fixed number of staff per page

    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to view this profile"
        )

    # Base query - filter by confirmed profile status
    query = db.query(models.User).filter(models.User.profile_status == "confirmed")
    total = query.count()

    # Get paginated results with ordering
    staff_members = (
        query.order_by(models.User.search_full_name.asc())  # or use .username, .created_at, etc.
        .offset((page - 1) * PAGE_SIZE)
        .limit(PAGE_SIZE)
        .all()
    )

    # Build base URL (without query parameters)
    base_url = str(request.url).split("?")[0]

    # Next and previous page URLs
    next_url = (
        f"{base_url}?page={page + 1}"
        if (page * PAGE_SIZE) < total else None
    )
    previous_url = (
        f"{base_url}?page={page - 1}"
        if page > 1 else None
    )

    return {
        "total": total,
        "page": page,
        "page_size": PAGE_SIZE,
        "has_next": (page * PAGE_SIZE) < total,
        "next_url": next_url,
        "previous_url": previous_url,
        "items": staff_members
    }



@router.get("/download/{file_field}/{user_id}")
async def download_file(
    file_field: str,
    user_id: int,
    background_tasks: BackgroundTasks,
    current_user = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """
    Download a decrypted file with dynamic file type detection
    """
    # Authorization and validation
    if current_user.id != user_id and current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Not authorized to access this file")
    
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    
    file_path = getattr(user, file_field, None)
    if not file_path or not os.path.exists(file_path):
        raise HTTPException(status_code=404, detail="File not found")
    
    try:
        # Create temporary decrypted file to detect its type
        temp_detect_path = os.path.join("temp_downloads", f"detect_{uuid4()}")
        os.makedirs("temp_downloads", exist_ok=True)
        
        # Decrypt a small portion to detect file type
        success = encryption_service.decrypt_file(file_path, temp_detect_path)
        if not success:
            raise HTTPException(status_code=500, detail="File decryption failed")
        
        # Detect the actual file type
        file_extension, content_type = detect_file_type(temp_detect_path)
        
        # Clean up temporary detection file
        if os.path.exists(temp_detect_path):
            os.remove(temp_detect_path)
        
        # Define filename templates
        filename_templates = {
            "brit_share_id": "british_share_code",
            "ni_utr": "ni_utr_document",
            "right_to_wrk": "right_to_work",
            "identity": "id_document", 
            "cv": "cv",
            "badge_pic": "badge_photo",
            "profile_pic": "profile_picture"
        }
        
        base_filename = filename_templates.get(file_field, "document")
        filename = f"{base_filename}_{user_id}{file_extension}"
        
        # Create final temp file with correct extension
        temp_final_path = os.path.join("temp_downloads", f"final_{uuid4()}{file_extension}")
        
        # Decrypt again to the final file (or you could have moved the detection file)
        success = encryption_service.decrypt_file(file_path, temp_final_path)
        if not success:
            raise HTTPException(status_code=500, detail="File decryption failed")
        
        return FileResponse(
            temp_final_path,
            media_type=content_type,
            filename=filename,
            background=background_tasks.add_task(cleanup_temp_file, temp_final_path)
        )
        
    except Exception as e:
        # Clean up any temporary files
        for temp_file in ['temp_detect_path', 'temp_final_path']:
            if temp_file in locals() and os.path.exists(locals()[temp_file]):
                os.remove(locals()[temp_file])
        raise HTTPException(status_code=500, detail=f"Download failed: {str(e)}")
    

def cleanup_temp_file(file_path: str):
    """Background task to clean up temporary decrypted files"""
    try:
        if os.path.exists(file_path):
            os.remove(file_path)
    except Exception as e:
        print(f"Cleanup error for {file_path}: {e}")

def detect_file_type(file_path: str) -> tuple:
    """
    Detect the file type and return (extension, content_type)
    """
    try:
        import magic
        mime = magic.Magic(mime=True)
        mime_type = mime.from_file(file_path)
        
        # Map MIME types to extensions and content types
        mime_mapping = {
            'application/pdf': ('.pdf', 'application/pdf'),
            'application/zip': ('.zip', 'application/zip'),
            'application/x-zip-compressed': ('.zip', 'application/zip'),
            'image/jpeg': ('.jpg', 'image/jpeg'),
            'image/png': ('.png', 'image/png'),
            'image/gif': ('.gif', 'image/gif'),
        }
        
        return mime_mapping.get(mime_type, ('.bin', 'application/octet-stream'))
        
    except Exception:
        # Fallback: check file signature manually
        with open(file_path, 'rb') as f:
            header = f.read(4)
            
        # PDF signature: %PDF
        if header.startswith(b'%PDF'):
            return ('.pdf', 'application/pdf')
        
        # ZIP signature: PK (PKZIP format)
        elif header.startswith(b'PK'):
            return ('.zip', 'application/zip')
        
        # JPEG signature: ÿØÿÙ
        elif header.startswith(b'\xff\xd8\xff'):
            return ('.jpg', 'image/jpeg')
        
        # PNG signature: ‰PNG
        elif header.startswith(b'\x89PNG'):
            return ('.png', 'image/png')
        
        else:
            return ('.bin', 'application/octet-stream')



@router.post("/hash-password")
async def hash_password(password: str, db: Session = Depends(get_db)):
    """
    Simple endpoint to hash a password using bcrypt.
    Takes a password and returns the bcrypt hash.
    """
    hashed_password = bcrypt.hash(password)
    
    return {
        "hashed_password": hashed_password
    }



@router.get("/fetch_users_status", response_model=List[schemas.UserDetail])
def fetch_suspended_staffs(
    current_user = Depends(get_current_user),
    profile_status: Optional[str] = Query(None, description="Filter by profile status. Options: 'suspended', 'closed', 'active', 'pending', etc."
    ),
    db: Session = Depends(get_db)
):
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to view this profile"
        )
    if profile_status == 'suspended':
        users = db.query(models.User).filter(models.User.profile_status == "suspended").all()

    if profile_status == 'closed':
        users = db.query(models.User).filter(models.User.profile_status == "closed").all()

    if profile_status == 'rejected':
        users = db.query(models.User).filter(models.User.profile_status == "incomplete").all()

    return users



@router.get("/fetch_user_status_history/{user_id}", status_code=status.HTTP_200_OK)
def fetch_staff_status_history(
    user_id: int,
    current_user = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to view this profile"
        )
    user_history = db.query(models.UserStatusHistory).filter(models.UserStatusHistory.user_id == user_id).all()

    return user_history


@router.patch("/update_status/{user_id}", status_code=status.HTTP_200_OK)
async def update_user_profile(
    user_id: int,
    # profile_status: str,
    reason: Optional[str] = Query(None, description="Reason for status"),
    profile_status: Optional[str] = Query(None, description="New status"),
    current_user = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to view this profile"
        )
    
    user = db.query(models.User).filter(models.User.id == user_id).first()
    old_status = user.profile_status
    current_status = profile_status
    user.profile_status = current_status
    history = models.UserStatusHistory(user_id=user.id, old_status=old_status, current_status=current_status, reason=reason, changed_by=current_user.id)
    db.add(history)

    db.commit()
    db.refresh(user)
    db.refresh(history)

    return "Status Updated"



#admin update staff profile after verification and confirmation
@router.put("/update-staff/{user_id}", status_code=status.HTTP_200_OK)
async def update_user_profile(
    user_id: int,
    # File uploads
    badge_pic: Optional[UploadFile] = File(None),
    profile_pic: Optional[UploadFile] = File(None),
    identity: Optional[UploadFile] = File(None),
    ni_utr: Optional[UploadFile] = File(None),
    brit_share_id: Optional[UploadFile] = File(None),
    right_work: Optional[UploadFile] = File(None),
    cv: Optional[UploadFile] = File(None),

    # File policies
    declaration: Optional[UploadFile] = File(None),
    health_questionaire: Optional[UploadFile] = File(None),
    complaints_policiy_doc: Optional[str] = Form(None),
    environmental_policy: Optional[str] = Form(None),
    data_protection_policy: Optional[str] = Form(None),
    quality_policy_doc: Optional[str] = Form(None),
    health_safety_policy: Optional[str] = Form(None),

    # Personal data (will be encrypted)
    full_name: Optional[str] = Form(None),
    license_type: Optional[str] = Form(None),
    prefered_name: Optional[str] = Form(None),
    address: Optional[str] = Form(None),
    phone: Optional[str] = Form(None),
    emergency_contact: Optional[str] = Form(None),
    emergency_number: Optional[str] = Form(None),
    badge: Optional[str] = Form(None),
    relationship_wit_cntat: Optional[str] = Form(None),
    badge_exp: Optional[date] = Form(None),
    dob: Optional[date] = Form(None),
    driving_status: Optional[str] = Form(None),

    # Consent flags
    has_other_job: Optional[bool] = Form(None),
    pension_payment: Optional[bool] = Form(None),
    credit_check: Optional[bool] = Form(None),
    history_confirmed: Optional[bool] = Form(None),
    h_s_policy: Optional[bool] = Form(None),
    complaints_policy: Optional[bool] = Form(None),
    quality_policy: Optional[bool] = Form(None),

    # Other data
    job_circumstance: Optional[str] = Form(None),
    work_preference: Optional[str] = Form(None),
    ni: Optional[str] = Form(None),
    utr: Optional[str] = Form(None),
    share_code: Optional[str] = Form(None),
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """
    GDPR-compliant user profile update endpoint.
    Encrypts sensitive personal data at the application level.
    """
    # Authorization check
    if current_user.id != user_id and current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to update this profile"
        )
    
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found"
        )

    admins = (db.query(models.User).filter(models.User.role == "admin").all())
    
    try:
        updated_fields = []

        if badge_pic:
            user.badge_pic = await file_uploader.save_encrypted_file(badge_pic, "badge_pic")
            updated_fields.append("badge_pic")
           
        if profile_pic:
            user.profile_pic = await file_uploader.save_encrypted_file(profile_pic, "profile_pic")
            updated_fields.append("profile_pic")
        
        if identity:
            user.identity = await file_uploader.save_encrypted_file(identity, "identity")
            updated_fields.append("identity")
        
        
        if ni_utr:
            user.ni_utr = await file_uploader.save_encrypted_file(ni_utr, "ni_utr")
            updated_fields.append("ni_utr")
        
        
        if brit_share_id:
            user.brit_share_id = await file_uploader.save_encrypted_file(brit_share_id, "brit_share_id")
            updated_fields.append("brit_share_id")
        
        if right_work:
            user.right_to_wrk = await file_uploader.save_encrypted_file(right_work, "right_to_wrk")
            updated_fields.append("right_to_wrk")
        
        if cv:
            user.cv = await file_uploader.save_encrypted_file(cv, "cv")
            updated_fields.append("cv")

        if declaration:
            user.declaration = await file_uploader.save_encrypted_file(declaration, "declaration")
            updated_fields.append("declaration")

        if health_questionaire:
            user.health_questionaire = await file_uploader.save_encrypted_file(health_questionaire, "health_questionaire")
            updated_fields.append("health_questionaire")

        if complaints_policiy_doc:
            updated_fields.append("complaints_policiy_doc")

        if environmental_policy:
            updated_fields.append("environmental_policy")
                
        if data_protection_policy:
            updated_fields.append("data_protection_policy")

        if quality_policy_doc:
            updated_fields.append("quality_policy_doc")

        if health_safety_policy:
            updated_fields.append("health_safety_policy")

        # Update encrypted personal data fields
        if full_name is not None:
            user.full_name = full_name  # Uses property setter for encryption
            user.search_full_name = full_name
            updated_fields.append("full_name")

        
        if prefered_name is not None:
            user.prefered_name = prefered_name
            updated_fields.append("prefered_name")
        
        if address is not None:
            user.address = address
            updated_fields.append("address")
        
        if phone is not None:
            user.phone = phone
            updated_fields.append("phone")
        
        if emergency_contact is not None:
            user.emergency_cntat_name = emergency_contact
            updated_fields.append("emergency_contact")
        
        if emergency_number is not None:
            user.emergency_cntact_num = emergency_number
            updated_fields.append("emergency_number")

        
        if ni is not None:
            user.ni = ni
            updated_fields.append("ni")
        
        if utr is not None:
            user.utr = utr
            updated_fields.append("utr")

        
        if share_code is not None:
            user.share_code = share_code
            updated_fields.append("share_code")
        
        if dob is not None:
            user.dob = dob.isoformat() if isinstance(dob, date) else str(dob)
            updated_fields.append("dob")

        # Update non-sensitive fields
        if license_type is not None:
            user.license_type = license_type
            updated_fields.append("license_type")
        
        if badge is not None:
            user.badge = badge
            updated_fields.append("badge")
        
        if badge_exp is not None:
            user.badge_exp = badge_exp
            updated_fields.append("badge_exp")
        
        if driving_status is not None:
            user.driving_status = driving_status
            updated_fields.append("driving_status")
        
        if job_circumstance is not None:
            user.job_circumstance = job_circumstance
            updated_fields.append("job_circumstance")
        
        if work_preference is not None:
            user.work_preference = work_preference
            updated_fields.append("work_preference")
        
        if has_other_job is not None:
            user.has_other_job = has_other_job
            updated_fields.append("has_other_job")
        
        if pension_payment is not None:
            user.pension_payments = pension_payment
            updated_fields.append("pension_payment")
        
        if credit_check is not None:
            user.credit_check_consent = credit_check
            updated_fields.append("credit_check")
        
        if history_confirmed is not None:
            user.history_confirmed = history_confirmed
            updated_fields.append("history_confirmed")
        
        if h_s_policy is not None:
            user.h_s_policy = h_s_policy
            updated_fields.append("h_s_policy")
        
        if quality_policy is not None:
            user.quality_policy = quality_policy
            updated_fields.append("quality_policy")

        if complaints_policy is not None:
            user.complaints_policy = complaints_policy
            updated_fields.append("complaints_policy")

        if relationship_wit_cntat is not None:
            user.relationship_wit_cntat = relationship_wit_cntat
            updated_fields.append("relationship_wit_cntat")
        
        db.commit()
        db.refresh(user)

        for admin in admins:
            NotificationService.notify_single(user_id=admin.id, title="Staff Verification", body="Check pending staff profile for verification",data=None)

        return {
            "message": "Profile updated successfully",
            "submitted_fields": updated_fields
        }

    except HTTPException:
        db.rollback()
        raise
    except Exception as e:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Profile update failed: {str(e)}"
        )


@router.post("/fix-confirmed-verifications", status_code=status.HTTP_200_OK)
async def fix_confirmed_verifications(
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized"
        )

    # Get all confirmed users
    confirmed_users = db.query(models.User).filter(
        models.User.profile_status == "confirmed"
    ).all()

    fixed = []
    skipped = []

    for user in confirmed_users:
        verification = db.query(models.VerificationCheck).filter(
            models.VerificationCheck.user_id == user.id,
            models.VerificationCheck.is_current == True
        ).first()

        if not verification:
            skipped.append(user.id)
            continue

        # Check if any submitted field is unverified
        needs_fix = any(
            val.get("submitted") == True and val.get("verified") == False
            for val in verification.checks.values()
        )

        if not needs_fix:
            skipped.append(user.id)
            continue

        # Set all submitted fields to verified
        checks = copy.deepcopy(verification.checks)
        for key, val in checks.items():
            if val.get("submitted") == True:
                checks[key]["verified"] = True

        flag_modified(verification, "checks")
        verification.checks = checks
        fixed.append(user.id)

    db.commit()

    return {
        "message": "Fix complete",
        "fixed_user_ids": fixed,
        "skipped_user_ids": skipped,
        "total_fixed": len(fixed),
        "total_skipped": len(skipped)
        }



@router.get("/fetch_all_staff_records", response_model=List[schemas.UserResponse])
def fetch_all_staff(
    db: Session = Depends(get_db),
    current_user=Depends(get_current_user)
):
    if current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to view this resource"
        )
    staff_members = (
        db.query(models.User)
        .filter(models.User.profile_status == "confirmed")
        .order_by(models.User.search_full_name.asc())
        .all()
    )
    return staff_members