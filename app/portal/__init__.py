import os
from pathlib import Path
from typing import Iterable, Optional

from fastapi import FastAPI
from fastapi.staticfiles import StaticFiles
from starlette.types import ASGIApp, Receive, Scope, Send

PORTAL_DIR = Path(__file__).resolve().parent
STATIC_DIR = PORTAL_DIR / "static"
PUBLIC_DIR = PORTAL_DIR.parent / "public"

DEFAULT_PORTAL_HOSTS = frozenset(
    {
        "portal.melcombe-security.co.uk",
        "portal.melcombesecurity.co.uk",
        "portal.localhost",
    }
)

# Static top-level prefixes owned exclusively by the portal frontend.
# These do not collide with any backend API or public website routes.
PORTAL_STATIC_PREFIXES = ("/assets/", "/pages/", "/modals/", "/staff/")
PORTAL_ROOT_FILES = frozenset({"/", "/index.html", "/rota_builder.html"})


def _parse_configured_hosts(hosts: Optional[Iterable[str]] = None) -> Optional[frozenset[str]]:
    if hosts is not None:
        return frozenset(h.strip().lower() for h in hosts if h and h.strip())
    env_val = os.getenv("PORTAL_HOSTS", "").strip()
    if not env_val:
        return None
    parsed = frozenset(h.strip().lower() for h in env_val.split(",") if h.strip())
    return parsed or None


def extract_hostname(scope: Scope) -> str:
    """Return the lowercased hostname (without port) from X-Forwarded-Host or Host."""
    headers = dict(scope.get("headers") or ())
    raw = headers.get(b"x-forwarded-host") or headers.get(b"host") or b""
    host = raw.decode("latin-1").split(",")[0].strip().lower()
    if not host:
        return ""
    if host.startswith("["):
        # IPv6 literal, e.g. [::1]:8000
        end = host.find("]")
        return host[1:end] if end != -1 else host
    return host.split(":", 1)[0]


def is_portal_host(hostname: str, configured_hosts: Optional[frozenset[str]] = None) -> bool:
    if not hostname:
        return False
    if configured_hosts is not None:
        return hostname in configured_hosts
    return hostname in DEFAULT_PORTAL_HOSTS or hostname.startswith("portal.")


def _is_portal_static_path(path: str, static_dir: Path) -> bool:
    if path in PORTAL_ROOT_FILES or path.startswith(PORTAL_STATIC_PREFIXES):
        return True
    if not path.startswith("/"):
        return False
    rel = path.lstrip("/")
    if not rel or ".." in Path(rel).parts:
        return False
    try:
        candidate = (static_dir / rel).resolve()
        return candidate.is_relative_to(static_dir.resolve()) and candidate.is_file()
    except OSError:
        return False


class PortalHostMiddleware:
    """Pure ASGI middleware that serves the Staff Portal at `/` for portal subdomains.

    When a request arrives for a portal host (e.g. `portal.melcombe-security.co.uk`,
    `portal.melcombesecurity.co.uk`, `portal.localhost`, or any host configured via
    `PORTAL_HOSTS`), GET/HEAD requests for `/` and portal static assets are served
    directly from `app/portal/static/`, while all API routes (`/users/*`, `/shifts/*`,
    `/locations*`, `/attendance/*`, `/notifications/*`, `/rota/*`, `/uploads/*`,
    `/health`, `/metrics`) and WebSockets (`/ws/*`) pass straight through to FastAPI.
    """

    def __init__(
        self,
        app: ASGIApp,
        static_dir: Path = STATIC_DIR,
        portal_hosts: Optional[Iterable[str]] = None,
    ) -> None:
        self.app = app
        self.static_dir = Path(static_dir)
        self.configured_hosts = _parse_configured_hosts(portal_hosts)
        self.static_app = StaticFiles(directory=self.static_dir, html=True)

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if scope["type"] == "http":
            method = scope.get("method", "GET").upper()
            if method in ("GET", "HEAD"):
                hostname = extract_hostname(scope)
                if is_portal_host(hostname, self.configured_hosts):
                    path = scope.get("path", "/")
                    if _is_portal_static_path(path, self.static_dir):
                        # Serve directly from StaticFiles with an empty root_path so
                        # `/`, `/assets/...`, `/pages/...`, `/modals/...` map cleanly.
                        static_scope = dict(scope)
                        static_scope["root_path"] = ""
                        await self.static_app(static_scope, receive, send)
                        return

        await self.app(scope, receive, send)


def register_portal(
    app: FastAPI,
    portal_hosts: Optional[Iterable[str]] = None,
) -> None:
    """Register the Staff Portal on a FastAPI app.

    - Serves the portal at `/` for portal hosts (e.g. `portal.melcombe-security.co.uk`)
      via `PortalHostMiddleware` inside the same process.
    - Also mounts the portal at `/portal/` so it can be accessed on any host (e.g.
      `http://localhost:8000/portal/` for local development).
    """
    app.mount("/portal", StaticFiles(directory=STATIC_DIR, html=True), name="portal_static")
    app.add_middleware(PortalHostMiddleware, static_dir=STATIC_DIR, portal_hosts=portal_hosts)


def create_standalone_app() -> FastAPI:
    """Standalone entry point for local preview without Postgres/Redis/Firebase."""
    standalone = FastAPI(title="Melcombe Security Staff Portal", docs_url=None, redoc_url=None, openapi_url=None)
    standalone.mount("/public", StaticFiles(directory=PUBLIC_DIR), name="public_assets")
    standalone.mount("/", StaticFiles(directory=STATIC_DIR, html=True), name="portal_standalone")
    return standalone


# Allows: uvicorn portal:standalone_app --reload --port 8002 (from app/)
standalone_app = create_standalone_app()
