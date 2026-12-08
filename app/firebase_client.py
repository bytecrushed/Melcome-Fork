import firebase_admin
from firebase_admin import credentials, messaging
from typing import List
from sqlalchemy.orm import Session
from database import get_db, engine
from fastapi import Depends
import models


# load credentials once (do NOT commit JSON to repo)
cred = credentials.Certificate("firebase_credentials.json")
firebase_admin.initialize_app(cred)




def send_fcm_to_token(user_id, token, title, body, data=None):
    db = next(get_db())

    # Save notification
    notification = models.Notification(
        user_id=user_id,
        title=title,
        body=body,
        data=data or {}
    )
    db.add(notification)
    db.commit()
    db.refresh(notification)

    payload = data or {}
    payload["notification_id"] = str(notification.id)

    print('payload data is:', payload)

    message = messaging.Message(
        notification=messaging.Notification(title=title, body=body),
        token=token,
        data=payload,
        android=messaging.AndroidConfig(
            notification=messaging.AndroidNotification(sound="default")
        ),
        apns=messaging.APNSConfig(
            payload=messaging.APNSPayload(
                aps=messaging.Aps(sound="default")
            )
        )
    )

    messaging.send(message)





def send_fcm_multicast(tokens: List[str], title: str, body: str, data: dict | None = None):
    """Use Firebase's multicast to send to up to 500 tokens in one call."""
    message = messaging.MulticastMessage(
        notification=messaging.Notification(title=title, body=body),
        tokens=tokens,
        data=data or {}
    )
    response = messaging.send_multicast(message)
    return response   # has success_count, failure_count, responses list
