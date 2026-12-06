import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import FeedbackKind
from app.models.feedback import Feedback
from app.repositories.feedback_repo import AbstractFeedbackRepo
from app.repositories.tables.feedback_table import FeedbackTable


class FeedbackDBRepo(AbstractFeedbackRepo):
    """`feedback` on Neon, through `FeedbackTable`."""

    def __init__(self) -> None:
        self._table = FeedbackTable.get_instance()

    async def create(
        self,
        session: AsyncSession,
        *,
        user_id: uuid.UUID,
        kind: FeedbackKind,
        message: str,
    ) -> Feedback:
        """Adds one entry."""
        raise NotImplementedError

    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
        raise NotImplementedError
