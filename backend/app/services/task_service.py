import uuid
from datetime import UTC, datetime, time, timedelta
from zoneinfo import ZoneInfo

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import ReminderOffset
from app.models.user import User
from app.repositories.rows import TaskRow
from app.schemas.tasks import TaskCreate, TaskOut, TaskUpdate

APP_TZ = ZoneInfo("Africa/Algiers")
ON_DAY_HOUR = 8


def compute_reminder_at(deadline: datetime | None, offset: str | None) -> datetime | None:
    if deadline is None or offset is None:
        return None
    if offset == ReminderOffset.on_day:
        local_day = deadline.astimezone(APP_TZ).date()
        return datetime.combine(local_day, time(ON_DAY_HOUR), tzinfo=APP_TZ)
    if offset == ReminderOffset.one_day_before:
        return deadline - timedelta(days=1)
    if offset == ReminderOffset.one_hour_before:
        return deadline - timedelta(hours=1)
    return None


def reset_reminders(task) -> None:
    """Call whenever the deadline or the reminder offset is set or changed."""
    reminder_at = compute_reminder_at(task.deadline, task.reminder_offset)
    # A reminder time already in the past would fire instantly, so skip it.
    if reminder_at and reminder_at <= datetime.now(UTC):
        reminder_at = None
    task.reminder_at = reminder_at
    task.reminder_sent_at = None
    task.overdue_notified_at = None


# ---------------------------------------------------------------------------------------------
# CONTRACT ONLY: the functions below are not written yet. They use TaskRepo and
# TaskAssigneeRepo. The status change lives in `task_status_service`.
# A person who is not a member of the task's team gets TASK_NOT_FOUND (404), never FORBIDDEN.
# ---------------------------------------------------------------------------------------------


def task_view(row: TaskRow, now: datetime) -> TaskOut:
    """The `TaskOut` of a task. `is_overdue` and `due_tomorrow` are those of
    `task_status_service` (same rules, so the list and the board always agree)."""
    raise NotImplementedError


async def list_tasks(session: AsyncSession, user: User, team_id: uuid.UUID) -> list[TaskOut]:
    """Every live task of the team, earliest deadline first. Needs `view_team`.
    NOT_FOUND (404) when the person is not in the team."""
    raise NotImplementedError


async def get_task(session: AsyncSession, user: User, task_id: uuid.UUID) -> TaskOut:
    """One task. Needs `view_team`."""
    raise NotImplementedError


async def create_task(
    session: AsyncSession, user: User, team_id: uuid.UUID, body: TaskCreate
) -> TaskOut:
    """Creates a task as `todo`, version 1, and sets its reminder (`reset_reminders`). Needs
    `create_task` and `assign_task`. The assignee gets an alert `assigned` and a push, after the
    commit.

    Errors: VALIDATION_ERROR (422, `detail.errors` names `assignee_id`) when the assignee is not
    a member of the team.
    """
    raise NotImplementedError


async def update_task(
    session: AsyncSession, user: User, task_id: uuid.UUID, body: TaskUpdate
) -> TaskOut:
    """Replaces title, notes, assignee, deadline and reminder; adds 1 to `version`; resets the
    reminders. Needs `edit_task`. A new assignee gets an alert `assigned`. Same errors as
    `create_task`."""
    raise NotImplementedError


async def delete_task(session: AsyncSession, user: User, task_id: uuid.UUID) -> None:
    """Soft delete (`deleted_at`). Needs `delete_task`."""
    raise NotImplementedError
