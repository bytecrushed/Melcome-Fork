from fastapi import FastAPI, Depends, HTTPException,  FastAPI, File, UploadFile, Form, status, BackgroundTasks
from sqlalchemy.orm import Session
from typing import List, Optional
from fastapi.responses import HTMLResponse, FileResponse, RedirectResponse
from jose import JWTError, jwt
import shutil
from prometheus_client import Counter, generate_latest, CONTENT_TYPE_LATEST
from starlette.responses import Response
from config import settings
import os
from core.file_upload import file_uploader
from core.encryption import encryption_service
import mimetypes
from config import UPLOAD_DIR  # ← import your config
from passlib.hash import bcrypt
from database import get_db, engine
from datetime import datetime
import models
from utils import haversine
import schemas
from datetime import date
import utils
from admin import setup_admin
import asyncio
from fastapi.staticfiles import StaticFiles
from uuid import uuid4
from core.auth import create_access_token, get_current_user,create_refresh_token, verify_password, REFRESH_SECRET_KEY, ALGORITHM
from sqlalchemy import select
from fastapi import Request
from sqlalchemy import func
from typing import Dict
from routers import users, shifts, incidence, attendance, notifications, websocket, rota
from website import register_website
from portal import register_portal
from math import ceil  # Add this import
from fastapi import Query
from datetime import date
import json
from fastapi import WebSocket
from fastapi import WebSocketDisconnect
import redis.asyncio as redis
from core.websocket_manager import manager
from redis_client import redis_client
from fastapi.middleware.cors import CORSMiddleware
from config import settings
import logging
app = FastAPI(title="Security Company Shift & Clock-in API", docs_url=None, redoc_url=None, openapi_url=None)



origins = [

    # Production frontend
    "https://portal.melcombe-security.co.uk",
    "https://portal.melcombesecurity.co.uk",
    "https://melcombe-security.co.uk",
    "https://www.melcombe-security.co.uk",

    # Frontend developer localhost
    "http://portal.localhost:8000",
    "http://localhost:8000",
    "http://127.0.0.1:8000",
    "http://localhost:8080",
    "http://127.0.0.1:8080",
]


app.add_middleware(

    CORSMiddleware,

    allow_origins=origins,

    allow_credentials=True,

    allow_methods=["*"],

    allow_headers=["*"],
)




CHANNEL = "admin_notifications"


@app.on_event("startup")
async def startup_event():
    try:
        from sqlalchemy import inspect, text
        insp = inspect(engine)
        if insp.has_table("location_templates"):
            cols = [c["name"] for c in insp.get_columns("location_templates")]
            if "color" not in cols:
                with engine.begin() as conn:
                    conn.execute(text("ALTER TABLE location_templates ADD COLUMN color VARCHAR"))
    except Exception as e:
        logging.warning("Could not verify location_templates.color column: %s", e)
    asyncio.create_task(
        redis_listener()
    )
    print('redis listener setup successfully')

async def redis_listener():
    pubsub = redis_client.pubsub()
    await pubsub.subscribe(CHANNEL)
    async for message in pubsub.listen():
        if message["type"] == "message":
            data = json.loads(
                message["data"]
            )
            admin_id = str(
                data["admin_id"]
            )
            await manager.send_personal_message(
                admin_id,
                data
            )

app.include_router(users.router)
app.include_router(shifts.router)
app.include_router(attendance.router)
app.include_router(notifications.router)
app.include_router(websocket.router)
app.include_router(rota.router)
register_website(app)
register_portal(app)
app.mount("/uploads", StaticFiles(directory=UPLOAD_DIR), name="uploads")
setup_admin(app)

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)
logger.info(f"Max radius: {settings.CLOCKIN_RADIUS_METERS}")

REQUEST_COUNT = Counter('request_count', 'Total HTTP requests')

@app.middleware("http")
async def prometheus_middleware(request, call_next):
    REQUEST_COUNT.inc()
    response = await call_next(request)
    return response

@app.get("/metrics")
def metrics():
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)


# Allowed extensions and MIME types
ALLOWED_EXTENSIONS = {".jpg", ".jpeg", ".png", ".gif", ".pdf", ".zip"}
ALLOWED_MIME_TYPES = {
    "image/jpeg",
    "image/png",
    "image/gif",
    "application/pdf",
    "application/zip",
    "application/x-zip-compressed",
    "multipart/x-zip"
}


UPLOAD_DIR = "uploads" 

@app.post("/locations", response_model=schemas.LocationOut)
def create_location(
    place_name: str = Form(...),
    postcode: str = Form(...),
    address: str = Form(...),
    company: Optional[str] = Form(None),
    longitude: float = Form(...),
    latitude: float = Form(...),
    color: Optional[str] = Form(None),
    picture: Optional[UploadFile] = File(None),
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user),
):
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Not authorized")
    
    file_path = None

    # Save file (example: local filesystem)
    if picture:

        file_path = os.path.join(UPLOAD_DIR, f"{uuid4()}{picture.filename}")
        with open(file_path, "wb") as buffer:
            shutil.copyfileobj(picture.file, buffer)



    db_location = models.LocationTemplate(
        place_name=place_name,
        postcode=postcode,
        address=address,
        company=company,
        longitude=longitude,
        latitude=latitude,
        color=color,
        picture=file_path,  # column in DB
    )

    db.add(db_location)
    db.commit()
    db.refresh(db_location)
    return db_location



#view location
@app.get("/locations/{location_id}", response_model=schemas.LocationOut)
def get_location(
    location_id: int,
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user),
):
    location = db.query(models.LocationTemplate).filter(
        models.LocationTemplate.id == location_id
    ).first()

    if not location:
        raise HTTPException(status_code=404, detail="Location not found")

    return location



#edit location

@app.put("/locations_edit/{location_id}", response_model=schemas.LocationOut)
def update_location(
    location_id: int,
    place_name: Optional[str] = Form(None),
    postcode: Optional[str] = Form(None),
    address: Optional[str] = Form(None),
    company: Optional[str] = Form(None),
    longitude: Optional[float] = Form(None),
    latitude: Optional[float] = Form(None),
    color: Optional[str] = Form(None),
    picture: Optional[UploadFile] = File(None),
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user),
):
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Not authorized")

    location = db.query(models.LocationTemplate).filter(
        models.LocationTemplate.id == location_id
    ).first()

    if not location:
        raise HTTPException(status_code=404, detail="Location not found")

    # Update fields only if provided
    if place_name is not None:
        location.place_name = place_name
    if postcode is not None:
        location.postcode = postcode
    if address is not None:
        location.address = address
    if company is not None:
        location.company = company
    if longitude is not None:
        location.longitude = longitude
    if latitude is not None:
        location.latitude = latitude
    if color is not None:
        location.color = color or None

    # Handle new image upload
    if picture:
        file_path = os.path.join(UPLOAD_DIR, f"{uuid4()}{picture.filename}")
        with open(file_path, "wb") as buffer:
            shutil.copyfileobj(picture.file, buffer)
        location.picture = file_path
    db.commit()
    db.refresh(location)
    return location


#delete location
@app.delete("/locations_delete/{location_id}")
def delete_location(
    location_id: int,
    db: Session = Depends(get_db),
    current_user = Depends(get_current_user),
):
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Not authorized")
    location = db.query(models.LocationTemplate).filter(
        models.LocationTemplate.id == location_id
    ).first()
    if not location:
        raise HTTPException(status_code=404, detail="Location not found")
    # Delete associated image (if stored locally)
    if location.picture and os.path.exists(location.picture):
        os.remove(location.picture)
    db.delete(location)
    db.commit()
    return {"detail": "Location deleted successfully"}



@app.get("/search_locations", response_model=list[schemas.LocationOut])
def get_locations(
    q: Optional[str] = Query(None, description="Search by place name or postcode"),
    db: Session = Depends(get_db), 
    current_user=Depends(get_current_user)
):
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Not authorized")
    query = db.query(models.LocationTemplate)
    if q:
        search_term = f"%{q}%"
        query = query.filter(
            (models.LocationTemplate.place_name.ilike(search_term)) |
            (models.LocationTemplate.postcode.ilike(search_term))
        )
    locations = query.all()
    return locations



#fetch shift locations
@app.get("/locations", response_model=schemas.PaginatedLocations)
def get_locations(
    request: Request,
    page: int = Query(1, ge=1, description="Page number"),
    page_size: int = Query(50, ge=1, le=100, description="Items per page"),
    db: Session = Depends(get_db), 
    current_user = Depends(get_current_user)
):
    
    if current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Not authorized")

    # Calculate offset
    offset = (page - 1) * page_size
    
    # Get total count
    total_count = db.query(models.LocationTemplate).count()
    
    # Get paginated results
    locations = db.query(models.LocationTemplate).order_by(models.LocationTemplate.place_name.asc())\
        .offset(offset)\
        .limit(page_size)\
        .all()
    
    # Calculate total pages
    total_pages = ceil(total_count / page_size) if total_count > 0 else 1
    
    # Build URLs for next and previous pages
    next_url = None
    prev_url = None
    
    if page < total_pages:
        # Create a copy of request query parameters and update page
        next_params = dict(request.query_params)
        next_params['page'] = str(page + 1)
        next_url = str(request.url.replace_query_params(**next_params))
    
    if page > 1:
        # Create a copy of request query parameters and update page
        prev_params = dict(request.query_params)
        prev_params['page'] = str(page - 1)
        prev_url = str(request.url.replace_query_params(**prev_params))
    
    return {
        "total": total_count,
        "page": page,
        "page_size": page_size,
        "total_pages": total_pages,
        "data": locations,
        "next_url": next_url,
        "prev_url": prev_url
    }


