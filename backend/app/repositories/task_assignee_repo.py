import uuid
from abc import ABC, abstractmethod
from typing import ClassVar

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import TaskStatus
from app.models.task_assignee import TaskAssignee


class AbstractTaskAssigneeRepo(ABC):
    """What the services need from the `task_assignees` table.

    Who a task belongs to. Version 1 has one assignee per task; the row keeps a per-person
    status for the later "several assignees" feature.

    Methods take the request's `AsyncSession` first. They add and change rows (flush) but never
    commit: the service decides where the transaction ends.
    """

    _instance: ClassVar["AbstractTaskAssigneeRepo | None"] = None

    @staticmethod
    def get_instance() -> "AbstractTaskAssigneeRepo":
        if AbstractTaskAssigneeRepo._instance is None:
            # Imported here: task_assignee_db_repo imports this file.
            from app.repositories.task_assignee_db_repo import TaskAssigneeDBRepo

            AbstractTaskAssigneeRepo._instance = TaskAssigneeDBRepo()
        return AbstractTaskAssigneeRepo._instance

    @staticmethod
    def set_instance(repo: "AbstractTaskAssigneeRepo | None") -> None:
        """Tests put a fake here (the `TodoDummy` of the course). None goes back to the database."""
        AbstractTaskAssigneeRepo._instance = repo

    @abstractmethod
    async def get(
        self,
        session: AsyncSession,
        task_id: uuid.UUID,
        user_id: uuid.UUID,
    ) -> TaskAssignee | None:
        """Used to check that the caller owns the task."""

    @abstractmethod
    async def assign(
        self,
        session: AsyncSession,
        *,
        task_id: uuid.UUID,
        user_id: uuid.UUID,
        status: TaskStatus,
    ) -> TaskAssignee:
        """Makes the person the assignee and replaces the previous one (one assignee in
        version 1)."""

    @abstractmethod
    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
