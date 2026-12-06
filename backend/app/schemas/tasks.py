import uuid
from datetime import datetime

from pydantic import AwareDatetime, BaseModel, Field, field_validator

from app.models.enums import ReminderOffset, TaskStatus
from app.schemas._validators import TASK_NOTES_MAX, TASK_TITLE_MAX, clean_name


class TaskCreate(BaseModel):
    """New task (screen 008). The assignee must be a member of the team."""

    title: str
    notes: str = Field(default="", max_length=TASK_NOTES_MAX)
    assignee_id: uuid.UUID
    deadline: AwareDatetime  # a time zone is required: the app sends UTC
    reminder_offset: ReminderOffset = ReminderOffset.one_day_before

    @field_validator("title")
    @classmethod
    def _title(cls, value: str) -> str:
        return clean_name(value, minimum=1, maximum=TASK_TITLE_MAX)


class TaskUpdate(BaseModel):
    """Edit task: every field is sent, as the app does (a full replacement)."""

    title: str
    notes: str = Field(max_length=TASK_NOTES_MAX)
    assignee_id: uuid.UUID
    deadline: AwareDatetime
    reminder_offset: ReminderOffset

    @field_validator("title")
    @classmethod
    def _title(cls, value: str) -> str:
        return clean_name(value, minimum=1, maximum=TASK_TITLE_MAX)


class TaskOut(BaseModel):
    """A task as the Dashboard, Tasks, Task detail and Progress screens read it.

    `is_overdue` and `due_tomorrow` are computed by the server (Africa/Algiers day), so
    every phone agrees. The assignee and the creator are null when their account is gone.
    """

    id: uuid.UUID
    team_id: uuid.UUID
    title: str
    notes: str
    assignee_id: uuid.UUID | None
    assignee_name: str | None
    created_by_id: uuid.UUID | None
    created_by_name: str | None
    deadline: datetime
    reminder_offset: ReminderOffset | None
    status: TaskStatus
    created_at: datetime
    completed_at: datetime | None
    is_overdue: bool
    due_tomorrow: bool
    version: int
