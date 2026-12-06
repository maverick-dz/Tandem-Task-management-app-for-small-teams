"""Teams. CONTRACT ONLY: every body is `raise NotImplementedError`. Rules live in `team_service`.

A person who is not a member of a team gets 404 NOT_FOUND on it, never 403, so the existence of
a team is not revealed. 403 FORBIDDEN is only for a member who lacks the permission.
"""

import uuid

from fastapi import APIRouter, status

from app.api.docs import errors
from app.core.deps import CurrentUser, DbSession
from app.core.errors import ErrorCode
from app.schemas.teams import (
    InviteOut,
    JoinTeamIn,
    TeamCreate,
    TeamOut,
    TeamUpdate,
    TeamWithRoleOut,
)

router = APIRouter(prefix="/teams", tags=["teams"])


@router.get("", response_model=list[TeamWithRoleOut])
async def list_my_teams(user: CurrentUser, session: DbSession) -> list[TeamWithRoleOut]:
    """The person's teams, oldest membership first (team gate and switcher, screen 020).

    Also gives the Alerts screen the ids of the teams the person is in."""
    raise NotImplementedError


@router.post(
    "",
    response_model=TeamWithRoleOut,
    status_code=status.HTTP_201_CREATED,
    responses=errors((422, ErrorCode.VALIDATION_ERROR)),
)
async def create_team(body: TeamCreate, user: CurrentUser, session: DbSession) -> TeamWithRoleOut:
    """Team setup (screen 005). The person becomes the team's Admin."""
    raise NotImplementedError


@router.post(
    "/join",
    response_model=TeamWithRoleOut,
    responses=errors((404, ErrorCode.INVALID_INVITE_CODE), (409, ErrorCode.ALREADY_MEMBER)),
)
async def join_team(body: JoinTeamIn, user: CurrentUser, session: DbSession) -> TeamWithRoleOut:
    """Join with a code or a pasted link (screen 018). The person becomes a Member and the team's
    Admins get a `member_joined` alert. A badly formed and an unknown code look the same."""
    raise NotImplementedError


@router.get(
    "/{team_id}", response_model=TeamWithRoleOut, responses=errors((404, ErrorCode.NOT_FOUND))
)
async def read_team(team_id: uuid.UUID, user: CurrentUser, session: DbSession) -> TeamWithRoleOut:
    """One of the person's teams, with their role ("You joined", screen 045)."""
    raise NotImplementedError


@router.patch(
    "/{team_id}",
    response_model=TeamOut,
    responses=errors(
        (403, ErrorCode.FORBIDDEN), (404, ErrorCode.NOT_FOUND), (422, ErrorCode.VALIDATION_ERROR)
    ),
)
async def update_team(
    team_id: uuid.UUID, body: TeamUpdate, user: CurrentUser, session: DbSession
) -> TeamOut:
    """Team settings (screen 046). Needs `manage_team` (Admin)."""
    raise NotImplementedError


@router.get(
    "/{team_id}/invite",
    response_model=InviteOut,
    responses=errors((403, ErrorCode.FORBIDDEN), (404, ErrorCode.NOT_FOUND)),
)
async def read_invite(team_id: uuid.UUID, user: CurrentUser, session: DbSession) -> InviteOut:
    """Invite members (screen 019). Needs `manage_members` (Admin): nobody else gets the code."""
    raise NotImplementedError
