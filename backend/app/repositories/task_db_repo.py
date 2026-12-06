from datetime import datetime
import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import ReminderOffset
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
        raise NotImplementedError

    async def get(self, session: AsyncSession, task_id: uuid.UUID) -> TaskRow | None:
        """None for an unknown task and for a deleted one alike."""
        raise NotImplementedError

    async def create(
        self,
        session: AsyncSession,
        *,
        team_id: uuid.UUID,
        title: str,
        notes: str,
        deadline: datetime,
        reminder_offset: ReminderOffset,
        created_by: uuid.UUID,
    ) -> Task:
        """Adds the task as `todo`, version 1. The service sets the reminder times
        (`reset_reminders`) and adds the assignee."""
        raise NotImplementedError

    async def update(
        self,
        session: AsyncSession,
        task: Task,
        *,
        title: str,
        notes: str,
        deadline: datetime,
        reminder_offset: ReminderOffset,
    ) -> Task:
        """Changes the fields and adds 1 to `version`."""
        raise NotImplementedError

    async def soft_delete(self, session: AsyncSession, task: Task, deleted_at: datetime) -> None:
        """Sets `deleted_at`. Assignees and alerts stay."""
        raise NotImplementedError
