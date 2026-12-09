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
        self, session: AsyncSession, team_id: uuid.UUID, user_id: uuid.UUID
    ) -> TeamMember | None:
        return await self._table.find(session, team_id, user_id)

    async def list_members(self, session: AsyncSession, team_id: uuid.UUID) -> list[MemberRow]:
        return await self._table.rows_for_team(session, team_id)

    async def count_members(self, session: AsyncSession, team_id: uuid.UUID) -> int:
        return await self._table.count(session, team_id)

    async def count_admins(self, session: AsyncSession, team_id: uuid.UUID) -> int:
        return await self._table.count(session, team_id, role=Role.admin)

    async def leaders(self, session: AsyncSession, team_id: uuid.UUID) -> list[uuid.UUID]:
        return await self._table.user_ids_with_roles(
            session, team_id, [Role.admin, Role.manager]
        )

    async def admins(self, session: AsyncSession, team_id: uuid.UUID) -> list[uuid.UUID]:
        return await self._table.user_ids_with_roles(session, team_id, [Role.admin])

    async def add(
        self, session: AsyncSession, *, team_id: uuid.UUID, user_id: uuid.UUID, role: Role
    ) -> TeamMember:
        membership = TeamMember(team_id=team_id, user_id=user_id, role=role.value)
        return await self._table.insert_record(session, membership)

    async def set_role(
        self, session: AsyncSession, membership: TeamMember, role: Role
    ) -> TeamMember:
        return await self._table.update_record(session, membership, {"role": role.value})

    async def remove(self, session: AsyncSession, membership: TeamMember) -> None:
        await self._table.delete_record(session, membership)

    async def admin_team_ids(self, session: AsyncSession, user_id: uuid.UUID) -> list[uuid.UUID]:
        return await self._table.team_ids_where_role(session, user_id, Role.admin)

    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        await self._table.delete_for_user(session, user_id)
