"""Sign-up, sign-in and password reset. CONTRACT ONLY: the bodies are not written yet.

Uses: UserRepo, PasswordResetTokenRepo (see `app/repositories`) and `app.core.security`
(`hash_password`, `verify_password`, `create_access_token`).
"""

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import ResetStatus
from app.schemas.auth import AuthOut


async def sign_up(
    session: AsyncSession, *, full_name: str, email: str, password: str
) -> AuthOut:
    """Creates the account and signs the person in.

    The email is already trimmed and lower-cased by the schema. The language starts as `en`
    (the app sets it afterwards with `PUT /users/me/language`). The password is stored only as an
    Argon2 hash.

    Errors: EMAIL_TAKEN (409), also when two sign-ups race for one email.
    """
    raise NotImplementedError


async def sign_in(session: AsyncSession, *, email: str, password: str) -> AuthOut:
    """Checks the credentials and returns a new access token.

    Errors: INVALID_CREDENTIALS (401) for a wrong password, an unknown email and a deleted
    account alike, so a person cannot probe which emails have an account. The app sends these
    calls with `skipAuthRedirect`: this 401 means "wrong password", not "session expired".
    """
    raise NotImplementedError


async def request_password_reset(session: AsyncSession, *, email: str) -> None:
    """Starts a reset. The answer is the same whether or not the email has an account.

    When it has one: earlier unused links are invalidated, a random token is made, only its
    SHA-256 hash is stored (`expires_at` = now + `settings.password_reset_minutes`), and the link
    is handed to the email sender.

    Open decision: which email service sends the link is not chosen yet, so that part is outside
    this contract.
    """
    raise NotImplementedError


async def password_reset_status(session: AsyncSession, *, token: str) -> ResetStatus:
    """`pending`, `expired`, `used`, or `none` for an unknown token. Never an error."""
    raise NotImplementedError


async def complete_password_reset(session: AsyncSession, *, token: str, new_password: str) -> None:
    """Sets the new password and marks the link as used.

    Errors: RESET_LINK_INVALID (400) unless the link is pending (unknown, expired or used).
    """
    raise NotImplementedError
