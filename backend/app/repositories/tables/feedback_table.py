import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.feedback import Feedback
from app.repositories.db_base_table import DBBaseTable


class FeedbackTable(DBBaseTable[Feedback]):
    """The `feedback` table.

    Feedback sent from screen 058. The author is kept ("we tell you when it is built") and
    set to null if the account is deleted.
    """

    model = Feedback

    # Queries of this table beyond the common ones.
    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
        raise NotImplementedError
