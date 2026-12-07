import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import TaskStatus
from app.models.task_assignee import TaskAssignee
from app.repositories.tables.task_assignee_table import TaskAssigneeTable
from app.repositories.task_assignee_repo import AbstractTaskAssigneeRepo


class TaskAssigneeDBRepo(AbstractTaskAssigneeRepo):
    """`task_assignees` on Neon, through `TaskAssigneeTable`."""

    def __init__(self) -> None:
        self._table = TaskAssigneeTable.get_instance()

    async def get(
        self,
        session: AsyncSession,
        task_id: uuid.UUID,
        user_id: uuid.UUID,
    ) -> TaskAssignee | None:
        """Used to check that the caller owns the task."""
        return await self._table.find(session, task_id, user_id)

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
        await self._table.delete_for_task(session, task_id)
        row = TaskAssignee(task_id=task_id, user_id=user_id, status=status.value)
        return await self._table.insert_record(session, row)

    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
        await self._table.delete_for_user(session, user_id)
