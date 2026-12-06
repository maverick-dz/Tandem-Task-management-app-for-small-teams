"""Sign-up, sign-in and password reset. CONTRACT ONLY: every body is `raise NotImplementedError`
(the API answers 501 NOT_IMPLEMENTED until it is written). Rules live in `auth_service`."""

from fastapi import APIRouter, Query, Response, status

from app.api.docs import errors
from app.core.deps import DbSession
from app.core.errors import ErrorCode
from app.schemas.auth import (
    AuthOut,
    PasswordResetCompleteIn,
    PasswordResetRequestIn,
    PasswordResetStatusOut,
    SignInIn,
    SignUpIn,
)

router = APIRouter(prefix="/auth", tags=["auth"])


@router.post(
    "/sign-up",
    response_model=AuthOut,
    status_code=status.HTTP_201_CREATED,
    responses=errors((409, ErrorCode.EMAIL_TAKEN), (422, ErrorCode.VALIDATION_ERROR)),
)
async def sign_up(body: SignUpIn, session: DbSession) -> AuthOut:
    """Create an account and sign in (screen 003). No token needed.

    Request: `{full_name, email, password}`. Answer: `{access_token, token_type, expires_in,
    user}`. The app keeps the token and sends `Authorization: Bearer <token>`.
    """
    raise NotImplementedError


@router.post(
    "/sign-in",
    response_model=AuthOut,
    responses=errors((401, ErrorCode.INVALID_CREDENTIALS), (422, ErrorCode.VALIDATION_ERROR)),
)
async def sign_in(body: SignInIn, session: DbSession) -> AuthOut:
    """Sign in (screens 004 and 043). No token needed.

    A wrong password, an unknown email and a deleted account all answer INVALID_CREDENTIALS.
    """
    raise NotImplementedError


@router.post(
    "/password-reset/request",
    status_code=status.HTTP_202_ACCEPTED,
    responses=errors((422, ErrorCode.VALIDATION_ERROR)),
)
async def request_password_reset(body: PasswordResetRequestIn, session: DbSession) -> Response:
    """Ask for a reset link (screen 016, then 017).

    Always 202 with an empty body, whether or not the email has an account."""
    raise NotImplementedError


@router.get("/password-reset/status", response_model=PasswordResetStatusOut)
async def password_reset_status(
    session: DbSession, token: str = Query(min_length=16, max_length=256)
) -> PasswordResetStatusOut:
    """Where a link stands: `pending`, `expired`, `used` or `none` (unknown). Never an error."""
    raise NotImplementedError


@router.post(
    "/password-reset/complete",
    status_code=status.HTTP_204_NO_CONTENT,
    responses=errors((400, ErrorCode.RESET_LINK_INVALID), (422, ErrorCode.VALIDATION_ERROR)),
)
async def complete_password_reset(body: PasswordResetCompleteIn, session: DbSession) -> Response:
    """Set the new password (screen 042). RESET_LINK_INVALID unless the link is `pending`."""
    raise NotImplementedError
