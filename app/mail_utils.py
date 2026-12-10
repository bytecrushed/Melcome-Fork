import httpx
from jinja2 import Environment, FileSystemLoader
import os


env = Environment(loader=FileSystemLoader(os.path.join(os.path.dirname(__file__), "templates")))


class EmailDeliveryError(Exception):
    pass


async def _send_email(email: str, subject: str, html_body: str):
    api_key = os.getenv("RESEND_API_KEY")
    sender = os.getenv("EMAIL_FROM")
    if not api_key or not sender:
        raise EmailDeliveryError("RESEND_API_KEY and EMAIL_FROM must be configured")

    try:
        async with httpx.AsyncClient(timeout=httpx.Timeout(15.0, connect=5.0)) as client:
            response = await client.post(
                "https://api.resend.com/emails",
                headers={"Authorization": f"Bearer {api_key}"},
                json={
                    "from": sender,
                    "to": [email],
                    "subject": subject,
                    "html": html_body,
                },
            )
            response.raise_for_status()
    except httpx.HTTPError as exc:
        raise EmailDeliveryError("Resend API request failed") from exc

async def register_email(email: str, staff_id: str, temp_password: str):
    template = env.get_template("register.html")
    html_body = template.render(staff_id=staff_id, temp_password=temp_password)
    await _send_email(email, "Your Guard Account Created", html_body)


async def reset_password_email(email: str, staff_id: str, temp_password: str):
    template = env.get_template("password_reset.html")
    html_body = template.render(staff_id=staff_id, temp_password=temp_password)
    await _send_email(email, "Password Reset", html_body)
