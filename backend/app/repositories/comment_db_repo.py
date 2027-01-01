import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.comment import Comment
from app.repositories.comment_repo import AbstractCommentRepo
from app.repositories.rows import CommentRow
from app.repositories.tables.comment_table import CommentTable


class CommentDBRepo(AbstractCommentRepo):
    """`comments` on Neon, through `CommentTable`."""

    def __init__(self) -> None:
        self._table = CommentTable.get_instance()

    async def list_for_task(self, session: AsyncSession, task_id: uuid.UUID) -> list[CommentRow]:
        return await self._table.rows_for_task(session, task_id)

    async def get(self, session: AsyncSession, comment_id: uuid.UUID) -> CommentRow | None:
        return await self._table.row_by_id(session, comment_id)

    async def create(
        self,
        session: AsyncSession,
        *,
        task_id: uuid.UUID,
        user_id: uuid.UUID,
        body: str,
    ) -> Comment:
        return await self._table.insert_record(
            session, Comment(task_id=task_id, user_id=user_id, body=body)
        )

    async def update(self, session: AsyncSession, comment: Comment, *, body: str) -> Comment:
        return await self._table.update_record(session, comment, {"body": body})

    async def delete(self, session: AsyncSession, comment: Comment) -> None:
        await self._table.delete_record(session, comment)
