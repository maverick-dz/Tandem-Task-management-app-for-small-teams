import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import TeamPurpose
from app.models.team import Team
from app.repositories.rows import TeamRow
from app.repositories.tables.team_table import TeamTable
from app.repositories.team_repo import AbstractTeamRepo


class TeamDBRepo(AbstractTeamRepo):
    """`teams` on Neon, through `TeamTable`."""

    def __init__(self) -> None:
        self._table = TeamTable.get_instance()

    async def list_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> list[TeamRow]:
        """Oldest membership first."""
        raise NotImplementedError

    async def get_for_user(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        team_id: uuid.UUID,
    ) -> TeamRow | None:
        """None when the person is not a member, so the existence of the team is not
        revealed."""
        raise NotImplementedError

    async def get_by_invite_code(self, session: AsyncSession, raw_code: str) -> Team | None:
        """Normalises the text (spaces and hyphens removed, ASCII letters upper-cased). None
        for a badly formed code and for an unknown one alike."""
        raise NotImplementedError

    async def create(self, session: AsyncSession, *, name: str, purpose: TeamPurpose) -> Team:
        """Adds the team with a new unique invite code (random, from the alphabet; tries
        again on a collision). The service adds the Admin."""
        raise NotImplementedError

    async def update(
        self,
        session: AsyncSession,
        team: Team,
        *,
        name: str,
        purpose: TeamPurpose,
    ) -> Team:
        """Renames the team or changes its purpose."""
        raise NotImplementedError

    async def delete(self, session: AsyncSession, team_ids: list[uuid.UUID]) -> None:
        """Account deletion of a sole member: the team and its tasks go."""
        raise NotImplementedError
