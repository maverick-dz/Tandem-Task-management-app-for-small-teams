import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.task import Task
from app.repositories.db_base_table import DBBaseTable
from app.repositories.rows import TaskRow


class TaskTable(DBBaseTable[Task]):
    """The `tasks` table.

    Tasks of a team. Deleting a task sets `deleted_at` (soft delete). `version` goes up on
    every change.
    """

    model = Task

    # Queries of this table beyond the common ones.
    async def rows_for_team(self, session: AsyncSession, team_id: uuid.UUID) -> list[TaskRow]:
        """Live tasks of the team with the assignee and the creator joined."""
        raise NotImplementedError

    async def row_by_id(self, session: AsyncSession, task_id: uuid.UUID) -> TaskRow | None:
        """One live task with the assignee and the creator joined."""
        raise NotImplementedError
