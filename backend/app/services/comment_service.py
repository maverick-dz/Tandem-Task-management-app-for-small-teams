import uuid
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import ErrorCode, forbidden, not_found
from app.core.permissions import Permission, can
from app.models.comment import Comment
from app.models.task import Task
from app.models.team_member import TeamMember
from app.models.user import User
from app.repositories.comment_repo import AbstractCommentRepo
from app.repositories.task_repo import AbstractTaskRepo
from app.repositories.team_member_repo import AbstractTeamMemberRepo
from app.schemas.comments import CommentOut


def _view(row) -> CommentOut:
    comment = row.comment
    return CommentOut(
        id=comment.id,
        task_id=comment.task_id,
        user_id=comment.user_id,
        author_name=row.author_name,
        body=comment.body,
        created_at=comment.created_at,
        updated_at=comment.updated_at,
    )


async def _task_and_membership(
    session: AsyncSession, user: User, task_id: uuid.UUID
) -> tuple[Task, TeamMember]:
    task_row = await AbstractTaskRepo.get_instance().get(session, task_id)
    if task_row is None:
        raise not_found(ErrorCode.TASK_NOT_FOUND, "Task not found.")
    task = task_row.task
    membership = await AbstractTeamMemberRepo.get_instance().get(
        session, task.team_id, user.id
    )
    if membership is None:
        raise not_found(ErrorCode.TASK_NOT_FOUND, "Task not found.")
    return task, membership


async def list_comments(
    session: AsyncSession, user: User, task_id: uuid.UUID
) -> list[CommentOut]:
    """Lists comments for a task, visible to every member of its team."""
    await _task_and_membership(session, user, task_id)
    rows = await AbstractCommentRepo.get_instance().list_for_task(session, task_id)
    return [_view(row) for row in rows]


async def create_comment(
    session: AsyncSession, user: User, task_id: uuid.UUID, body: str
) -> CommentOut:
    """Adds a comment. Any member of the task's team may comment."""
    await _task_and_membership(session, user, task_id)
    repo = AbstractCommentRepo.get_instance()
    try:
        comment = await repo.create(
            session, task_id=task_id, user_id=user.id, body=body.strip()
        )
        await session.commit()
    except Exception:
        await session.rollback()
        raise
    row = await repo.get(session, comment.id)
    if row is None:  # defensive: the just-created row should always be readable
        raise not_found(ErrorCode.COMMENT_NOT_FOUND, "Comment not found.")
    return _view(row)


async def update_comment(
    session: AsyncSession, user: User, comment_id: uuid.UUID, body: str
) -> CommentOut:
    repo = AbstractCommentRepo.get_instance()
    row = await repo.get(session, comment_id)
    if row is None:
        raise not_found(ErrorCode.COMMENT_NOT_FOUND, "Comment not found.")
    await _task_and_membership(session, user, row.comment.task_id)
    if row.comment.user_id != user.id:
        raise forbidden(message="Only the author can edit this comment.")
    try:
        await repo.update(session, row.comment, body=body.strip())
        await session.commit()
    except Exception:
        await session.rollback()
        raise
    updated = await repo.get(session, comment_id)
    if updated is None:
        raise not_found(ErrorCode.COMMENT_NOT_FOUND, "Comment not found.")
    return _view(updated)


async def delete_comment(
    session: AsyncSession, user: User, comment_id: uuid.UUID
) -> None:
    repo = AbstractCommentRepo.get_instance()
    row = await repo.get(session, comment_id)
    if row is None:
        raise not_found(ErrorCode.COMMENT_NOT_FOUND, "Comment not found.")
    _, membership = await _task_and_membership(session, user, row.comment.task_id)
    is_author = row.comment.user_id == user.id
    can_moderate = can(membership.role, Permission.delete_task)
    if not is_author and not can_moderate:
        raise forbidden(message="Only the author or a team Manager/Admin can delete this comment.")
    try:
        await repo.delete(session, row.comment)
        await session.commit()
    except Exception:
        await session.rollback()
        raise
