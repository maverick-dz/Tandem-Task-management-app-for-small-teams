"""Comments attached to a task. Team membership is required to read or create."""

import uuid

from fastapi import APIRouter, Response, status

from app.api.docs import errors
from app.core.deps import CurrentUser, DbSession
from app.core.errors import ErrorCode
from app.schemas.comments import CommentCreate, CommentOut, CommentUpdate
from app.services import comment_service

router = APIRouter(tags=["comments"])


@router.get(
    "/tasks/{task_id}/comments",
    response_model=list[CommentOut],
    responses=errors((404, ErrorCode.TASK_NOT_FOUND)),
)
async def list_comments(task_id: uuid.UUID, user: CurrentUser, session: DbSession):
    return await comment_service.list_comments(session, user, task_id)


@router.post(
    "/tasks/{task_id}/comments",
    response_model=CommentOut,
    status_code=status.HTTP_201_CREATED,
    responses=errors((404, ErrorCode.TASK_NOT_FOUND), (422, ErrorCode.VALIDATION_ERROR)),
)
async def create_comment(
    task_id: uuid.UUID, body: CommentCreate, user: CurrentUser, session: DbSession
) -> CommentOut:
    return await comment_service.create_comment(session, user, task_id, body.body)


@router.patch(
    "/comments/{comment_id}",
    response_model=CommentOut,
    responses=errors(
        (403, ErrorCode.FORBIDDEN),
        (404, ErrorCode.COMMENT_NOT_FOUND),
        (422, ErrorCode.VALIDATION_ERROR),
    ),
)
async def update_comment(
    comment_id: uuid.UUID, body: CommentUpdate, user: CurrentUser, session: DbSession
) -> CommentOut:
    return await comment_service.update_comment(session, user, comment_id, body.body)


@router.delete(
    "/comments/{comment_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    responses=errors((403, ErrorCode.FORBIDDEN), (404, ErrorCode.COMMENT_NOT_FOUND)),
)
async def delete_comment(comment_id: uuid.UUID, user: CurrentUser, session: DbSession) -> Response:
    await comment_service.delete_comment(session, user, comment_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
