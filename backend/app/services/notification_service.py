import logging
import uuid
from datetime import UTC, datetime

from sqlalchemy import delete, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import ErrorCode, not_found
from app.db import session as db_session
from app.models.device_token import DeviceToken
from app.models.enums import NOTIFICATION_API_TYPE, NotificationKind, NotificationType
from app.models.task import Task
from app.models.task_assignee import TaskAssignee
from app.models.user import User
from app.repositories.notification_repo import AbstractNotificationRepo
from app.schemas.notifications import AlertOut
from app.services.membership_service import team_leaders
from app.services.push_sender import get_push_sender

logger = logging.getLogger(__name__)

# Generic text only. Never include the task title (screen 056): the app loads the
# real content after it opens. One text per language of the app (spec F9).
PUSH_TEXT: dict[str, dict[str, tuple[str, str]]] = {
    "assigned": {
        "en": ("New task for you", "A task was assigned to you."),
        "fr": ("Nouvelle tâche pour vous", "Une tâche vous a été assignée."),
        "ar": ("مهمة جديدة لك", "أُسندت إليك مهمة."),
    },
    "due_soon": {
        "en": ("Task due soon", "A task of yours is due soon."),
        "fr": ("Échéance proche", "Une de vos tâches arrive bientôt à échéance."),
        "ar": ("مهمة قريبة الموعد", "موعد إحدى مهامك قريب."),
    },
    "overdue": {
        "en": ("Task overdue", "A task in your team is overdue."),
        "fr": ("Tâche en retard", "Une tâche de votre équipe est en retard."),
        "ar": ("مهمة متأخرة", "تأخرت إحدى مهام فريقك."),
    },
        "welcome": {
        "en": (
            "Welcome to Tandem 👋",
            "Good management starts here. Create your first task and get your team moving.",
        ),
        "fr": (
            "Bienvenue sur Tandem 👋",
            "Une bonne gestion commence ici. Créez votre première tâche et lancez votre équipe.",
        ),
        "ar": (
            "مرحبًا بك في Tandem 👋",
            "الإدارة الجيدة تبدأ من هنا. أنشئ أول مهمة وابدأ العمل مع فريقك.",
        ),
    },
}


def push_text(kind: str, language: str) -> tuple[str, str]:
    texts = PUSH_TEXT[kind]
    return texts.get(language, texts["en"])


async def create_alerts(
    session: AsyncSession, user_ids: list[uuid.UUID], kind: str, payload: dict
) -> None:
    """Adds rows to the Alerts list inside the caller's transaction (no push)."""
    await AbstractNotificationRepo.get_instance().create_many(
        session, user_ids, NotificationKind(kind), payload
    )


async def notify_task_assignees(task_id: uuid.UUID, kind: str) -> None:
    """Assignment and due-soon reminders: only the people the task belongs to."""
    await _notify(task_id, kind, include_leaders=False)


async def notify_overdue(task_id: uuid.UUID) -> None:
    """Spec F6: an overdue alert goes to the assignee and to the team's managers."""
    await _notify(task_id, NotificationKind.overdue.value, include_leaders=True)


async def _notify(task_id: uuid.UUID, kind: str, *, include_leaders: bool) -> None:
    async with db_session.SessionLocal() as session:
        task = await session.get(Task, task_id)
        if task is None or task.deleted_at is not None:
            return

        user_ids = list(
            await session.scalars(
                select(TaskAssignee.user_id).where(TaskAssignee.task_id == task_id)
            )
        )
        if include_leaders:
            user_ids += await team_leaders(session, task.team_id)
        user_ids = list(dict.fromkeys(user_ids))
        if not user_ids:
            return

        await create_alerts(session, user_ids, kind, {"task_id": str(task_id)})
        rows = (
            await session.execute(
                select(DeviceToken.push_token, User.language)
                .join(User, User.id == DeviceToken.user_id)
                .where(
                    DeviceToken.user_id.in_(user_ids),
                    DeviceToken.push_token.is_not(None),
                )
            )
        ).all()
        await session.commit()

    by_language: dict[str, list[str]] = {}
    for token, language in rows:
        if token:
            by_language.setdefault(language, []).append(token)

    invalid: list[str] = []
    for language, tokens in by_language.items():
        title, body = push_text(kind, language)
        invalid += await send_push(
            tokens, title, body, data={"task_id": str(task_id), "kind": kind}
        )

    if invalid:
        async with db_session.SessionLocal() as session:
            await session.execute(delete(DeviceToken).where(DeviceToken.push_token.in_(invalid)))
            await session.commit()


async def send_push(tokens: list[str], title: str, body: str, data: dict) -> list[str]:
    """Sends through the configured sender; returns the tokens that no longer work."""
    if not tokens:
        return []
    result = await get_push_sender().send(tokens, title, body, {k: str(v) for k, v in data.items()})
    return list(result.invalid_tokens)

async def claim_welcome(session: AsyncSession, user_id: uuid.UUID) -> bool:
    """True for exactly one caller, even if two requests race."""
    result = await session.execute(
        update(User)
        .where(User.id == user_id, User.welcome_push_sent_at.is_(None))
        .values(welcome_push_sent_at=datetime.now(UTC))
    )
    return result.rowcount == 1


async def send_welcome_push(user_id: uuid.UUID, token: str, language: str) -> None:
    """One welcome push per account. Never raises."""
    title, body = push_text("welcome", language)
    result = None
    try:
        result = await get_push_sender().send([token], title, body, {"kind": "welcome"})
    except Exception:
        logger.exception("welcome push failed")

    delivered = result is not None and result.sent > 0
    invalid = list(result.invalid_tokens) if result is not None else []
    if delivered and not invalid:
        return
    async with db_session.SessionLocal() as session:
        if not delivered:
            await session.execute(
                update(User).where(User.id == user_id).values(welcome_push_sent_at=None)
            )
        if invalid:
            await session.execute(delete(DeviceToken).where(DeviceToken.push_token.in_(invalid)))
        await session.commit()

# ---------------------------------------------------------------------------------------------
# Alerts API use cases. Each operation is scoped to the signed-in user's own notifications.
# ---------------------------------------------------------------------------------------------

async def list_alerts(session: AsyncSession, user: User) -> list[AlertOut]:
    rows = await AbstractNotificationRepo.get_instance().list_alerts(session, user.id)
    result: list[AlertOut] = []
    for row in rows:
        notification = row.notification
        try:
            api_type = NotificationType(notification.type)
        except ValueError:
            api_type = NOTIFICATION_API_TYPE[NotificationKind(notification.type)]
        result.append(
            AlertOut(
                id=notification.id,
                type=api_type,
                created_at=notification.created_at,
                read_at=notification.read_at,
                team_id=row.team_id,
                team_name=row.team_name,
                task_id=row.task_id,
                actor_name=row.actor_name,
            )
        )
    return result


async def mark_alert_read(session: AsyncSession, user: User, alert_id: uuid.UUID) -> None:
    repo = AbstractNotificationRepo.get_instance()
    notification = await repo.get_for_user(session, user.id, alert_id)
    if notification is None:
        raise not_found(ErrorCode.NOT_FOUND, "Notification not found.")
    try:
        await repo.mark_read(session, notification, datetime.now(UTC))
        await session.commit()
    except Exception:
        await session.rollback()
        raise


async def mark_all_alerts_read(session: AsyncSession, user: User) -> None:
    repo = AbstractNotificationRepo.get_instance()
    try:
        await repo.mark_all_read(session, user.id, datetime.now(UTC))
        await session.commit()
    except Exception:
        await session.rollback()
        raise
