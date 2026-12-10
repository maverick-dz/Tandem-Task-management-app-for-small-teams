import uuid
from datetime import datetime

from sqlalchemy import delete, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import NOTIFICATION_API_TYPE, NotificationKind, NotificationType
from app.models.notification import Notification
from app.models.task import Task
from app.models.team import Team
from app.models.user import User
from app.repositories.db_base_table import DBBaseTable
from app.repositories.rows import AlertRow


class NotificationTable(DBBaseTable[Notification]):
    """The `notifications` table and the read projection used by the Alerts screen."""

    model = Notification

    async def list_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> list[Notification]:
        return list(
            await session.scalars(
                select(Notification)
                .where(Notification.user_id == user_id)
                .order_by(Notification.created_at.desc(), Notification.id.desc())
            )
        )

    @staticmethod
    def _payload_uuid(value) -> uuid.UUID | None:
        if value is None:
            return None
        try:
            return value if isinstance(value, uuid.UUID) else uuid.UUID(str(value))
        except (ValueError, TypeError, AttributeError):
            return None

    async def rows_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> list[AlertRow]:
        """Newest-first Alerts projections. References to deleted rows become null."""
        notifications = await self.list_for_user(session, user_id)
        task_ids = {n.task_id for n in notifications if n.task_id is not None}
        actor_ids = {n.actor_id for n in notifications if n.actor_id is not None}
        explicit_team_ids = {n.team_id for n in notifications if n.team_id is not None}

        tasks = {}
        if task_ids:
            tasks = {
                task.id: task
                for task in await session.scalars(select(Task).where(Task.id.in_(task_ids)))
            }

        team_ids = set(explicit_team_ids)
        team_ids.update(task.team_id for task in tasks.values())
        teams = {}
        if team_ids:
            teams = {
                team.id: team
                for team in await session.scalars(select(Team).where(Team.id.in_(team_ids)))
            }

        users = {}
        if actor_ids:
            users = {
                user.id: user
                for user in await session.scalars(
                    select(User).where(User.id.in_(actor_ids), User.deleted_at.is_(None))
                )
            }

        result: list[AlertRow] = []
        for notification in notifications:
            task = tasks.get(notification.task_id) if notification.task_id else None
            resolved_team_id = notification.team_id or (task.team_id if task else None)
            team = teams.get(resolved_team_id) if resolved_team_id else None
            actor = users.get(notification.actor_id) if notification.actor_id else None
            result.append(
                AlertRow(
                    notification=notification,
                    team_id=team.id if team else None,
                    team_name=team.name if team else None,
                    task_id=task.id if task else None,
                    actor_name=actor.full_name if actor else None,
                )
            )
        return result

    async def find_for_user(
        self, session: AsyncSession, user_id: uuid.UUID, notification_id: uuid.UUID
    ) -> Notification | None:
        return await session.scalar(
            select(Notification).where(
                Notification.id == notification_id,
                Notification.user_id == user_id,
            )
        )

    async def mark_read(
        self, session: AsyncSession, notification: Notification, read_at: datetime
    ) -> None:
        # Preserve the first read timestamp; repeated requests are idempotent.
        if notification.read_at is None:
            notification.read_at = read_at
            await session.flush()

    async def mark_all_read(
        self, session: AsyncSession, user_id: uuid.UUID, read_at: datetime
    ) -> int:
        result = await session.execute(
            update(Notification)
            .where(Notification.user_id == user_id, Notification.read_at.is_(None))
            .values(read_at=read_at)
        )
        await session.flush()
        return int(result.rowcount or 0)

    async def create_many(
        self, session: AsyncSession, user_ids: list[uuid.UUID], kind: str, payload: dict
    ) -> None:
        """Insert one alert per distinct recipient; the service owns the commit."""
        try:
            api_type = NOTIFICATION_API_TYPE[NotificationKind(kind)].value
        except ValueError:
            api_type = NotificationType(kind).value
        team_id = self._payload_uuid((payload or {}).get("team_id"))
        task_id = self._payload_uuid((payload or {}).get("task_id"))
        actor_id = self._payload_uuid((payload or {}).get("actor_id"))
        for user_id in dict.fromkeys(user_ids):
            session.add(
                Notification(
                    user_id=user_id,
                    type=api_type,
                    team_id=team_id,
                    task_id=task_id,
                    actor_id=actor_id,
                )
            )
        await session.flush()

    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        await session.execute(delete(Notification).where(Notification.user_id == user_id))
        await session.flush()
