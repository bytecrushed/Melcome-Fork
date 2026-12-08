from fastapi_mail import FastMail, MessageSchema, ConnectionConfig, MessageType
from jinja2 import Environment, FileSystemLoader
import os



conf = ConnectionConfig(
    MAIL_USERNAME = os.getenv('MAIL_USERNAME'),
    MAIL_PASSWORD = os.getenv('MAIL_PASSWORD'),
    MAIL_FROM = os.getenv('MAIL_FROM'),
    MAIL_PORT = 465,
    MAIL_SERVER = os.getenv('MAIL_SERVER'),
    # MAIL_TLS = False,
    # MAIL_SSL = True,
    MAIL_STARTTLS=False,
    MAIL_SSL_TLS=True,
    USE_CREDENTIALS = True,
    TEMPLATE_FOLDER = os.path.join(os.path.dirname(__file__), "templates"),
)

env = Environment(loader=FileSystemLoader(conf.TEMPLATE_FOLDER))

async def register_email(email: str, staff_id: str, temp_password: str):
    template = env.get_template("register.html")
    html_body = template.render(staff_id=staff_id, temp_password=temp_password)

    message = MessageSchema(
        subject="Your Guard Account Created",
        recipients=[email],
        body=html_body,
        subtype=MessageType.html
    )

    fm = FastMail(conf)
    await fm.send_message(message)



async def reset_password_email(email: str, staff_id: str, temp_password: str):
    template = env.get_template("password_reset.html")
    html_body = template.render(staff_id=staff_id, temp_password=temp_password)

    message = MessageSchema(
        subject="Password Reset",
        recipients=[email],
        body=html_body,
        subtype=MessageType.html
    )

    fm = FastMail(conf)
    await fm.send_message(message)
