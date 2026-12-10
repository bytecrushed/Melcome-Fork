from fastapi_mail import FastMail, MessageSchema, ConnectionConfig, MessageType
from jinja2 import Environment, FileSystemLoader
import os



smtp_host = os.getenv("SMTP_HOST") or os.getenv("MAIL_SERVER")
smtp_port = int(os.getenv("SMTP_PORT") or os.getenv("MAIL_PORT") or "465")
smtp_user = os.getenv("SMTP_USER") or os.getenv("MAIL_USERNAME")
smtp_password = os.getenv("SMTP_PASSWORD") or os.getenv("MAIL_PASSWORD")
use_ssl = smtp_port == 465

conf = ConnectionConfig(
    MAIL_USERNAME=smtp_user,
    MAIL_PASSWORD=smtp_password,
    MAIL_FROM=os.getenv("MAIL_FROM") or smtp_user,
    MAIL_PORT=smtp_port,
    MAIL_SERVER=smtp_host,
    MAIL_STARTTLS=not use_ssl,
    MAIL_SSL_TLS=use_ssl,
    USE_CREDENTIALS = True,
    SUPPRESS_SEND=False,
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
