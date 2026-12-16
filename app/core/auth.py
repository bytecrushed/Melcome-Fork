from datetime import datetime, timedelta
from jose import JWTError, jwt
from database import get_db
from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from sqlalchemy.orm import Session
from database import SessionLocal
from models import User
import os
import string
import random


SECRET_KEY = "your_secret_key"
REFRESH_SECRET_KEY = "refresh_secret_key_here"
ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = 60 * 24 * 365 * 10
REFRESH_TOKEN_EXPIRE_DAYS = 3650


oauth2_scheme = OAuth2PasswordBearer(tokenUrl="login")

def create_access_token(data: dict, expires_delta: timedelta = None):
    to_encode = data.copy()
    expire = datetime.utcnow() + (expires_delta or timedelta(minutes=ACCESS_TOKEN_EXPIRE_MINUTES))
    to_encode.update({"exp": expire})
    return jwt.encode(to_encode, SECRET_KEY, algorithm=ALGORITHM)

def create_refresh_token(data: dict, expires_delta: timedelta = timedelta(days=30)):
    to_encode = data.copy()
    to_encode.update({"exp": datetime.utcnow() + expires_delta})
    return jwt.encode(to_encode, REFRESH_SECRET_KEY, algorithm=ALGORITHM)


def get_current_user(token: str = Depends(oauth2_scheme), db: Session = Depends(get_db)) -> User:
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        user_id: str = payload.get("sub")
        if user_id is None:
            raise HTTPException(status_code=401, detail="Invalid token")

        user = db.query(User).filter(User.id == int(user_id)).first()
        if user is None:
            raise HTTPException(status_code=404, detail="User not found")

        return user

    except JWTError:
        raise HTTPException(status_code=403, detail="Token is invalid or expired")
    


def generate_random_password(length=6):
    chars = string.ascii_letters + string.digits  # A-Z, a-z, 0-9
    return ''.join(random.choices(chars, k=length))




def generate_unique_staff_id(db: Session) -> str:
    """
    Generate a unique 5-digit staff ID that doesn't exist in the database.
    
    Args:
        db: SQLAlchemy database session
    
    Returns:
        str: A unique 5-digit staff ID (e.g., "74321")
    
    Raises:
        HTTPException: If unable to generate a unique ID after multiple attempts
    """
    max_attempts = 100
    attempts = 0
    
    while attempts < max_attempts:
        # Generate a random 5-digit number
        staff_id = str(random.randint(10000, 99999))
        
        # Check if the ID already exists using SQLAlchemy
        existing_staff = db.query(User).filter(User.staff_id == staff_id).first()
        
        if existing_staff is None:
            return staff_id
        
        attempts += 1
    
    # If we couldn't find a unique ID after max attempts
    raise HTTPException(
        status_code=500,
        detail="Unable to generate a unique staff ID after multiple attempts. Please try again."
    )





# security.py
from passlib.context import CryptContext

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

def verify_password(plain_password, hashed_password):
    return pwd_context.verify(plain_password, hashed_password)

def get_password_hash(password):
    return pwd_context.hash(password)