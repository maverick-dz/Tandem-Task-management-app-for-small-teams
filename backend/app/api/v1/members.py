"""Members of a team. CONTRACT ONLY: every body is `raise NotImplementedError`. Rules live in
`membership_service`. Same 404 rule as `teams.py` for people outside the team."""

import uuid

from fastapi import APIRouter, Response, status

from app.api.docs import errors
from app.core.deps import CurrentUser, DbSession
from app.core.errors import ErrorCode
from app.schemas.members import MemberOut, RoleUpdate

router = APIRouter(prefix="/teams/{team_id}/members", tags=["members"])


@router.get("", response_model=list[MemberOut], responses=errors((404, ErrorCode.NOT_FOUND)))
async def list_members(
    team_id: uuid.UUID, user: CurrentUser, session: DbSession
) -> list[MemberOut]:
    """Team and roles (screen 013), and the people a task can be assigned to. Admins first, then
    Managers, then Members, each group by name. Needs `view_team`."""
    raise NotImplementedError


@router.patch(
    "/{user_id}/role",
    response_model=MemberOut,
    responses=errors(
        (403, ErrorCode.FORBIDDEN), (404, ErrorCode.NOT_FOUND), (409, ErrorCode.LAST_ADMIN)
    ),
)
async def change_role(
    team_id: uuid.UUID, user_id: uuid.UUID, body: RoleUpdate, user: CurrentUser, session: DbSession
) -> MemberOut:
    """Change a member's role. Needs `manage_roles` (Admin). The same role is a no-op. Refused
    with LAST_ADMIN when it would leave the team without an Admin."""
    raise NotImplementedError


@router.delete(
    "/{user_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    responses=errors(
        (403, ErrorCode.FORBIDDEN), (404, ErrorCode.NOT_FOUND), (409, ErrorCode.LAST_ADMIN)
    ),
)
async def remove_member(
    team_id: uuid.UUID, user_id: uuid.UUID, user: CurrentUser, session: DbSession
) -> Response:
    """Remove a member. Needs `manage_members` (Admin). Only the membership goes: tasks and
    alerts stay. Nobody can remove themselves (403): there is no "leave team" in version 1."""
    raise NotImplementedError
