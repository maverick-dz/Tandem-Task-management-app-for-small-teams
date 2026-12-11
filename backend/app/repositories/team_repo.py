import uuid
from abc import ABC, abstractmethod
from typing import ClassVar

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import TeamPurpose
from app.models.team import Team
from app.repositories.rows import TeamRow


class AbstractTeamRepo(ABC):
    """What the services need from the `teams` table.

    Teams. The invite code is six characters of `ABCDEFGHJKLMNPQRSTUVWXYZ23456789` and is
    unique.

    Methods take the request's `AsyncSession` first. They add and change rows (flush) but never
    commit: the service decides where the transaction ends.
    """

    _instance: ClassVar["AbstractTeamRepo | None"] = None

    @staticmethod
    def get_instance() -> "AbstractTeamRepo":
        if AbstractTeamRepo._instance is None:
            # Imported here: team_db_repo imports this file.
            from app.repositories.team_db_repo import TeamDBRepo

            AbstractTeamRepo._instance = TeamDBRepo()
        return AbstractTeamRepo._instance

    @staticmethod
    def set_instance(repo: "AbstractTeamRepo | None") -> None:
        """Tests put a fake here (the `TodoDummy` of the course). None goes back to the database."""
        AbstractTeamRepo._instance = repo

    @abstractmethod
    async def list_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> list[TeamRow]:
        """Oldest membership first."""

    @abstractmethod
    async def get_for_user(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        team_id: uuid.UUID,
    ) -> TeamRow | None:
        """None when the person is not a member, so the existence of the team is not
        revealed."""

    @abstractmethod
    async def get_by_invite_code(self, session: AsyncSession, raw_code: str) -> Team | None:
        """Normalises the text (spaces and hyphens removed, ASCII letters upper-cased). None
        for a badly formed code and for an unknown one alike."""

    @abstractmethod
    async def create(
        self, session: AsyncSession, *, name: str, purpose: TeamPurpose, created_by: uuid.UUID
    ) -> Team:
        """Adds the team with a new unique invite code (random, from the alphabet; tries
        again on a collision). The service adds the Admin."""

    @abstractmethod
    async def update(
        self,
        session: AsyncSession,
        team: Team,
        *,
        name: str,
        purpose: TeamPurpose,
    ) -> Team:
        """Renames the team or changes its purpose."""

    @abstractmethod
    async def delete(self, session: AsyncSession, team_ids: list[uuid.UUID]) -> None:
        """Account deletion of a sole member: the team and its tasks go."""
