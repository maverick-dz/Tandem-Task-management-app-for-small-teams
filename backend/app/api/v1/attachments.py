"""Task file attachments backed by Neon Object Storage."""

import uuid

from fastapi import APIRouter, File, Response, UploadFile, status

from app.api.docs import errors
from app.core.config import settings
from app.core.deps import CurrentUser, DbSession
from app.core.errors import ErrorCode
from app.schemas.attachments import AttachmentDownloadOut, AttachmentOut
from app.services import attachment_service

router = APIRouter(tags=["attachments"])


@router.get(
    "/tasks/{task_id}/attachments",
    response_model=list[AttachmentOut],
    responses=errors((404, ErrorCode.TASK_NOT_FOUND)),
)
async def list_attachments(task_id: uuid.UUID, user: CurrentUser, session: DbSession):
    return await attachment_service.list_attachments(session, user, task_id)


@router.post(
    "/tasks/{task_id}/attachments",
    response_model=AttachmentOut,
    status_code=status.HTTP_201_CREATED,
    responses=errors(
        (404, ErrorCode.TASK_NOT_FOUND),
        (413, ErrorCode.FILE_TOO_LARGE),
        (503, ErrorCode.STORAGE_UNAVAILABLE),
    ),
)
async def upload_attachment(
    task_id: uuid.UUID,
    user: CurrentUser,
    session: DbSession,
    file: UploadFile = File(...),
) -> AttachmentOut:
    # Read at most max + 1 bytes so an oversized body is rejected without loading it all.
    content = await file.read(settings.attachment_max_bytes + 1)
    return await attachment_service.upload_attachment(
        session,
        user,
        task_id,
        filename=file.filename,
        content_type=file.content_type,
        content=content,
    )


@router.get(
    "/attachments/{attachment_id}/download",
    response_model=AttachmentDownloadOut,
    responses=errors(
        (404, ErrorCode.ATTACHMENT_NOT_FOUND),
        (503, ErrorCode.STORAGE_UNAVAILABLE),
    ),
)
async def download_attachment(
    attachment_id: uuid.UUID, user: CurrentUser, session: DbSession
) -> AttachmentDownloadOut:
    """Returns a short-lived presigned URL; the storage bucket stays private."""
    return await attachment_service.get_download_link(session, user, attachment_id)


@router.delete(
    "/attachments/{attachment_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    responses=errors(
        (403, ErrorCode.FORBIDDEN),
        (404, ErrorCode.ATTACHMENT_NOT_FOUND),
    ),
)
async def delete_attachment(
    attachment_id: uuid.UUID, user: CurrentUser, session: DbSession
) -> Response:
    await attachment_service.delete_attachment(session, user, attachment_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
