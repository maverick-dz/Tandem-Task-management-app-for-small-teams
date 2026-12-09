import uuid

from sqlalchemy import case, delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import Role
from app.models.team_member import TeamMember
from app.models.user import User
from app.repositories.db_base_table import DBBaseTable
from app.repositories.rows import MemberRow


class TeamMemberTable(DBBaseTable[TeamMember]):
    """The `team_members` table and its membership projections."""

    model = TeamMember

    async def find(
        self, session: AsyncSession, team_id: uuid.UUID, user_id: uuid.UUID
    ) -> TeamMember | None:
        return await session.scalar(
            select(TeamMember).where(
                TeamMember.team_id == team_id,
                TeamMember.user_id == user_id,
            )
        )

    async def rows_for_team(self, session: AsyncSession, team_id: uuid.UUID) -> list[MemberRow]:
        role_order = case(
            (TeamMember.role == Role.admin.value, 0),
            (TeamMember.role == Role.manager.value, 1),
            else_=2,
        )
        rows = (
            await session.execute(
                select(TeamMember.user_id, User.full_name, TeamMember.role, TeamMember.joined_at)
                .join(User, User.id == TeamMember.user_id)
                .where(TeamMember.team_id == team_id)
                .order_by(role_order, func.lower(User.full_name), TeamMember.user_id)
            )
        ).all()
        return [
            MemberRow(user_id=user_id, full_name=full_name, role=role, joined_at=joined_at)
            for user_id, full_name, role, joined_at in rows
        ]

    async def count(
        self, session: AsyncSession, team_id: uuid.UUID, *, role: Role | None = None
    ) -> int:
        statement = select(func.count(TeamMember.user_id)).where(TeamMember.team_id == team_id)
        if role is not None:
            statement = statement.where(TeamMember.role == role.value)
        return int(await session.scalar(statement) or 0)

    async def user_ids_with_roles(
        self, session: AsyncSession, team_id: uuid.UUID, roles: list[Role]
    ) -> list[uuid.UUID]:
        if not roles:
            return []
        rows = await session.scalars(
            select(TeamMember.user_id).where(
                TeamMember.team_id == team_id,
                TeamMember.role.in_([role.value for role in roles]),
            )
        )
        return list(rows)

    async def team_ids_where_role(
        self, session: AsyncSession, user_id: uuid.UUID, role: Role
    ) -> list[uuid.UUID]:
        rows = await session.scalars(
            select(TeamMember.team_id).where(
                TeamMember.user_id == user_id, TeamMember.role == role.value
            )
        )
        return list(rows)

    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        await session.execute(delete(TeamMember).where(TeamMember.user_id == user_id))
        await session.flush()
