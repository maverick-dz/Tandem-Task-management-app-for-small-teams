import uuid
from abc import ABC, abstractmethod
from typing import ClassVar

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import Role
from app.models.team_member import TeamMember
from app.repositories.rows import MemberRow


class AbstractTeamMemberRepo(ABC):
    """What the services need from the `team_members` table.

    Who is in which team, with a role. A team never loses its last Admin.

    Methods take the request's `AsyncSession` first. They add and change rows (flush) but never
    commit: the service decides where the transaction ends.
    """

    _instance: ClassVar["AbstractTeamMemberRepo | None"] = None

    @staticmethod
    def get_instance() -> "AbstractTeamMemberRepo":
        if AbstractTeamMemberRepo._instance is None:
            # Imported here: team_member_db_repo imports this file.
            from app.repositories.team_member_db_repo import TeamMemberDBRepo

            AbstractTeamMemberRepo._instance = TeamMemberDBRepo()
        return AbstractTeamMemberRepo._instance

    @staticmethod
    def set_instance(repo: "AbstractTeamMemberRepo | None") -> None:
        """Tests put a fake here (the `TodoDummy` of the course). None goes back to the database."""
        AbstractTeamMemberRepo._instance = repo

    @abstractmethod
    async def get(
        self,
        session: AsyncSession,
        team_id: uuid.UUID,
        user_id: uuid.UUID,
    ) -> TeamMember | None:
        """The caller's membership: None means "not in this team"."""

    @abstractmethod
    async def list_members(self, session: AsyncSession, team_id: uuid.UUID) -> list[MemberRow]:
        """Admins first, then Managers, then Members, each group by name."""

    @abstractmethod
    async def count_members(self, session: AsyncSession, team_id: uuid.UUID) -> int:
        """Number of members."""

    @abstractmethod
    async def count_admins(self, session: AsyncSession, team_id: uuid.UUID) -> int:
        """Number of Admins: the service refuses what would leave zero (LAST_ADMIN)."""

    @abstractmethod
    async def leaders(self, session: AsyncSession, team_id: uuid.UUID) -> list[uuid.UUID]:
        """Admins and Managers: the people told about overdue and finished tasks."""

    @abstractmethod
    async def admins(self, session: AsyncSession, team_id: uuid.UUID) -> list[uuid.UUID]:
        """The people told when somebody joins."""

    @abstractmethod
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

    @abstractmethod
    async def set_role(
        self,
        session: AsyncSession,
        membership: TeamMember,
        role: Role,
    ) -> TeamMember:
        """Changes the role."""

    @abstractmethod
    async def remove(self, session: AsyncSession, membership: TeamMember) -> None:
        """Removes the membership only: tasks and alerts are untouched."""

    @abstractmethod
    async def admin_team_ids(self, session: AsyncSession, user_id: uuid.UUID) -> list[uuid.UUID]:
        """Teams where the person is an Admin (account deletion checks them)."""

    @abstractmethod
    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
