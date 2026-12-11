import asyncio
import logging
import smtplib
from email.message import EmailMessage

from app.core.config import settings

logger = logging.getLogger(__name__)


class SmtpResetEmailSender:
    """Sends the reset link through an SMTP server (Gmail, Brevo, ...).

    Never raises and never logs the token or the password.
    """

    async def send(self, email: str, token: str) -> None:
        link = f"{settings.public_base_url.rstrip('/')}/reset#token={token}"
        minutes = settings.password_reset_minutes
        message = EmailMessage()
        message["From"] = settings.mail_from or settings.smtp_user
        message["To"] = email
        message["Subject"] = "Reset your Tandem password"
        message.set_content(
            "Someone asked to reset your Tandem password.\n\n"
            f"Open this link on your phone: {link}\n\n"
            f"It works once and expires in {minutes} minutes. "
            "If this was not you, ignore this email."
        )
        message.add_alternative(
            "<p>Someone asked to reset your Tandem password.</p>"
            f'<p><a href="{link}">Choose a new password</a></p>'
            f"<p>The link works once and expires in {minutes} minutes. "
            "If this was not you, ignore this email.</p>",
            subtype="html",
        )
        try:
            await asyncio.to_thread(self._send_blocking, message)
        except Exception:
            logger.exception("Could not send the reset email over SMTP")

    @staticmethod
    def _send_blocking(message: EmailMessage) -> None:
        host, port = settings.smtp_host, settings.smtp_port
        if port == 465:
            with smtplib.SMTP_SSL(host, port, timeout=10) as smtp:
                smtp.login(settings.smtp_user, settings.smtp_password)
                smtp.send_message(message)
        else:
            with smtplib.SMTP(host, port, timeout=10) as smtp:
                smtp.starttls()
                smtp.login(settings.smtp_user, settings.smtp_password)
                smtp.send_message(message)