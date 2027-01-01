import logging
import uuid
from datetime import UTC, datetime, timedelta
from pathlib import PurePath

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.errors import AppError, ErrorCode, forbidden, not_found
from app.core.permissions import Permission, can
from app.models.team_member import TeamMember
from app.models.task import Task
from app.models.user import User
from app.repositories.attachment_repo import AbstractAttachmentRepo
from app.repositories.task_repo import AbstractTaskRepo
from app.repositories.team_member_repo import AbstractTeamMemberRepo
from app.schemas.attachments import AttachmentDownloadOut, AttachmentOut
from app.services.object_storage import (
    ObjectStorageError,
    get_object_storage,
)


logger = logging.getLogger(__name__)


def _view(row) -> AttachmentOut:
    file = row.attachment
    return AttachmentOut(
        id=file.id,
        task_id=file.task_id,
        uploaded_by_id=file.uploaded_by_id,
        uploaded_by_name=row.uploaded_by_name,
        filename=file.filename,
        content_type=file.content_type,
        size_bytes=file.size_bytes,
        created_at=file.created_at,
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


def _safe_filename(raw: str | None) -> str:
    value = PurePath((raw or "").replace("\\", "/")).name
    value = value.replace("\x00", "").strip()
    if not value or value in {".", ".."}:
        raise AppError(
            ErrorCode.VALIDATION_ERROR,
            422,
            "A valid filename is required.",
            detail={
                "errors": [
                    {
                        "loc": ["body", "file"],
                        "msg": "Invalid filename.",
                        "type": "value_error",
                    }
                ]
            },
        )
    return value[:255]


async def list_attachments(
    session: AsyncSession, user: User, task_id: uuid.UUID
) -> list[AttachmentOut]:
    await _task_and_membership(session, user, task_id)
    rows = await AbstractAttachmentRepo.get_instance().list_for_task(session, task_id)
    return [_view(row) for row in rows]


async def upload_attachment(
    session: AsyncSession,
    user: User,
    task_id: uuid.UUID,
    *,
    filename: str | None,
    content_type: str | None,
    content: bytes,
) -> AttachmentOut:
    await _task_and_membership(session, user, task_id)
    safe_name = _safe_filename(filename)
    if not content:
        raise AppError(
            ErrorCode.VALIDATION_ERROR,
            422,
            "The uploaded file is empty.",
            detail={
                "errors": [
                    {
                        "loc": ["body", "file"],
                        "msg": "File must not be empty.",
                        "type": "value_error",
                    }
                ]
            },
        )
    if len(content) > settings.attachment_max_bytes:
        raise AppError(
            ErrorCode.FILE_TOO_LARGE,
            413,
            "The file exceeds the maximum upload size.",
            detail={"max_bytes": settings.attachment_max_bytes},
        )

    safe_type = (content_type or "application/octet-stream").split(";")[0].strip()
    if not safe_type or len(safe_type) > 255:
        safe_type = "application/octet-stream"

    attachment_id = uuid.uuid4()
    storage_key = f"tasks/{task_id}/attachments/{attachment_id}"
    storage = get_object_storage()
    try:
        await storage.upload(storage_key, content, safe_type)
    except ObjectStorageError as exc:
        raise AppError(
            ErrorCode.STORAGE_UNAVAILABLE, 503, "File storage is temporarily unavailable."
        ) from exc

    repo = AbstractAttachmentRepo.get_instance()
    try:
        attachment = await repo.create(
            session,
            task_id=task_id,
            uploaded_by_id=user.id,
            uploaded_by_name=user.full_name,
            filename=safe_name,
            content_type=safe_type,
            size_bytes=len(content),
            storage_key=storage_key,
        )
        # The object and metadata are both created before the transaction commits.
        await session.commit()
    except Exception:
        await session.rollback()
        try:
            await storage.delete(storage_key)
        except ObjectStorageError:
            logger.exception("Could not clean up unreferenced uploaded object %s", storage_key)
        raise
    return AttachmentOut(
        id=attachment.id,
        task_id=attachment.task_id,
        uploaded_by_id=attachment.uploaded_by_id,
        uploaded_by_name=attachment.uploaded_by_name,
        filename=attachment.filename,
        content_type=attachment.content_type,
        size_bytes=attachment.size_bytes,
        created_at=attachment.created_at,
    )


async def get_download_link(
    session: AsyncSession, user: User, attachment_id: uuid.UUID
) -> AttachmentDownloadOut:
    repo = AbstractAttachmentRepo.get_instance()
    row = await repo.get(session, attachment_id)
    if row is None:
        raise not_found(ErrorCode.ATTACHMENT_NOT_FOUND, "Attachment not found.")
    await _task_and_membership(session, user, row.attachment.task_id)
    expires_in = settings.attachment_download_url_seconds
    try:
        url = await get_object_storage().download_url(
            row.attachment.storage_key, row.attachment.filename, expires_in
        )
    except ObjectStorageError as exc:
        raise AppError(
            ErrorCode.STORAGE_UNAVAILABLE, 503, "File storage is temporarily unavailable."
        ) from exc
    expires_at = datetime.now(UTC) + timedelta(seconds=expires_in)
    return AttachmentDownloadOut(download_url=url, expires_at=expires_at)


async def delete_attachment(
    session: AsyncSession, user: User, attachment_id: uuid.UUID
) -> None:
    repo = AbstractAttachmentRepo.get_instance()
    row = await repo.get(session, attachment_id)
    if row is None:
        raise not_found(ErrorCode.ATTACHMENT_NOT_FOUND, "Attachment not found.")
    _, membership = await _task_and_membership(session, user, row.attachment.task_id)
    is_uploader = row.attachment.uploaded_by_id == user.id
    can_moderate = can(membership.role, Permission.delete_task)
    if not is_uploader and not can_moderate:
        raise forbidden(message="Only the uploader or a team Manager/Admin can delete this file.")
    deleted_at = datetime.now(UTC)
    try:
        await repo.soft_delete(session, row.attachment, deleted_at)
        await session.commit()
    except Exception:
        await session.rollback()
        raise
    # Database deletion is authoritative. If object deletion fails, the soft-deleted row
    # retains its storage key for manual reconciliation; no cleanup worker is included yet.
    try:
        await get_object_storage().delete(row.attachment.storage_key)
    except ObjectStorageError:
        logger.exception(
            "Attachment metadata was deleted but the Neon object could not be removed: %s",
            row.attachment.storage_key,
        )
