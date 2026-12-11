import uuid
from abc import ABC, abstractmethod
from datetime import datetime
from typing import ClassVar

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import ReminderOffset
from app.models.task import Task
from app.repositories.rows import TaskRow


class AbstractTaskRepo(ABC):
    """What the services need from the `tasks` table.

    Tasks of a team. Deleting a task sets `deleted_at` (soft delete). `version` goes up on
    every change.

    Methods take the request's `AsyncSession` first. They add and change rows (flush) but never
    commit: the service decides where the transaction ends.
    """

    _instance: ClassVar["AbstractTaskRepo | None"] = None

    @staticmethod
    def get_instance() -> "AbstractTaskRepo":
        if AbstractTaskRepo._instance is None:
            # Imported here: task_db_repo imports this file.
            from app.repositories.task_db_repo import TaskDBRepo

            AbstractTaskRepo._instance = TaskDBRepo()
        return AbstractTaskRepo._instance

    @staticmethod
    def set_instance(repo: "AbstractTaskRepo | None") -> None:
        """Tests put a fake here (the `TodoDummy` of the course). None goes back to the database."""
        AbstractTaskRepo._instance = repo

    @abstractmethod
    async def list_for_team(self, session: AsyncSession, team_id: uuid.UUID) -> list[TaskRow]:
        """Live tasks of the team, earliest deadline first."""

    @abstractmethod
    async def get(self, session: AsyncSession, task_id: uuid.UUID) -> TaskRow | None:
        """None for an unknown task and for a deleted one alike."""

    @abstractmethod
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

    @abstractmethod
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

    @abstractmethod
    async def soft_delete(self, session: AsyncSession, task: Task, deleted_at: datetime) -> None:
        """Sets `deleted_at`. Assignees and alerts stay."""

    @abstractmethod
    async def count_open_for_user(
        self, session: AsyncSession, team_id: uuid.UUID, user_id: uuid.UUID
    ) -> int:
        """Open tasks the person owns or is assigned to in the team."""
