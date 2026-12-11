"""Team lifecycle and team settings use cases."""

import uuid

from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError, ErrorCode, forbidden, not_found
from app.core.permissions import Permission, can
from app.models.enums import NotificationKind, Role, TeamPurpose
from app.models.user import User
from app.repositories.notification_repo import AbstractNotificationRepo
from app.repositories.team_member_repo import AbstractTeamMemberRepo
from app.repositories.team_repo import AbstractTeamRepo
from app.schemas.teams import InviteOut, TeamOut, TeamWithRoleOut


def _team_out(team, *, role: str | None = None, member_count: int | None = None):
    purpose = TeamPurpose(team.purpose or TeamPurpose.other.value)
    data = TeamOut(id=team.id, name=team.name, purpose=purpose, created_at=team.created_at)
    if role is None:
        return data
    return TeamWithRoleOut(
        **data.model_dump(), role=Role(role), member_count=int(member_count or 0)
    )


def _required_team_row(row):
    return _team_out(row.team, role=row.role, member_count=row.member_count)


async def list_my_teams(session: AsyncSession, user: User) -> list[TeamWithRoleOut]:
    rows = await AbstractTeamRepo.get_instance().list_for_user(session, user.id)
    return [_required_team_row(row) for row in rows]

async def create_team(
    session: AsyncSession, user: User, *, name: str, purpose: TeamPurpose
) -> TeamWithRoleOut:
    teams = AbstractTeamRepo.get_instance()
    members = AbstractTeamMemberRepo.get_instance()
    try:
        team = await teams.create(session, name=name, purpose=purpose, created_by=user.id)
        # The database trigger on_team_created already adds the creator as admin.
        # Databases without it (the SQLite tests) need the explicit insert.
        membership = await members.get(session, team.id, user.id)
        if membership is None:
            await members.add(session, team_id=team.id, user_id=user.id, role=Role.admin)
        elif membership.role != Role.admin.value:
            await members.set_role(session, membership, Role.admin)
        row = await teams.get_for_user(session, user.id, team.id)
        if row is None:  # defensive: the just-created Admin must be able to read their team
            raise RuntimeError("Created team membership could not be read back.")
        result = _required_team_row(row)
        await session.commit()
        return result
    except Exception:
        await session.rollback()
        raise

async def join_team(session: AsyncSession, user: User, *, invite_code: str) -> TeamWithRoleOut:
    teams = AbstractTeamRepo.get_instance()
    members = AbstractTeamMemberRepo.get_instance()
    notifications = AbstractNotificationRepo.get_instance()
    team = await teams.get_by_invite_code(session, invite_code)
    if team is None:
        raise not_found(ErrorCode.INVALID_INVITE_CODE, "Invalid invite code.")
    if await members.get(session, team.id, user.id) is not None:
        raise AppError(ErrorCode.ALREADY_MEMBER, 409, "You are already a member of this team.")

    admin_ids = await members.admins(session, team.id)
    try:
        await members.add(session, team_id=team.id, user_id=user.id, role=Role.member)
    except IntegrityError as exc:  # concurrent join: the unique key is authoritative
        await session.rollback()
        raise AppError(
            ErrorCode.ALREADY_MEMBER, 409, "You are already a member of this team."
        ) from exc

    try:
        await notifications.create_many(
            session,
            admin_ids,
            NotificationKind.member_joined,
            {"team_id": str(team.id), "actor_id": str(user.id)},
        )
        row = await teams.get_for_user(session, user.id, team.id)
        if row is None:
            raise RuntimeError("Joined team membership could not be read back.")
        result = _required_team_row(row)
        await session.commit()
        return result
    except Exception:
        await session.rollback()
        raise


async def get_team(session: AsyncSession, user: User, team_id: uuid.UUID) -> TeamWithRoleOut:
    row = await AbstractTeamRepo.get_instance().get_for_user(session, user.id, team_id)
    if row is None:
        raise not_found(ErrorCode.NOT_FOUND, "Team not found.")
    return _required_team_row(row)


async def _require_team_permission(
    session: AsyncSession, user: User, team_id: uuid.UUID, permission: Permission
):
    row = await AbstractTeamRepo.get_instance().get_for_user(session, user.id, team_id)
    if row is None:
        raise not_found(ErrorCode.NOT_FOUND, "Team not found.")
    if not can(row.role, permission):
        raise forbidden()
    return row


async def update_team(
    session: AsyncSession, user: User, team_id: uuid.UUID, *, name: str, purpose: TeamPurpose
) -> TeamOut:
    row = await _require_team_permission(session, user, team_id, Permission.manage_team)
    try:
        team = await AbstractTeamRepo.get_instance().update(
            session, row.team, name=name, purpose=purpose
        )
        result = _team_out(team)
        await session.commit()
        return result
    except Exception:
        await session.rollback()
        raise


async def get_invite(session: AsyncSession, user: User, team_id: uuid.UUID) -> InviteOut:
    row = await _require_team_permission(session, user, team_id, Permission.manage_members)
    return InviteOut(team_id=row.team.id, code=row.team.invite_code)
