"""Sign-up, sign-in and password reset.

Uses: UserRepo, PasswordResetTokenRepo (see `app/repositories`) and `app.core.security`
(`hash_password`, `verify_password`, `create_access_token`).
"""

import hashlib
import secrets
from datetime import UTC, datetime, timedelta
from typing import Protocol

from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.errors import AppError, ErrorCode
from app.core.security import create_access_token, hash_password, verify_password
from app.models.consent import Consent
from app.models.enums import Language, ResetStatus
from app.models.user import User
from app.repositories.password_reset_token_repo import AbstractPasswordResetTokenRepo
from app.repositories.user_repo import AbstractUserRepo
from app.schemas.auth import AuthOut
from app.schemas.users import ConsentOut, UserOut
from app.services import user_service
from app.services.email_sender import SmtpResetEmailSender


class ResetEmailSender(Protocol):
    """Hook for delivering password-reset links once an email provider is chosen."""

    async def send(self, email: str, token: str) -> None: ...


class NullResetEmailSender:
    async def send(self, email: str, token: str) -> None:
        return None


_reset_sender: ResetEmailSender | None = None


def get_reset_sender() -> ResetEmailSender:
    global _reset_sender
    if _reset_sender is None:
        smtp_ready = settings.smtp_host and settings.smtp_user and settings.smtp_password
        _reset_sender = (
            SmtpResetEmailSender()
            if smtp_ready and settings.public_base_url
            else NullResetEmailSender()
        )
    return _reset_sender


def set_reset_sender(sender: ResetEmailSender | None) -> None:
    """Swap the reset-email sender (tests). Passing None restores the default."""
    global _reset_sender
    _reset_sender = sender


def _hash_token(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8")).hexdigest()


def _user_out(user: User, consent: Consent | None) -> UserOut:
    return UserOut(
        id=user.id,
        email=user.email,
        full_name=user.full_name,
        language=Language(user.language),
        consent=(
            ConsentOut(policy_version=consent.policy_version, accepted_at=consent.agreed_at)
            if consent
            else None
        ),
    )


def _auth_out(user: User, consent: Consent | None) -> AuthOut:
    return AuthOut(
        access_token=create_access_token(user.id),
        expires_in=settings.access_token_minutes * 60,
        user=_user_out(user, consent),
    )


async def sign_up(session: AsyncSession, *, full_name: str, email: str, password: str) -> AuthOut:
    """Creates the account and signs the person in.

    The email is already trimmed and lower-cased by the schema. The language starts as `en`
    (the app sets it afterwards with `PUT /users/me/language`). The password is stored only as an
    Argon2 hash.

    Errors: EMAIL_TAKEN (409), also when two sign-ups race for one email.
    """
    user_repo = AbstractUserRepo.get_instance()
    if await user_repo.email_taken(session, email):
        raise AppError(ErrorCode.EMAIL_TAKEN, 409, "This email is already used.")

    try:
        user = await user_repo.create(
            session,
            email=email,
            password_hash=hash_password(password),
            full_name=full_name,
            language=Language.en,
        )
        await session.commit()
    except IntegrityError as exc:
        await session.rollback()
        raise AppError(ErrorCode.EMAIL_TAKEN, 409, "This email is already used.") from exc

    return _auth_out(user, None)


async def sign_in(session: AsyncSession, *, email: str, password: str) -> AuthOut:
    """Checks the credentials and returns a new access token.

    Errors: INVALID_CREDENTIALS (401) for a wrong password, an unknown email and a deleted
    account alike, so a person cannot probe which emails have an account. The app sends these
    calls with `skipAuthRedirect`: this 401 means "wrong password", not "session expired".
    """
    user_repo = AbstractUserRepo.get_instance()
    user = await user_repo.get_by_email(session, email)
    if user is None or not user.password_hash or not verify_password(password, user.password_hash):
        raise AppError(ErrorCode.INVALID_CREDENTIALS, 401, "Invalid email or password.")

    consent = await user_service.latest_consent(session, user.id)
    return _auth_out(user, consent)


async def request_password_reset(session: AsyncSession, *, email: str) -> None:
    """Starts a reset. The answer is the same whether or not the email has an account.

    When it has one: earlier unused links are invalidated, a random token is made, only its
    SHA-256 hash is stored (`expires_at` = now + `settings.password_reset_minutes`), and the link
    is handed to the email sender.

    Open decision: which email service sends the link is not chosen yet, so that part is outside
    this contract.
    """
    user_repo = AbstractUserRepo.get_instance()
    user = await user_repo.get_by_email(session, email)
    if user is None:
        return

    reset_repo = AbstractPasswordResetTokenRepo.get_instance()
    now = datetime.now(UTC)
    latest = await reset_repo.latest_created_at(session, user.id)
    if latest is not None and now - latest < timedelta(seconds=60):
        return  # same 202 as always, no second email
    await reset_repo.invalidate_pending_for_user(session, user.id, now)

    token = secrets.token_urlsafe(32)
    expires_at = now + timedelta(minutes=settings.password_reset_minutes)
    await reset_repo.create(
        session,
        user_id=user.id,
        token_hash=_hash_token(token),
        expires_at=expires_at,
    )
    await session.commit()
    await get_reset_sender().send(user.email, token)


async def password_reset_status(session: AsyncSession, *, token: str) -> ResetStatus:
    """`pending`, `expired`, `used`, or `none` for an unknown token. Never an error."""
    reset_repo = AbstractPasswordResetTokenRepo.get_instance()
    row = await reset_repo.get_by_hash(session, _hash_token(token))
    if row is None:
        return ResetStatus.none
    if row.used_at is not None:
        return ResetStatus.used

    user = await AbstractUserRepo.get_instance().get_by_id(session, row.user_id)
    if user is None:
        return ResetStatus.none
    if row.expires_at <= datetime.now(UTC):
        return ResetStatus.expired
    return ResetStatus.pending


async def complete_password_reset(session: AsyncSession, *, token: str, new_password: str) -> None:
    """Sets the new password and marks the link as used.

    Errors: RESET_LINK_INVALID (400) unless the link is pending (unknown, expired or used).
    """
    reset_repo = AbstractPasswordResetTokenRepo.get_instance()
    user_repo = AbstractUserRepo.get_instance()

    row = await reset_repo.get_by_hash(session, _hash_token(token))
    now = datetime.now(UTC)
    if row is None or row.used_at is not None or row.expires_at <= now:
        raise AppError(
            ErrorCode.RESET_LINK_INVALID, 400, "This password reset link is invalid or expired."
        )

    user = await user_repo.get_by_id(session, row.user_id)
    if user is None:
        raise AppError(
            ErrorCode.RESET_LINK_INVALID, 400, "This password reset link is invalid or expired."
        )

    await user_repo.set_password_hash(session, user, hash_password(new_password))
    await reset_repo.mark_used(session, row, now)
    await session.commit()
