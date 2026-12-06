import uuid
from abc import ABC, abstractmethod
from datetime import datetime
from typing import Any, ClassVar

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import NotificationKind
from app.models.notification import Notification
from app.repositories.rows import AlertRow


class AbstractNotificationRepo(ABC):
    """What the services need from the `notifications` table.

    The Alerts list. `payload` holds `task_id`, `team_id` and `actor_id` (all optional)
    and never a task title.

    Methods take the request's `AsyncSession` first. They add and change rows (flush) but never
    commit: the service decides where the transaction ends.
    """

    _instance: ClassVar["AbstractNotificationRepo | None"] = None

    @staticmethod
    def get_instance() -> "AbstractNotificationRepo":
        if AbstractNotificationRepo._instance is None:
            # Imported here: notification_db_repo imports this file.
            from app.repositories.notification_db_repo import NotificationDBRepo

            AbstractNotificationRepo._instance = NotificationDBRepo()
        return AbstractNotificationRepo._instance

    @staticmethod
    def set_instance(repo: "AbstractNotificationRepo | None") -> None:
        """Tests put a fake here (the `TodoDummy` of the course). None goes back to the database."""
        AbstractNotificationRepo._instance = repo

    @abstractmethod
    async def list_alerts(self, session: AsyncSession, user_id: uuid.UUID) -> list[AlertRow]:
        """Newest first, each joined with the team name and the actor name. The team comes
        from `payload.team_id`, else from the task; a missing team, task or actor stays
        null."""

    @abstractmethod
    async def get_for_user(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        notification_id: uuid.UUID,
    ) -> Notification | None:
        """None for an unknown alert and for somebody else's alike."""

    @abstractmethod
    async def mark_read(
        self,
        session: AsyncSession,
        notification: Notification,
        read_at: datetime,
    ) -> None:
        """Idempotent: an alert that is already read keeps its first `read_at`."""

    @abstractmethod
    async def mark_all_read(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        read_at: datetime,
    ) -> int:
        """Marks every unread alert of the person as read."""

    @abstractmethod
    async def create_many(
        self,
        session: AsyncSession,
        user_ids: list[uuid.UUID],
        kind: NotificationKind,
        payload: dict[str, Any],
    ) -> None:
        """One row per person (duplicates ignored), in the caller's transaction. No push."""

    @abstractmethod
    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
