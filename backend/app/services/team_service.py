"""Teams of the signed-in person. CONTRACT ONLY: the bodies are not written yet.

Uses: TeamRepo, TeamMemberRepo, NotificationRepo. Permissions come from
`app.core.permissions` (`can(role, Permission.x)`).

Rule for every function: a person who is not a member of the team gets NOT_FOUND (404), never
FORBIDDEN, so the existence of a team is not revealed. FORBIDDEN (403) is only for a member who
lacks the permission.
"""

import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import TeamPurpose
from app.models.user import User
from app.schemas.teams import InviteOut, TeamOut, TeamWithRoleOut


async def list_my_teams(session: AsyncSession, user: User) -> list[TeamWithRoleOut]:
    """The person's teams, oldest membership first, with role and member count."""
    raise NotImplementedError


async def create_team(
    session: AsyncSession, user: User, *, name: str, purpose: TeamPurpose
) -> TeamWithRoleOut:
    """Creates the team with a new invite code and makes the person its Admin, in one
    transaction."""
    raise NotImplementedError


async def join_team(session: AsyncSession, user: User, *, invite_code: str) -> TeamWithRoleOut:
    """Joins the team that has this code, as a Member, and tells the team's Admins (an alert
    `member_joined` with `{team_id, actor_id}`).

    Errors: INVALID_INVITE_CODE (404) for a badly formed code and for an unknown one alike;
    ALREADY_MEMBER (409).
    """
    raise NotImplementedError


async def get_team(session: AsyncSession, user: User, team_id: uuid.UUID) -> TeamWithRoleOut:
    """One of the person's teams. Errors: NOT_FOUND (404) when the person is not a member."""
    raise NotImplementedError


async def update_team(
    session: AsyncSession, user: User, team_id: uuid.UUID, *, name: str, purpose: TeamPurpose
) -> TeamOut:
    """Renames the team or changes its purpose. Needs `manage_team`."""
    raise NotImplementedError


async def get_invite(session: AsyncSession, user: User, team_id: uuid.UUID) -> InviteOut:
    """The invite code of the team. Needs `manage_members`: nobody else ever sees the code."""
    raise NotImplementedError
