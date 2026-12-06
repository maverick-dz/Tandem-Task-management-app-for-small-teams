from datetime import datetime
from typing import Any
import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import NotificationKind
from app.models.notification import Notification
from app.repositories.notification_repo import AbstractNotificationRepo
from app.repositories.rows import AlertRow
from app.repositories.tables.notification_table import NotificationTable


class NotificationDBRepo(AbstractNotificationRepo):
    """`notifications` on Neon, through `NotificationTable`."""

    def __init__(self) -> None:
        self._table = NotificationTable.get_instance()

    async def list_alerts(self, session: AsyncSession, user_id: uuid.UUID) -> list[AlertRow]:
        """Newest first, each joined with the team name and the actor name. The team comes
        from `payload.team_id`, else from the task; a missing team, task or actor stays
        null."""
        raise NotImplementedError

    async def get_for_user(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        notification_id: uuid.UUID,
    ) -> Notification | None:
        """None for an unknown alert and for somebody else's alike."""
        raise NotImplementedError

    async def mark_read(
        self,
        session: AsyncSession,
        notification: Notification,
        read_at: datetime,
    ) -> None:
        """Idempotent: an alert that is already read keeps its first `read_at`."""
        raise NotImplementedError

    async def mark_all_read(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        read_at: datetime,
    ) -> int:
        """Marks every unread alert of the person as read."""
        raise NotImplementedError

    async def create_many(
        self,
        session: AsyncSession,
        user_ids: list[uuid.UUID],
        kind: NotificationKind,
        payload: dict[str, Any],
    ) -> None:
        """One row per person (duplicates ignored), in the caller's transaction. No push."""
        raise NotImplementedError

    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
        raise NotImplementedError
