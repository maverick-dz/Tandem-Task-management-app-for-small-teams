import uuid

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import Role
from app.models.team_member import TeamMember
from app.models.user import User
from app.schemas.members import MemberOut


async def get_membership(
    session: AsyncSession, user_id: uuid.UUID, team_id: uuid.UUID
) -> TeamMember | None:
    return await session.scalar(
        select(TeamMember).where(TeamMember.user_id == user_id, TeamMember.team_id == team_id)
    )


async def team_leaders(session: AsyncSession, team_id: uuid.UUID) -> list[uuid.UUID]:
    """Admins and Managers of a team: the people told about overdue and finished tasks."""
    rows = await session.scalars(
        select(TeamMember.user_id).where(
            TeamMember.team_id == team_id,
            TeamMember.role.in_([Role.admin.value, Role.manager.value]),
        )
    )
    return list(rows)


# ---------------------------------------------------------------------------------------------
# CONTRACT ONLY: the three functions below are not written yet. They use TeamMemberRepo.
# A person who is not a member of the team gets NOT_FOUND (404), never FORBIDDEN.
# ---------------------------------------------------------------------------------------------


async def list_members(
    session: AsyncSession, user: User, team_id: uuid.UUID
) -> list[MemberOut]:
    """Admins first, then Managers, then Members, each group by name. Needs `view_team`.

    `is_current_user` marks the caller; `is_last_admin` is true for the only Admin of the team.
    """
    raise NotImplementedError


async def change_role(
    session: AsyncSession, user: User, team_id: uuid.UUID, member_id: uuid.UUID, role: Role
) -> MemberOut:
    """Gives `member_id` the role `role`. Needs `manage_roles`.

    The role the person already has is a no-op that answers the current member. Errors:
    NOT_FOUND (404) when `member_id` is not in the team; LAST_ADMIN (409) when it would leave
    the team without an Admin.
    """
    raise NotImplementedError


async def remove_member(
    session: AsyncSession, user: User, team_id: uuid.UUID, member_id: uuid.UUID
) -> None:
    """Removes the membership only: the person's tasks and alerts are untouched. Needs
    `manage_members`.

    Errors: FORBIDDEN (403) when `member_id` is the caller (there is no "leave team" in v1);
    NOT_FOUND (404) when `member_id` is not in the team; LAST_ADMIN (409) for the last Admin.
    """
    raise NotImplementedError
