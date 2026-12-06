from typing import Literal

from pydantic import BaseModel, Field, field_validator

from app.models.enums import ResetStatus
from app.schemas._validators import (
    FULL_NAME_MAX,
    FULL_NAME_MIN,
    PASSWORD_MAX,
    PASSWORD_MIN,
    clean_email,
    clean_name,
)
from app.schemas.users import UserOut


class SignUpIn(BaseModel):
    """Screen 003."""

    full_name: str
    email: str
    password: str = Field(min_length=PASSWORD_MIN, max_length=PASSWORD_MAX)

    @field_validator("full_name")
    @classmethod
    def _name(cls, value: str) -> str:
        return clean_name(value, minimum=FULL_NAME_MIN, maximum=FULL_NAME_MAX)

    @field_validator("email")
    @classmethod
    def _email(cls, value: str) -> str:
        return clean_email(value)


class SignInIn(BaseModel):
    """Screens 004 and 043. Only *a* password is required: the length rule is for sign-up."""

    email: str
    password: str = Field(min_length=1, max_length=PASSWORD_MAX)

    @field_validator("email")
    @classmethod
    def _email(cls, value: str) -> str:
        return clean_email(value)


class AuthOut(BaseModel):
    """What sign-up and sign-in answer. The app keeps `access_token` and sends it as
    `Authorization: Bearer <token>`; `user` is what `GET /users/me` returns."""

    access_token: str
    token_type: Literal["bearer"] = "bearer"
    expires_in: int  # seconds
    user: UserOut


class PasswordResetRequestIn(BaseModel):
    email: str

    @field_validator("email")
    @classmethod
    def _email(cls, value: str) -> str:
        return clean_email(value)


class PasswordResetStatusOut(BaseModel):
    status: ResetStatus


class PasswordResetCompleteIn(BaseModel):
    """`token` comes from the link in the email."""

    token: str = Field(min_length=16, max_length=256)
    new_password: str = Field(min_length=PASSWORD_MIN, max_length=PASSWORD_MAX)
