import uuid

from sqlalchemy import delete, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.task_assignee import TaskAssignee
from app.repositories.db_base_table import DBBaseTable


class TaskAssigneeTable(DBBaseTable[TaskAssignee]):
    """The `task_assignees` table.

    Who a task belongs to. Version 1 has one assignee per task; the row keeps a per-person
    status for the later "several assignees" feature.
    """

    model = TaskAssignee

    # Queries of this table beyond the common ones.
    async def find(
        self,
        session: AsyncSession,
        task_id: uuid.UUID,
        user_id: uuid.UUID,
    ) -> TaskAssignee | None:
        """The row of one person on one task."""
        return await session.scalar(
            select(TaskAssignee).where(
                TaskAssignee.task_id == task_id,
                TaskAssignee.user_id == user_id,
            )
        )

    async def delete_for_task(self, session: AsyncSession, task_id: uuid.UUID) -> None:
        """Removes every assignee of the task."""
        await session.execute(delete(TaskAssignee).where(TaskAssignee.task_id == task_id))
        await session.flush()

    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
        await session.execute(delete(TaskAssignee).where(TaskAssignee.user_id == user_id))
        await session.flush()
