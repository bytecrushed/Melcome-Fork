import json
import logging
import os
import smtplib
from datetime import datetime, timezone
from email.message import EmailMessage
from pathlib import Path

from .content import SITE_CONFIG

logger = logging.getLogger("melcombe.website")

WEBSITE_DIR = Path(__file__).resolve().parent
ENQUIRIES_LOG = WEBSITE_DIR / "enquiries.jsonl"


def send_enquiry_email(name: str, email: str, reason: str, message: str) -> bool:
    """
    Log website enquiry to enquiries.jsonl and dispatch via SMTP when configured.
    Supports both melcombe-main's MAIL_* env vars and standalone SMTP_* env vars.
    """
    record = {
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "name": name,
        "email": email,
        "reason": reason,
        "message": message,
    }
    try:
        with open(ENQUIRIES_LOG, "a", encoding="utf-8") as f:
            f.write(json.dumps(record) + "\n")
    except OSError as exc:
        logger.warning("Failed to write enquiry log: %s", exc)

    smtp_host = os.getenv("SMTP_HOST") or os.getenv("MAIL_SERVER")
    smtp_port = int(os.getenv("SMTP_PORT") or os.getenv("MAIL_PORT") or "465")
    smtp_user = os.getenv("SMTP_USER") or os.getenv("MAIL_USERNAME")
    smtp_password = os.getenv("SMTP_PASSWORD") or os.getenv("MAIL_PASSWORD")
    mail_from = os.getenv("MAIL_FROM") or smtp_user or SITE_CONFIG["email"]
    mail_to = SITE_CONFIG["email"]

    if not (smtp_host and smtp_user and smtp_password):
        logger.info("SMTP not configured; enquiry logged locally from %s <%s>", name, email)
        return False

    msg = EmailMessage()
    msg["Subject"] = f"[Website Enquiry] {reason or 'General Enquiry'} — {name}"
    msg["From"] = mail_from
    msg["To"] = mail_to
    msg["Reply-To"] = email
    msg.set_content(
        f"New website enquiry received:\n\n"
        f"Name: {name}\n"
        f"Email: {email}\n"
        f"Reason: {reason or 'Not specified'}\n\n"
        f"Message:\n{message or '(No message provided)'}\n"
    )

    if smtp_port == 465:
        with smtplib.SMTP_SSL(smtp_host, smtp_port, timeout=15) as server:
            server.login(smtp_user, smtp_password)
            server.send_message(msg)
    else:
        with smtplib.SMTP(smtp_host, smtp_port, timeout=15) as server:
            server.starttls()
            server.login(smtp_user, smtp_password)
            server.send_message(msg)

    logger.info("Sent enquiry email to %s from %s <%s>", mail_to, name, email)
    return True
