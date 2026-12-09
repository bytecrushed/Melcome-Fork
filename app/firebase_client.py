import firebase_admin
from firebase_admin import credentials, messaging
import os
from pathlib import Path
from typing import List


credential_path = Path(
    os.getenv(
        "GOOGLE_APPLICATION_CREDENTIALS",
        str(Path(__file__).with_name("firebase_credentials.json"))
    )
)
cred = credentials.Certificate(str(credential_path))
firebase_admin.initialize_app(cred)


def send_fcm_to_token(token, title, body, data=None, notification_id=None):
    payload = {key: str(value) for key, value in (data or {}).items()}
    if notification_id is not None:
        payload["notification_id"] = str(notification_id)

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
    return response
