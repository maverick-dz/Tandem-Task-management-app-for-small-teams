import uuid

from sqlalchemy import and_, select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import aliased

from app.models.task import Task
from app.models.task_assignee import TaskAssignee
from app.models.user import User
from app.repositories.db_base_table import DBBaseTable
from app.repositories.rows import TaskRow
from app.models.enums import TaskStatus

from sqlalchemy import func
from sqlalchemy import or_

class TaskTable(DBBaseTable[Task]):
    """The `tasks` table.

    Tasks of a team. Deleting a task sets `deleted_at` (soft delete). `version` goes up on
    every change.
    """

    model = Task

    @staticmethod
    def _row_select():
        assignee_user = aliased(User)
        creator_user = aliased(User)
        return (
            select(
                Task,
                assignee_user.id,
                assignee_user.full_name,
                creator_user.full_name,
            )
            .outerjoin(TaskAssignee, TaskAssignee.task_id == Task.id)
            .outerjoin(
                assignee_user,
                and_(assignee_user.id == TaskAssignee.user_id, assignee_user.deleted_at.is_(None)),
            )
            .outerjoin(
                creator_user,
                and_(creator_user.id == Task.created_by, creator_user.deleted_at.is_(None)),
            )
        )

    # Queries of this table beyond the common ones.
    async def rows_for_team(self, session: AsyncSession, team_id: uuid.UUID) -> list[TaskRow]:
        """Live tasks of the team with the assignee and the creator joined."""
        stmt = (
            self._row_select()
            .where(Task.team_id == team_id, Task.deleted_at.is_(None))
            .order_by(Task.deadline.asc(), Task.created_at.asc(), Task.id.asc())
        )
        rows = (await session.execute(stmt)).all()
        result: list[TaskRow] = []
        seen: set[uuid.UUID] = set()
        for task, assignee_id, assignee_name, created_by_name in rows:
            if task.id in seen:
                continue
            seen.add(task.id)
            result.append(
                TaskRow(
                    task=task,
                    assignee_id=assignee_id,
                    assignee_name=assignee_name,
                    created_by_name=created_by_name,
                )
            )
        return result

    async def row_by_id(self, session: AsyncSession, task_id: uuid.UUID) -> TaskRow | None:
        """One live task with the assignee and the creator joined."""
        stmt = self._row_select().where(Task.id == task_id, Task.deleted_at.is_(None)).limit(1)
        row = (await session.execute(stmt)).first()
        if row is None:
            return None
        task, assignee_id, assignee_name, created_by_name = row
        return TaskRow(
            task=task,
            assignee_id=assignee_id,
            assignee_name=assignee_name,
            created_by_name=created_by_name,
        )
    async def count_open_for_user(
        self, session: AsyncSession, team_id: uuid.UUID, user_id: uuid.UUID
    ) -> int:
        """Live, not-done tasks of the team that the person owns or is assigned to."""
        done = TaskStatus.done.value
        assigned = select(TaskAssignee.task_id).where(
            TaskAssignee.user_id == user_id, TaskAssignee.status != done
        )
        stmt = (
            select(func.count())
            .select_from(Task)
            .where(
                Task.team_id == team_id,
                Task.deleted_at.is_(None),
                or_(and_(Task.status != done, Task.owner_id == user_id), Task.id.in_(assigned)),
            )
        )
        return int(await session.scalar(stmt) or 0)
