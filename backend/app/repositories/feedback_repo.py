import uuid
from abc import ABC, abstractmethod
from typing import ClassVar

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import FeedbackKind
from app.models.feedback import Feedback


class AbstractFeedbackRepo(ABC):
    """What the services need from the `feedback` table.

    Feedback sent from screen 058. The author is kept ("we tell you when it is built") and
    set to null if the account is deleted.

    Methods take the request's `AsyncSession` first. They add and change rows (flush) but never
    commit: the service decides where the transaction ends.
    """

    _instance: ClassVar["AbstractFeedbackRepo | None"] = None

    @staticmethod
    def get_instance() -> "AbstractFeedbackRepo":
        if AbstractFeedbackRepo._instance is None:
            # Imported here: feedback_db_repo imports this file.
            from app.repositories.feedback_db_repo import FeedbackDBRepo

            AbstractFeedbackRepo._instance = FeedbackDBRepo()
        return AbstractFeedbackRepo._instance

    @staticmethod
    def set_instance(repo: "AbstractFeedbackRepo | None") -> None:
        """Tests put a fake here (the `TodoDummy` of the course). None goes back to the database."""
        AbstractFeedbackRepo._instance = repo

    @abstractmethod
    async def create(
        self,
        session: AsyncSession,
        *,
        user_id: uuid.UUID,
        kind: FeedbackKind,
        message: str,
    ) -> Feedback:
        """Adds one entry."""

    @abstractmethod
    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
