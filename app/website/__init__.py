from pathlib import Path

from fastapi import FastAPI
from fastapi.staticfiles import StaticFiles

from .router import router

WEBSITE_DIR = Path(__file__).resolve().parent
STATIC_DIR = WEBSITE_DIR / "static"


def register_website(app: FastAPI) -> None:
    """Mount the public Melcombe Security website routes and static assets onto a FastAPI app."""
    app.mount("/static", StaticFiles(directory=STATIC_DIR), name="website_static")
    app.include_router(router)


def create_standalone_app() -> FastAPI:
    """Standalone entry point for local preview without Postgres/Redis/Firebase."""
    standalone = FastAPI(title="Melcombe Security Website", docs_url=None, redoc_url=None, openapi_url=None)
    register_website(standalone)
    return standalone


# Allows: uvicorn website:standalone_app --reload --port 8001 (from melcombe-main/app/)
standalone_app = create_standalone_app()
