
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
from app.services import team_service

router = APIRouter(prefix="/teams", tags=["teams"])


@router.get("", response_model=list[TeamWithRoleOut])
async def list_my_teams(user: CurrentUser, session: DbSession) -> list[TeamWithRoleOut]:
    return await team_service.list_my_teams(session, user)


@router.post(
    "", response_model=TeamWithRoleOut, status_code=status.HTTP_201_CREATED,
    responses=errors((422, ErrorCode.VALIDATION_ERROR)),
)
async def create_team(body: TeamCreate, user: CurrentUser, session: DbSession) -> TeamWithRoleOut:
    return await team_service.create_team(session, user, name=body.name, purpose=body.purpose)


@router.post(
    "/join", response_model=TeamWithRoleOut,
    responses=errors((404, ErrorCode.INVALID_INVITE_CODE), (409, ErrorCode.ALREADY_MEMBER)),
)
async def join_team(body: JoinTeamIn, user: CurrentUser, session: DbSession) -> TeamWithRoleOut:
    return await team_service.join_team(session, user, invite_code=body.invite_code)


@router.get(
    "/{team_id}", response_model=TeamWithRoleOut,
    responses=errors((404, ErrorCode.NOT_FOUND)),
)
async def read_team(team_id: uuid.UUID, user: CurrentUser, session: DbSession) -> TeamWithRoleOut:
    return await team_service.get_team(session, user, team_id)


@router.patch(
    "/{team_id}", response_model=TeamOut,
    responses=errors((403, ErrorCode.FORBIDDEN), (404, ErrorCode.NOT_FOUND),
                    (422, ErrorCode.VALIDATION_ERROR)),
)
async def update_team(
    team_id: uuid.UUID, body: TeamUpdate, user: CurrentUser, session: DbSession
) -> TeamOut:
    return await team_service.update_team(
        session, user, team_id, name=body.name, purpose=body.purpose
    )


@router.get(
    "/{team_id}/invite", response_model=InviteOut,
    responses=errors((403, ErrorCode.FORBIDDEN), (404, ErrorCode.NOT_FOUND)),
)
async def read_invite(team_id: uuid.UUID, user: CurrentUser, session: DbSession) -> InviteOut:
    return await team_service.get_invite(session, user, team_id)
