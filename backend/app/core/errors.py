import enum
from typing import Any

from fastapi import FastAPI, Request
from fastapi.encoders import jsonable_encoder
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from sqlalchemy.exc import DBAPIError


class ErrorCode(str, enum.Enum):
    """Stable codes the app maps to translated messages (never English text)."""

    UNAUTHENTICATED = "UNAUTHENTICATED"
    INVALID_CREDENTIALS = "INVALID_CREDENTIALS"
    FORBIDDEN = "FORBIDDEN"
    NOT_FOUND = "NOT_FOUND"
    VALIDATION_ERROR = "VALIDATION_ERROR"
    EMAIL_TAKEN = "EMAIL_TAKEN"
    LAST_ADMIN = "LAST_ADMIN"
    TASK_NOT_FOUND = "TASK_NOT_FOUND"
    NOT_ASSIGNEE = "NOT_ASSIGNEE"
    TASK_CONFLICT = "TASK_CONFLICT"
    PLAN_REQUIRED = "PLAN_REQUIRED"
    # Teams and sign-in flows of the app (the app's `mock_errors.dart` already uses them).
    INVALID_INVITE_CODE = "INVALID_INVITE_CODE"  # badly formed or unknown: they look the same
    ALREADY_MEMBER = "ALREADY_MEMBER"
    RESET_LINK_INVALID = "RESET_LINK_INVALID"
    MEMBER_HAS_OPEN_TASKS = "MEMBER_HAS_OPEN_TASKS"  # reassign open tasks first (409)
    CONFLICT = "CONFLICT"  # a database rule refused the change (409)
    # Comments and Neon Object Storage attachments (N collaboration feature).
    COMMENT_NOT_FOUND = "COMMENT_NOT_FOUND"
    ATTACHMENT_NOT_FOUND = "ATTACHMENT_NOT_FOUND"
    FILE_TOO_LARGE = "FILE_TOO_LARGE"
    STORAGE_UNAVAILABLE = "STORAGE_UNAVAILABLE"
    NOT_IMPLEMENTED = "NOT_IMPLEMENTED"


class AppError(Exception):
    def __init__(
        self,
        code: ErrorCode,
        status_code: int,
        message: str | None = None,
        detail: dict[str, Any] | None = None,
    ) -> None:
        super().__init__(message or code.value)
        self.code = code
        self.status_code = status_code
        self.message = message or code.value
        self.detail = detail or {}


def unauthenticated() -> AppError:
    return AppError(ErrorCode.UNAUTHENTICATED, 401, "Sign in to continue.")


def forbidden(code: ErrorCode = ErrorCode.FORBIDDEN, message: str = "Not allowed.") -> AppError:
    return AppError(code, 403, message)


def not_found(code: ErrorCode = ErrorCode.NOT_FOUND, message: str = "Not found.") -> AppError:
    return AppError(code, 404, message)


def register_error_handlers(app: FastAPI) -> None:
    @app.exception_handler(AppError)
    async def _app_error(_: Request, exc: AppError) -> JSONResponse:
        body = {"code": exc.code.value, "message": exc.message, "detail": exc.detail}
        return JSONResponse(status_code=exc.status_code, content=jsonable_encoder(body))

    @app.exception_handler(NotImplementedError)
    async def _not_implemented(_: Request, exc: NotImplementedError) -> JSONResponse:
        body = {
            "code": ErrorCode.NOT_IMPLEMENTED.value,
            "message": "Not implemented yet.",
            "detail": {},
        }
        return JSONResponse(status_code=501, content=body)

    @app.exception_handler(RequestValidationError)
    async def _validation_error(_: Request, exc: RequestValidationError) -> JSONResponse:
        errors = [
            {"loc": list(e.get("loc", ())), "msg": e.get("msg", ""), "type": e.get("type", "")}
            for e in exc.errors()
        ]
        body = {
            "code": ErrorCode.VALIDATION_ERROR.value,
            "message": "Invalid request.",
            "detail": {"errors": errors},
        }
        return JSONResponse(status_code=422, content=jsonable_encoder(body))
    @app.exception_handler(DBAPIError)
    async def _database_rule(_: Request, exc: DBAPIError) -> JSONResponse:
        code = getattr(exc.orig, "sqlstate", None) or getattr(exc.orig, "pgcode", None)
        if code != "P0001":  # only exceptions raised by our own triggers
            raise exc
        cause = getattr(exc.orig, "__cause__", None)
        message = getattr(cause, "message", None) or "That change breaks a team rule."
        body = {"code": ErrorCode.CONFLICT.value, "message": message, "detail": {}}
        return JSONResponse(status_code=409, content=body)
