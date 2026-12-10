from fastapi import APIRouter, Depends, HTTPException, status, Request, Query
from sqlalchemy.orm import Session
from typing import List, Optional
from core.auth import get_current_user
from datetime import datetime, timedelta
from sqlalchemy import desc
from database import get_db
import models
import schemas
from notification_service import NotificationService
from utils import to_uk_time


router = APIRouter(prefix="/notifications", tags=["notifications"])

@router.get("/my_notifications")
async def get_user_notifications(
    request: Request,
    page: int = Query(1, ge=1, description="Page number (optional, defaults to 1)"),
    limit: int = Query(20, ge=1, le=100, description="Items per page (optional, defaults to 20)"),
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """
    Get user notifications with infinite scroll.
    
    First request: GET /notifications/my_notifications (no params)
    - Returns first page (20 items by default)
    
    Ordered by created_at descending (newest first).
    Includes next/previous URLs for easy pagination.
    """
    try:
        # Calculate offset
        offset = (page - 1) * limit
        
        # Fetch notifications with limit + 1 to check for next page
        query = db.query(models.Notification).filter(
            models.Notification.user_id == current_user.id
        ).order_by(
            desc(models.Notification.created_at)  # Newest first
        )
        
        # Get paginated results
        notifications = query.offset(offset).limit(limit + 1).all()
        
        # Check if there are more notifications
        has_more = len(notifications) > limit
        
        # If we got extra, remove it
        if has_more:
            notifications = notifications[:limit]
        
        # Format notifications
        notifications_list = []
        for notification in notifications:
            notifications_list.append({
                "id": notification.id,
                "title": notification.title,
                "body": notification.body,
                "data": notification.data,
                "is_read": notification.is_read,
                "created_at": to_uk_time(notification.created_at).isoformat() if notification.created_at else None,
                "created_at_human": to_uk_time(notification.created_at).strftime("%b %d, %Y %I:%M %p") if notification.created_at else None
            })

        
        # Get unread count
        unread_count = db.query(models.Notification).filter(
            models.Notification.user_id == current_user.id,
            models.Notification.is_read == False
        ).count()
        
        # Build next/previous URLs
        base_url = str(request.url).split('?')[0]
        
        # Previous URL
        prev_url = None
        if page > 1:
            prev_url = f"{base_url}?page={page-1}&limit={limit}"
        
        # Next URL
        next_url = None
        if has_more:
            next_url = f"{base_url}?page={page+1}&limit={limit}"
        
        # Current URL
        current_url = f"{base_url}?page={page}&limit={limit}" if page > 1 else base_url
        
        # Build response
        response_data = {
            "notifications": notifications_list,
            "unread_count": unread_count,
            "page": page,
            "limit": limit,
            "has_more": has_more,
            "prev_url": prev_url,
            "next_url": next_url,
            "current_url": current_url
        }
        
        return response_data
        
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Failed to fetch notifications: {str(e)}"
        )
    



@router.patch("/{notification_id}/read")
async def mark_notification_as_read(
    notification_id: int,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """
    Mark a specific notification as read.
    
    Example: PATCH /notifications/123/read
    """
    try:
        # Find the notification
        notification = db.query(models.Notification).filter(
            models.Notification.id == notification_id,
            models.Notification.user_id == current_user.id  # Ensure user owns the notification
        ).first()
        
        if not notification:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Notification not found"
            )
        
        # Check if already read
        if notification.is_read:
            return {
                "message": "Notification is already marked as read",
                "notification_id": notification_id,
                "already_read": True
            }
        
        # Mark as read
        notification.is_read = True
        db.commit()
        db.refresh(notification)
        
        return {
            "message": "Notification marked as read successfully",
            "notification_id": notification_id,
            "is_read": True,
            "title": notification.title
        }
        
    except HTTPException:
        raise
    except Exception as e:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Failed to mark notification as read: {str(e)}"
        )
    

@router.post("/send_notification")
async def send_notification(
    data: schemas.NotificationRequest,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Not authorized")

    if not data.staff_ids:
        raise HTTPException(status_code=400, detail="Select at least one recipient")

    user_ids = list(dict.fromkeys(data.staff_ids))
    existing_user_ids = {
        user_id
        for (user_id,) in db.query(models.User.id)
        .filter(models.User.id.in_(user_ids))
        .all()
    }
    missing_user_ids = set(user_ids) - existing_user_ids
    if missing_user_ids:
        raise HTTPException(
            status_code=404,
            detail=f"Recipients not found: {sorted(missing_user_ids)}"
        )

    if len(user_ids) > 1:
        saved_count, push_queued = NotificationService.notify_multiple(
            user_ids=user_ids,
            title=data.title,
            body=data.message
        )
    else:
        saved_count, push_queued = NotificationService.notify_single(
            user_id=user_ids[0],
            title=data.title,
            body=data.message
        )

    return {
        "message": "Notification saved to recipients' in-app feeds",
        "user_count": saved_count,
        "push_queued": push_queued
    }



@router.post("/send_notification_to_all")
async def send_notification_to_all(
    data: schemas.NotificationRequestToAll, 
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    """
    Send notification to ALL users
    """
    # --- auth ---
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Not authorized")

    try:
        # Get all user IDs from the database
        all_users = db.query(models.User.id).filter(
            models.User.profile_status == "confirmed"
        ).all()
        
        # Extract IDs from query results
        user_ids = [user.id for user in all_users]
        
        if not user_ids:
            raise HTTPException(status_code=404, detail="No confirmed users found to notify")
        
        # Send to all users at once
        saved_count, push_queued = NotificationService.notify_multiple(
            user_ids=user_ids,
            title=data.title,
            body=data.message,
            data=data.data 
        )
        
        return {
            "message": "Notification saved to confirmed users' in-app feeds",
            "user_count": saved_count,
            "push_queued": push_queued
        }
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(
            status_code=500, 
            detail=f"Failed to send notifications: {str(e)}"
        )





@router.patch("/notifications/read-all")
def mark_all_notifications_as_read(
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user)
):

    updated_count = (
        db.query(models.Notification)
        .filter(
            models.Notification.user_id == current_user.id,
            models.Notification.is_read == False
        )
        .update(
            {"is_read": True},
            synchronize_session=False
        )
    )

    db.commit()

    return {
        "message": "All notifications marked as read",
        "updated": updated_count
    }