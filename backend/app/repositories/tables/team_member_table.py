import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import Role
from app.models.team_member import TeamMember
from app.repositories.db_base_table import DBBaseTable
from app.repositories.rows import MemberRow


class TeamMemberTable(DBBaseTable[TeamMember]):
    """The `team_members` table.

    Who is in which team, with a role. A team never loses its last Admin.
    """

    model = TeamMember

    # Queries of this table beyond the common ones.
    async def find(
        self,
        session: AsyncSession,
        team_id: uuid.UUID,
        user_id: uuid.UUID,
    ) -> TeamMember | None:
        """The membership of one person in one team."""
        raise NotImplementedError

    async def rows_for_team(self, session: AsyncSession, team_id: uuid.UUID) -> list[MemberRow]:
        """Members with their names, Admins first, then Managers, then Members, each group by
        name."""
        raise NotImplementedError

    async def count(
        self,
        session: AsyncSession,
        team_id: uuid.UUID,
        *,
        role: Role | None = None,
    ) -> int:
        """Members of the team, optionally only with one role."""
        raise NotImplementedError

    async def user_ids_with_roles(
        self,
        session: AsyncSession,
        team_id: uuid.UUID,
        roles: list[Role],
    ) -> list[uuid.UUID]:
        """Ids of the members whose role is one of `roles`."""
        raise NotImplementedError

    async def team_ids_where_role(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        role: Role,
    ) -> list[uuid.UUID]:
        """Teams in which the person has this role."""
        raise NotImplementedError

    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
        raise NotImplementedError
