import uuid
from datetime import UTC, datetime

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import ReminderOffset, TaskStatus
from app.models.task import Task
from app.repositories.rows import TaskRow
from app.repositories.tables.task_table import TaskTable
from app.repositories.task_repo import AbstractTaskRepo


class TaskDBRepo(AbstractTaskRepo):
    """`tasks` on Neon, through `TaskTable`."""

    def __init__(self) -> None:
        self._table = TaskTable.get_instance()

    async def list_for_team(self, session: AsyncSession, team_id: uuid.UUID) -> list[TaskRow]:
        """Live tasks of the team, earliest deadline first."""
        return await self._table.rows_for_team(session, team_id)

    async def get(self, session: AsyncSession, task_id: uuid.UUID) -> TaskRow | None:
        """None for an unknown task and for a deleted one alike."""
        return await self._table.row_by_id(session, task_id)

    async def create(
        self,
        session: AsyncSession,
        *,
        team_id: uuid.UUID,
        title: str,
        notes: str,
        deadline: datetime,
        reminder_offset: ReminderOffset,
        owner_id: uuid.UUID,
        created_by: uuid.UUID,
    ) -> Task:
        """Adds the task as `todo`, version 1. The service resets reminder flags
        (`reset_reminders`) and adds the assignee."""
        task = Task(
            team_id=team_id,
            title=title,
            notes=notes,
            deadline=deadline,
            status=TaskStatus.todo.value,
            reminder=reminder_offset.value,
            version=1,
            owner_id=owner_id,
            created_by=created_by,
        )
        return await self._table.insert_record(session, task)

    async def update(
        self,
        session: AsyncSession,
        task: Task,
        *,
        title: str,
        notes: str,
        deadline: datetime,
        reminder_offset: ReminderOffset,
        owner_id: uuid.UUID | None = None,
    ) -> Task:
        """Changes the fields and adds 1 to `version`."""
        values: dict = {
            "title": title,
            "notes": notes,
            "deadline": deadline,
            "reminder": reminder_offset.value,
            "version": task.version + 1,
            "updated_at": datetime.now(UTC),
        }
        if owner_id is not None:
            values["owner_id"] = owner_id
        return await self._table.update_record(session, task, values)

    async def soft_delete(self, session: AsyncSession, task: Task, deleted_at: datetime) -> None:
        """Sets `deleted_at`. Assignees and alerts stay."""
        await self._table.update_record(session, task, {"deleted_at": deleted_at})
    
    async def count_open_for_user(self, session, team_id, user_id) -> int:
        return await self._table.count_open_for_user(session, team_id, user_id)
