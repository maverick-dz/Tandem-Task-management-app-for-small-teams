import uuid
from datetime import datetime

from pydantic import BaseModel, Field, field_validator

from app.models.enums import Role, TeamPurpose
from app.schemas._validators import TEAM_NAME_MAX, TEAM_NAME_MIN, clean_name


class TeamCreate(BaseModel):
    """Team setup (screen 005). The person who creates a team becomes its Admin."""

    name: str
    purpose: TeamPurpose = TeamPurpose.other

    @field_validator("name")
    @classmethod
    def _name(cls, value: str) -> str:
        return clean_name(value, minimum=TEAM_NAME_MIN, maximum=TEAM_NAME_MAX)


class TeamUpdate(BaseModel):
    """Team settings (screen 046): both fields are sent, as the app does."""

    name: str
    purpose: TeamPurpose

    @field_validator("name")
    @classmethod
    def _name(cls, value: str) -> str:
        return clean_name(value, minimum=TEAM_NAME_MIN, maximum=TEAM_NAME_MAX)


class JoinTeamIn(BaseModel):
    """What the person typed or pasted. The server normalises it (spaces and hyphens
    removed, ASCII letters upper-cased), so a badly formed code answers
    INVALID_INVITE_CODE and not a validation error: nobody can probe which codes exist."""

    invite_code: str = Field(min_length=1, max_length=64)


class TeamOut(BaseModel):
    """The public part of a team. It never carries the invite code."""

    id: uuid.UUID
    name: str
    purpose: TeamPurpose
    created_at: datetime


class TeamWithRoleOut(TeamOut):
    """A team and the signed-in person's place in it."""

    role: Role
    member_count: int = Field(ge=0)


class InviteOut(BaseModel):
    """Only for people who may manage members."""

    team_id: uuid.UUID
    code: str
