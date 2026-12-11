import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError, ErrorCode, forbidden, not_found
from app.core.permissions import Permission, can
from app.models.enums import Role
from app.models.team_member import TeamMember
from app.models.user import User
from app.repositories.task_repo import AbstractTaskRepo
from app.repositories.team_member_repo import AbstractTeamMemberRepo
from app.schemas.members import MemberOut


async def get_membership(
    session: AsyncSession, user_id: uuid.UUID, team_id: uuid.UUID
) -> TeamMember | None:
    return await AbstractTeamMemberRepo.get_instance().get(session, team_id, user_id)


async def team_leaders(session: AsyncSession, team_id: uuid.UUID) -> list[uuid.UUID]:
    return await AbstractTeamMemberRepo.get_instance().leaders(session, team_id)


async def _require_permission(
    session: AsyncSession, user: User, team_id: uuid.UUID, permission: Permission
) -> None:
    repo = AbstractTeamMemberRepo.get_instance()
    membership = await repo.get(session, team_id, user.id)
    if membership is None:
        raise not_found(ErrorCode.NOT_FOUND, "Team not found.")
    if not can(membership.role, permission):
        raise forbidden()


def _member_view(row, current_user_id: uuid.UUID, admin_count: int) -> MemberOut:
    role = Role(row.role)
    return MemberOut(
        user_id=row.user_id,
        full_name=row.full_name,
        role=role,
        joined_at=row.joined_at,
        is_current_user=row.user_id == current_user_id,
        is_last_admin=role == Role.admin and admin_count == 1,
    )


async def list_members(
    session: AsyncSession, user: User, team_id: uuid.UUID
) -> list[MemberOut]:
    await _require_permission(session, user, team_id, Permission.view_team)
    repo = AbstractTeamMemberRepo.get_instance()
    rows = await repo.list_members(session, team_id)
    admin_count = await repo.count_admins(session, team_id)
    return [_member_view(row, user.id, admin_count) for row in rows]


async def change_role(
    session: AsyncSession, user: User, team_id: uuid.UUID, member_id: uuid.UUID, role: Role
) -> MemberOut:
    await _require_permission(session, user, team_id, Permission.manage_roles)
    repo = AbstractTeamMemberRepo.get_instance()
    target = await repo.get(session, team_id, member_id)
    if target is None:
        raise not_found(ErrorCode.NOT_FOUND, "Member not found.")

    if (
        target.role == Role.admin.value
        and role != Role.admin
        and await repo.count_admins(session, team_id) <= 1
    ):
        raise AppError(ErrorCode.LAST_ADMIN, 409, "A team must keep at least one Admin.")
    
    if target.role != role.value:
        try:
            await repo.set_role(session, target, role)
            await session.commit()
        except Exception:
            await session.rollback()
            raise

    rows = await repo.list_members(session, team_id)
    admin_count = await repo.count_admins(session, team_id)
    for row in rows:
        if row.user_id == member_id:
            return _member_view(row, user.id, admin_count)
    raise not_found(ErrorCode.NOT_FOUND, "Member not found.")


async def remove_member(
    session: AsyncSession, user: User, team_id: uuid.UUID, member_id: uuid.UUID
) -> None:
    await _require_permission(session, user, team_id, Permission.manage_members)
    if member_id == user.id:
        raise forbidden(message="You cannot remove yourself from this team.")

    repo = AbstractTeamMemberRepo.get_instance()
    target = await repo.get(session, team_id, member_id)
    if target is None:
        raise not_found(ErrorCode.NOT_FOUND, "Member not found.")
    if target.role == Role.admin.value and await repo.count_admins(session, team_id) <= 1:
        raise AppError(ErrorCode.LAST_ADMIN, 409, "A team must keep at least one Admin.")
    open_tasks = await AbstractTaskRepo.get_instance().count_open_for_user(
        session, team_id, member_id
    )
    if open_tasks:
        raise AppError(
            ErrorCode.MEMBER_HAS_OPEN_TASKS,
            409,
            "Reassign this person's open tasks before removing them.",
            detail={"open_tasks": open_tasks},
        )
    try:
        await repo.remove(session, target)
        await session.commit()
    except Exception:
        await session.rollback()
        raise
