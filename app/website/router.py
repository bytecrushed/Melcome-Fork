import logging
from pathlib import Path
from typing import Optional

from fastapi import APIRouter, Form, Request
from fastapi.responses import HTMLResponse, JSONResponse, RedirectResponse
from fastapi.templating import Jinja2Templates

from .content import SERVICES, SITE_CONFIG
from .mailer import send_enquiry_email

logger = logging.getLogger("melcombe.website")

WEBSITE_DIR = Path(__file__).resolve().parent
templates = Jinja2Templates(directory=WEBSITE_DIR / "templates")

router = APIRouter(tags=["Website"])


@router.get("/", response_class=HTMLResponse)
async def home(request: Request, submitted: Optional[str] = None):
    return templates.TemplateResponse(
        request=request,
        name="index.html",
        context={
            "site": SITE_CONFIG,
            "services": SERVICES,
            "submitted": submitted == "1",
        },
    )


@router.get("/contact")
async def contact_redirect():
    return RedirectResponse(url="/#contact", status_code=302)


@router.post("/contact")
async def submit_contact(
    request: Request,
    name: str = Form(...),
    email: str = Form(...),
    reason: str = Form(""),
    message: str = Form(""),
    website: str = Form(""),  # Honeypot anti-spam field
):
    is_ajax = request.headers.get("accept", "").startswith("application/json")

    if website.strip():
        if is_ajax:
            return JSONResponse({"ok": True, "message": "Thanks for submitting!"})
        return RedirectResponse(url="/?submitted=1#contact", status_code=303)

    name = name.strip()
    email = email.strip()
    reason = reason.strip()
    message = message.strip()

    if not name or not email or "@" not in email:
        if is_ajax:
            return JSONResponse(
                {"ok": False, "error": "Please enter your name and email."},
                status_code=400,
            )
        return RedirectResponse(url="/#contact", status_code=303)

    try:
        send_enquiry_email(name=name, email=email, reason=reason, message=message)
    except Exception as exc:
        logger.exception("Error sending enquiry email: %s", exc)
        if is_ajax:
            return JSONResponse(
                {"ok": False, "error": "Could not send message. Please call 07392883493."},
                status_code=500,
            )

    if is_ajax:
        return JSONResponse({"ok": True, "message": "Thanks for submitting!"})
    return RedirectResponse(url="/?submitted=1#contact", status_code=303)


@router.get("/privacy-policy", response_class=HTMLResponse)
async def privacy_policy(request: Request):
    return templates.TemplateResponse(
        request=request,
        name="privacy_policy.html",
        context={"site": SITE_CONFIG},
    )


@router.get("/health")
async def health():
    return {"status": "ok"}
