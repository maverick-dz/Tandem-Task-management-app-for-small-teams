import uuid

from fastapi import APIRouter, Response, status

from app.api.docs import errors
from app.core.deps import CurrentUser, DbSession
from app.core.errors import ErrorCode
from app.schemas.members import MemberOut, RoleUpdate
from app.services import membership_service

router = APIRouter(prefix="/teams/{team_id}/members", tags=["members"])


@router.get("", response_model=list[MemberOut], responses=errors((404, ErrorCode.NOT_FOUND)))
async def list_members(
    team_id: uuid.UUID, user: CurrentUser, session: DbSession
) -> list[MemberOut]:
    return await membership_service.list_members(session, user, team_id)


@router.patch(
    "/{user_id}/role", response_model=MemberOut,
    responses=errors((403, ErrorCode.FORBIDDEN), (404, ErrorCode.NOT_FOUND),
                    (409, ErrorCode.LAST_ADMIN)),
)
async def change_role(
    team_id: uuid.UUID, user_id: uuid.UUID, body: RoleUpdate,
    user: CurrentUser, session: DbSession,
) -> MemberOut:
    return await membership_service.change_role(session, user, team_id, user_id, body.role)


@router.delete(
    "/{user_id}", status_code=status.HTTP_204_NO_CONTENT,
    responses=errors((403, ErrorCode.FORBIDDEN), (404, ErrorCode.NOT_FOUND),
                    (409, ErrorCode.LAST_ADMIN)),
)
async def remove_member(
    team_id: uuid.UUID, user_id: uuid.UUID, user: CurrentUser, session: DbSession
) -> Response:
    await membership_service.remove_member(session, user, team_id, user_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
