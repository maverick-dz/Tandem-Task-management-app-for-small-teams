"""The Alerts list (screen 012). CONTRACT ONLY: every body is `raise NotImplementedError`. Rules
live in `notification_service`.

Push registration (`/notifications/device-tokens`) is written already, in `device_tokens.py`.
Every endpoint here acts only on the caller's own alerts.
"""

import uuid

from fastapi import APIRouter, Response, status

from app.api.docs import errors
from app.core.deps import CurrentUser, DbSession
from app.core.errors import ErrorCode
from app.schemas.notifications import AlertOut

router = APIRouter(prefix="/notifications", tags=["notifications"])


@router.get("", response_model=list[AlertOut])
async def list_alerts(user: CurrentUser, session: DbSession) -> list[AlertOut]:
    """The person's alerts from all their teams, newest first. An alert is unread while `read_at`
    is null. There is no delete and no "mark as unread"."""
    raise NotImplementedError


@router.post("/read-all", status_code=status.HTTP_204_NO_CONTENT)
async def mark_all_read(user: CurrentUser, session: DbSession) -> Response:
    """Mark every unread alert as read."""
    raise NotImplementedError


@router.post(
    "/{notification_id}/read",
    status_code=status.HTTP_204_NO_CONTENT,
    responses=errors((404, ErrorCode.NOT_FOUND)),
)
async def mark_read(notification_id: uuid.UUID, user: CurrentUser, session: DbSession) -> Response:
    """Mark one alert as read. Idempotent. NOT_FOUND for an unknown alert and for somebody
    else's alike."""
    raise NotImplementedError
