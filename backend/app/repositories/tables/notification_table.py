from datetime import datetime
import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.notification import Notification
from app.repositories.db_base_table import DBBaseTable


class NotificationTable(DBBaseTable[Notification]):
    """The `notifications` table.

    The Alerts list. `payload` holds `task_id`, `team_id` and `actor_id` (all optional)
    and never a task title.
    """

    model = Notification

    # Queries of this table beyond the common ones.
    async def list_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> list[Notification]:
        """Newest first."""
        raise NotImplementedError

    async def find_for_user(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        notification_id: uuid.UUID,
    ) -> Notification | None:
        """None when the alert belongs to somebody else."""
        raise NotImplementedError

    async def mark_all_read(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        read_at: datetime,
    ) -> int:
        """Sets `read_at` on every unread alert of the person. Returns how many changed."""
        raise NotImplementedError

    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
        raise NotImplementedError
