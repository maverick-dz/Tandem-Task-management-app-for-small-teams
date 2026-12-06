import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.team import Team
from app.repositories.db_base_table import DBBaseTable
from app.repositories.rows import TeamRow


class TeamTable(DBBaseTable[Team]):
    """The `teams` table.

    Teams. The invite code is six characters of `ABCDEFGHJKLMNPQRSTUVWXYZ23456789` and is
    unique.
    """

    model = Team

    # Queries of this table beyond the common ones.
    async def find_by_invite_code(self, session: AsyncSession, code: str) -> Team | None:
        """The team with this exact, already normalised code."""
        raise NotImplementedError

    async def invite_code_exists(self, session: AsyncSession, code: str) -> bool:
        """True when a team already uses the code."""
        raise NotImplementedError

    async def rows_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> list[TeamRow]:
        """The teams of the person with their role and member count, oldest membership first."""
        raise NotImplementedError

    async def row_for_user(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        team_id: uuid.UUID,
    ) -> TeamRow | None:
        """One of the person's teams; None when they are not a member."""
        raise NotImplementedError
