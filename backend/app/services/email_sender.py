import logging

import httpx

from app.core.config import settings

logger = logging.getLogger(__name__)


class ResendResetEmailSender:
    """Sends the reset link through Resend. Never raises and never logs the token."""

    async def send(self, email: str, token: str) -> None:
        link = f"{settings.public_base_url.rstrip('/')}/reset#token={token}"
        minutes = settings.password_reset_minutes
        payload = {
            "from": settings.mail_from,
            "to": [email],
            "subject": "Reset your Tandem password",
            "text": (
                "Someone asked to reset your Tandem password.\n\n"
                f"Open this link on your phone: {link}\n\n"
                f"It works once and expires in {minutes} minutes. "
                "If this was not you, ignore this email."
            ),
            "html": (
                "<p>Someone asked to reset your Tandem password.</p>"
                f'<p><a href="{link}">Choose a new password</a></p>'
                f"<p>The link works once and expires in {minutes} minutes. "
                "If this was not you, ignore this email.</p>"
            ),
        }
        try:
            async with httpx.AsyncClient(timeout=8) as client:
                response = await client.post(
                    "https://api.resend.com/emails",
                    headers={"Authorization": f"Bearer {settings.resend_api_key}"},
                    json=payload,
                )
            if response.status_code >= 400:
                logger.error("Resend refused the reset email: HTTP %s", response.status_code)
        except httpx.HTTPError:
            logger.exception("Could not reach Resend")