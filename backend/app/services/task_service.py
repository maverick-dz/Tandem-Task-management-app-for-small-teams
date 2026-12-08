import uuid
from datetime import UTC, datetime, time, timedelta
from zoneinfo import ZoneInfo

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError, ErrorCode, forbidden, not_found
from app.core.permissions import Permission, can
from app.models.enums import NotificationKind, ReminderOffset, TaskStatus
from app.models.user import User
from app.repositories.rows import TaskRow
from app.repositories.task_assignee_repo import AbstractTaskAssigneeRepo
from app.repositories.task_repo import AbstractTaskRepo
from app.repositories.user_repo import AbstractUserRepo
from app.schemas.tasks import TaskCreate, TaskOut, TaskUpdate
from app.services.membership_service import get_membership
from app.services.notification_service import notify_task_assignees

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
# Task CRUD & projection (list, detail, create, update, soft delete).
# The status change lives in `task_status_service`.
# A person who is not a member of the task's team gets 404 (NOT_FOUND / TASK_NOT_FOUND), never 403.
# ---------------------------------------------------------------------------------------------


def task_view(row: TaskRow, now: datetime) -> TaskOut:
    """The `TaskOut` of a task. `is_overdue` and `due_tomorrow` are those of
    `task_status_service` (same rules, so the list and the board always agree)."""
    from app.services.task_status_service import is_due_tomorrow, is_overdue

    task = row.task
    created_by_id = task.created_by if row.created_by_name is not None else None
    return TaskOut(
        id=task.id,
        team_id=task.team_id,
        title=task.title,
        notes=task.notes or "",
        assignee_id=row.assignee_id,
        assignee_name=row.assignee_name,
        created_by_id=created_by_id,
        created_by_name=row.created_by_name,
        deadline=task.deadline,
        reminder_offset=ReminderOffset(task.reminder_offset) if task.reminder_offset else None,
        status=TaskStatus(task.status),
        created_at=task.created_at,
        completed_at=task.completed_at,
        is_overdue=is_overdue(task, now),
        due_tomorrow=is_due_tomorrow(task, now),
        version=task.version,
    )


async def _require_team_permission(
    session: AsyncSession,
    user_id: uuid.UUID,
    team_id: uuid.UUID,
    *permissions: Permission,
    not_found_code: ErrorCode = ErrorCode.NOT_FOUND,
) -> None:
    membership = await get_membership(session, user_id, team_id)
    if membership is None:
        message = (
            "Task not found." if not_found_code == ErrorCode.TASK_NOT_FOUND else "Team not found."
        )
        raise not_found(not_found_code, message)
    if any(not can(membership.role, permission) for permission in permissions):
        raise forbidden()


async def _require_team_assignee(
    session: AsyncSession, team_id: uuid.UUID, assignee_id: uuid.UUID
) -> None:
    membership = await get_membership(session, assignee_id, team_id)
    assignee = await AbstractUserRepo.get_instance().get_by_id(session, assignee_id)
    if membership is None or assignee is None:
        raise AppError(
            ErrorCode.VALIDATION_ERROR,
            422,
            "Invalid request.",
            detail={
                "errors": [
                    {
                        "loc": ["body", "assignee_id"],
                        "msg": "Assignee must be a member of the team.",
                        "type": "value_error",
                    }
                ]
            },
        )


async def list_tasks(session: AsyncSession, user: User, team_id: uuid.UUID) -> list[TaskOut]:
    """Every live task of the team, earliest deadline first. Needs `view_team`.
    NOT_FOUND (404) when the person is not in the team."""
    await _require_team_permission(session, user.id, team_id, Permission.view_team)
    rows = await AbstractTaskRepo.get_instance().list_for_team(session, team_id)
    now = datetime.now(UTC)
    return [task_view(row, now) for row in rows]


async def get_task(session: AsyncSession, user: User, task_id: uuid.UUID) -> TaskOut:
    """One task. Needs `view_team`."""
    row = await AbstractTaskRepo.get_instance().get(session, task_id)
    if row is None:
        raise not_found(ErrorCode.TASK_NOT_FOUND, "Task not found.")
    await _require_team_permission(
        session,
        user.id,
        row.task.team_id,
        Permission.view_team,
        not_found_code=ErrorCode.TASK_NOT_FOUND,
    )
    return task_view(row, datetime.now(UTC))


async def create_task(
    session: AsyncSession, user: User, team_id: uuid.UUID, body: TaskCreate
) -> TaskOut:
    """Creates a task as `todo`, version 1, and sets its reminder (`reset_reminders`). Needs
    `create_task` and `assign_task`. The assignee gets an alert `assigned` and a push, after the
    commit.

    Errors: VALIDATION_ERROR (422, `detail.errors` names `assignee_id`) when the assignee is not
    a member of the team.
    """
    await _require_team_permission(
        session, user.id, team_id, Permission.create_task, Permission.assign_task
    )
    await _require_team_assignee(session, team_id, body.assignee_id)

    task_repo = AbstractTaskRepo.get_instance()
    assignee_repo = AbstractTaskAssigneeRepo.get_instance()

    task = await task_repo.create(
        session,
        team_id=team_id,
        title=body.title,
        notes=body.notes,
        deadline=body.deadline.astimezone(UTC),
        reminder_offset=body.reminder_offset,
        created_by=user.id,
    )
    reset_reminders(task)
    await assignee_repo.assign(
        session, task_id=task.id, user_id=body.assignee_id, status=TaskStatus.todo
    )
    await session.commit()

    created_row = await task_repo.get(session, task.id)
    if created_row is None:
        raise not_found(ErrorCode.TASK_NOT_FOUND, "Task not found.")

    await notify_task_assignees(task.id, NotificationKind.assigned.value)
    return task_view(created_row, datetime.now(UTC))


async def update_task(
    session: AsyncSession, user: User, task_id: uuid.UUID, body: TaskUpdate
) -> TaskOut:
    """Replaces title, notes, assignee, deadline and reminder; adds 1 to `version`; resets the
    reminders. Needs `edit_task`. A new assignee gets an alert `assigned`. Same errors as
    `create_task`."""
    task_repo = AbstractTaskRepo.get_instance()
    assignee_repo = AbstractTaskAssigneeRepo.get_instance()

    row = await task_repo.get(session, task_id)
    if row is None:
        raise not_found(ErrorCode.TASK_NOT_FOUND, "Task not found.")

    await _require_team_permission(
        session,
        user.id,
        row.task.team_id,
        Permission.edit_task,
        not_found_code=ErrorCode.TASK_NOT_FOUND,
    )
    await _require_team_assignee(session, row.task.team_id, body.assignee_id)

    previous_assignee_id = row.assignee_id
    task = await task_repo.update(
        session,
        row.task,
        title=body.title,
        notes=body.notes,
        deadline=body.deadline.astimezone(UTC),
        reminder_offset=body.reminder_offset,
    )
    reset_reminders(task)

    assignee_changed = previous_assignee_id != body.assignee_id
    if assignee_changed:
        await assignee_repo.assign(
            session,
            task_id=task.id,
            user_id=body.assignee_id,
            status=TaskStatus(task.status),
        )
    await session.commit()

    updated_row = await task_repo.get(session, task.id)
    if updated_row is None:
        raise not_found(ErrorCode.TASK_NOT_FOUND, "Task not found.")

    if assignee_changed:
        await notify_task_assignees(task.id, NotificationKind.assigned.value)
    return task_view(updated_row, datetime.now(UTC))


async def delete_task(session: AsyncSession, user: User, task_id: uuid.UUID) -> None:
    """Soft delete (`deleted_at`). Needs `delete_task`."""
    task_repo = AbstractTaskRepo.get_instance()
    row = await task_repo.get(session, task_id)
    if row is None:
        raise not_found(ErrorCode.TASK_NOT_FOUND, "Task not found.")

    await _require_team_permission(
        session,
        user.id,
        row.task.team_id,
        Permission.delete_task,
        not_found_code=ErrorCode.TASK_NOT_FOUND,
    )
    await task_repo.soft_delete(session, row.task, datetime.now(UTC))
    await session.commit()
