import uuid

from fastapi import APIRouter, Response, status

from app.api.docs import errors
from app.core.deps import CurrentUser, DbSession
from app.core.errors import ErrorCode
from app.schemas.notifications import AlertOut
from app.services import notification_service

router = APIRouter(prefix="/notifications", tags=["notifications"])


@router.get("", response_model=list[AlertOut])
async def list_alerts(user: CurrentUser, session: DbSession) -> list[AlertOut]:
    return await notification_service.list_alerts(session, user)


@router.post("/read-all", status_code=status.HTTP_204_NO_CONTENT)
async def mark_all_read(user: CurrentUser, session: DbSession) -> Response:
    await notification_service.mark_all_alerts_read(session, user)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post(
    "/{notification_id}/read", status_code=status.HTTP_204_NO_CONTENT,
    responses=errors((404, ErrorCode.NOT_FOUND)),
)
async def mark_read(
    notification_id: uuid.UUID, user: CurrentUser, session: DbSession
) -> Response:
    await notification_service.mark_alert_read(session, user, notification_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
