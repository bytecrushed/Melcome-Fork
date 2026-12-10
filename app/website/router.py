from pathlib import Path

from fastapi import APIRouter, Request
from fastapi.responses import HTMLResponse, RedirectResponse
from fastapi.templating import Jinja2Templates

from .content import SERVICES, SITE_CONFIG

WEBSITE_DIR = Path(__file__).resolve().parent
templates = Jinja2Templates(directory=WEBSITE_DIR / "templates")

router = APIRouter(tags=["Website"])


@router.get("/", response_class=HTMLResponse)
async def home(request: Request):
    return templates.TemplateResponse(
        request=request,
        name="index.html",
        context={
            "site": SITE_CONFIG,
            "services": SERVICES,
        },
    )


@router.get("/contact")
async def contact_redirect():
    return RedirectResponse(url="/#contact", status_code=302)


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
