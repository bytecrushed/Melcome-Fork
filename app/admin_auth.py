from sqladmin.authentication import AuthenticationBackend
from fastapi import Request
from sqlalchemy.orm import Session
from database import get_db
from models import User
from passlib.context import CryptContext

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")


class AdminAuth(AuthenticationBackend):
    async def login(self, request: Request) -> bool:
        form = await request.form()
        email = form.get("username")
        password = form.get("password")

        if not email or not password:
            return False

        db: Session = next(get_db())

        user = db.query(User).filter(User.email == email).first()

        if not user.role == "admin":
            return False
        

        if not user:
            return False

        if not pwd_context.verify(password, user.password_hash):
            return False

        # Optional: restrict to admins only
        # if not user.is_admin:
        #     return False

        print('user is admin')

        request.session["admin_user"] = user.id
        return True

    async def logout(self, request: Request) -> bool:
        request.session.clear()
        return True

    async def authenticate(self, request: Request) -> bool:
        return "admin_user" in request.session
