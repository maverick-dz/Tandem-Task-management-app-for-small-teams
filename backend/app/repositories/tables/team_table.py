import uuid

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.team import Team
from app.models.team_member import TeamMember
from app.repositories.db_base_table import DBBaseTable
from app.repositories.rows import TeamRow


class TeamTable(DBBaseTable[Team]):
    """The `teams` table and its team/member read projections."""

    model = Team

    async def find_by_invite_code(self, session: AsyncSession, code: str) -> Team | None:
        return await session.scalar(
            select(Team).where(
                Team.invite_code == code,
                Team.deleted_at.is_(None),
                Team.archived_at.is_(None),
            )
        )

    async def invite_code_exists(self, session: AsyncSession, code: str) -> bool:
        return (await session.scalar(select(Team.id).where(Team.invite_code == code))) is not None

    @staticmethod
    def _team_rows_statement(user_id: uuid.UUID, team_id: uuid.UUID | None = None):
        member_count = (
            select(func.count(TeamMember.user_id))
            .where(TeamMember.team_id == Team.id)
            .correlate(Team)
            .scalar_subquery()
        )
        statement = (
            select(Team, TeamMember.role, TeamMember.joined_at, member_count)
            .join(TeamMember, TeamMember.team_id == Team.id)
            .where(
                TeamMember.user_id == user_id,
                Team.deleted_at.is_(None),
                Team.archived_at.is_(None),
            )
            .order_by(TeamMember.joined_at.asc(), Team.id.asc())
        )
        if team_id is not None:
            statement = statement.where(Team.id == team_id)
        return statement

    async def rows_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> list[TeamRow]:
        rows = (await session.execute(self._team_rows_statement(user_id))).all()
        return [
            TeamRow(team=team, role=role, member_count=int(member_count), joined_at=joined_at)
            for team, role, joined_at, member_count in rows
        ]

    async def row_for_user(
        self, session: AsyncSession, user_id: uuid.UUID, team_id: uuid.UUID
    ) -> TeamRow | None:
        row = (await session.execute(self._team_rows_statement(user_id, team_id))).first()
        if row is None:
            return None
        team, role, joined_at, member_count = row
        return TeamRow(team=team, role=role, member_count=int(member_count), joined_at=joined_at)
