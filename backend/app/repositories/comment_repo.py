import uuid
from abc import ABC, abstractmethod
from typing import ClassVar

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.comment import Comment
from app.repositories.rows import CommentRow


class AbstractCommentRepo(ABC):
    """Comment persistence contract. Implementations flush but never commit."""

    _instance: ClassVar["AbstractCommentRepo | None"] = None

    @staticmethod
    def get_instance() -> "AbstractCommentRepo":
        if AbstractCommentRepo._instance is None:
            from app.repositories.comment_db_repo import CommentDBRepo

            AbstractCommentRepo._instance = CommentDBRepo()
        return AbstractCommentRepo._instance

    @staticmethod
    def set_instance(repo: "AbstractCommentRepo | None") -> None:
        AbstractCommentRepo._instance = repo

    @abstractmethod
    async def list_for_task(self, session: AsyncSession, task_id: uuid.UUID) -> list[CommentRow]:
        raise NotImplementedError

    @abstractmethod
    async def get(self, session: AsyncSession, comment_id: uuid.UUID) -> CommentRow | None:
        raise NotImplementedError

    @abstractmethod
    async def create(
        self,
        session: AsyncSession,
        *,
        task_id: uuid.UUID,
        user_id: uuid.UUID,
        body: str,
    ) -> Comment:
        raise NotImplementedError

    @abstractmethod
    async def update(self, session: AsyncSession, comment: Comment, *, body: str) -> Comment:
        raise NotImplementedError

    @abstractmethod
    async def delete(self, session: AsyncSession, comment: Comment) -> None:
        raise NotImplementedError
