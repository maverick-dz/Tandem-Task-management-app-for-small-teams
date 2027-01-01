import uuid

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.comment import Comment
from app.models.user import User
from app.repositories.db_base_table import DBBaseTable
from app.repositories.rows import CommentRow


class CommentTable(DBBaseTable[Comment]):
    """Queries for comments and their author names."""

    model = Comment

    async def rows_for_task(
        self, session: AsyncSession, task_id: uuid.UUID
    ) -> list[CommentRow]:
        rows = (
            await session.execute(
                select(Comment, User.full_name)
                .join(User, User.id == Comment.user_id)
                .where(Comment.task_id == task_id)
                .order_by(Comment.created_at.asc(), Comment.id.asc())
            )
        ).all()
        return [CommentRow(comment=row, author_name=name) for row, name in rows]

    async def row_by_id(
        self, session: AsyncSession, comment_id: uuid.UUID
    ) -> CommentRow | None:
        row = (
            await session.execute(
                select(Comment, User.full_name)
                .join(User, User.id == Comment.user_id)
                .where(Comment.id == comment_id)
            )
        ).first()
        if row is None:
            return None
        comment, name = row
        return CommentRow(comment=comment, author_name=name)
