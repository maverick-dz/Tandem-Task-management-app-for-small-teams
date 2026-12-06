import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import Role
from app.models.team_member import TeamMember
from app.repositories.rows import MemberRow
from app.repositories.tables.team_member_table import TeamMemberTable
from app.repositories.team_member_repo import AbstractTeamMemberRepo


class TeamMemberDBRepo(AbstractTeamMemberRepo):
    """`team_members` on Neon, through `TeamMemberTable`."""

    def __init__(self) -> None:
        self._table = TeamMemberTable.get_instance()

    async def get(
        self,
        session: AsyncSession,
        team_id: uuid.UUID,
        user_id: uuid.UUID,
    ) -> TeamMember | None:
        """The caller's membership: None means "not in this team"."""
        raise NotImplementedError

    async def list_members(self, session: AsyncSession, team_id: uuid.UUID) -> list[MemberRow]:
        """Admins first, then Managers, then Members, each group by name."""
        raise NotImplementedError

    async def count_members(self, session: AsyncSession, team_id: uuid.UUID) -> int:
        """Number of members."""
        raise NotImplementedError

    async def count_admins(self, session: AsyncSession, team_id: uuid.UUID) -> int:
        """Number of Admins: the service refuses what would leave zero (LAST_ADMIN)."""
        raise NotImplementedError

    async def leaders(self, session: AsyncSession, team_id: uuid.UUID) -> list[uuid.UUID]:
        """Admins and Managers: the people told about overdue and finished tasks."""
        raise NotImplementedError

    async def admins(self, session: AsyncSession, team_id: uuid.UUID) -> list[uuid.UUID]:
        """The people told when somebody joins."""
        raise NotImplementedError

    async def add(
        self,
        session: AsyncSession,
        *,
        team_id: uuid.UUID,
        user_id: uuid.UUID,
        role: Role,
    ) -> TeamMember:
        """Adds the membership. A person already in the team is ALREADY_MEMBER (409): the
        unique key decides."""
        raise NotImplementedError

    async def set_role(
        self,
        session: AsyncSession,
        membership: TeamMember,
        role: Role,
    ) -> TeamMember:
        """Changes the role."""
        raise NotImplementedError

    async def remove(self, session: AsyncSession, membership: TeamMember) -> None:
        """Removes the membership only: tasks and alerts are untouched."""
        raise NotImplementedError

    async def admin_team_ids(self, session: AsyncSession, user_id: uuid.UUID) -> list[uuid.UUID]:
        """Teams where the person is an Admin (account deletion checks them)."""
        raise NotImplementedError

    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
        raise NotImplementedError
