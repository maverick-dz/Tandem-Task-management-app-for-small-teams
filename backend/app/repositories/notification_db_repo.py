import uuid
from datetime import datetime
from typing import Any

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
        return await self._table.rows_for_user(session, user_id)

    async def get_for_user(
        self, session: AsyncSession, user_id: uuid.UUID, notification_id: uuid.UUID
    ) -> Notification | None:
        return await self._table.find_for_user(session, user_id, notification_id)

    async def mark_read(
        self, session: AsyncSession, notification: Notification, read_at: datetime
    ) -> None:
        await self._table.mark_read(session, notification, read_at)

    async def mark_all_read(
        self, session: AsyncSession, user_id: uuid.UUID, read_at: datetime
    ) -> int:
        return await self._table.mark_all_read(session, user_id, read_at)

    async def create_many(
        self, session: AsyncSession, user_ids: list[uuid.UUID], kind: NotificationKind,
        payload: dict[str, Any],
    ) -> None:
        await self._table.create_many(session, user_ids, kind.value, payload)

    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        await self._table.delete_for_user(session, user_id)
