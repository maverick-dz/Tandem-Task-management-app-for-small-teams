import secrets
import re
import uuid

from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import TeamPurpose
from app.models.team import Team
from app.repositories.rows import TeamRow
from app.repositories.tables.team_table import TeamTable
from app.repositories.team_repo import AbstractTeamRepo


_INVITE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
_INVITE_PATTERN = re.compile(r"^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{6}$")


class TeamDBRepo(AbstractTeamRepo):
    """`teams` on Neon, through `TeamTable`."""

    def __init__(self) -> None:
        self._table = TeamTable.get_instance()

    async def list_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> list[TeamRow]:
        return await self._table.rows_for_user(session, user_id)

    async def get_for_user(
        self, session: AsyncSession, user_id: uuid.UUID, team_id: uuid.UUID
    ) -> TeamRow | None:
        return await self._table.row_for_user(session, user_id, team_id)

    async def get_by_invite_code(self, session: AsyncSession, raw_code: str) -> Team | None:
        # Spaces and hyphens are formatting only; malformed and unknown values look alike.
        code = "".join(raw_code.split()).replace("-", "").upper()
        if not _INVITE_PATTERN.fullmatch(code):
            return None
        return await self._table.find_by_invite_code(session, code)

    async def create(
        self, session: AsyncSession, *, name: str, purpose: TeamPurpose, created_by: uuid.UUID
    ) -> Team:
        # The nested transaction lets a rare invite-code collision retry without rolling back
        # the request's outer transaction. The repository still never commits.
        for _ in range(12):
            code = "".join(secrets.choice(_INVITE_ALPHABET) for _ in range(6))
            if await self._table.invite_code_exists(session, code):
                continue
            team = Team(
                name=name,
                purpose=purpose.value,
                invite_code=code,
                created_by=created_by,
            )
            try:
                async with session.begin_nested():
                    await self._table.insert_record(session, team)
                return team
            except IntegrityError:
                continue
        raise RuntimeError("Could not allocate a unique team invite code.")

    async def update(
        self, session: AsyncSession, team: Team, *, name: str, purpose: TeamPurpose
    ) -> Team:
        return await self._table.update_record(
            session, team, {"name": name, "purpose": purpose.value}
        )

    async def delete(self, session: AsyncSession, team_ids: list[uuid.UUID]) -> None:
        for team_id in team_ids:
            team = await self._table.get_by_id(session, team_id)
            if team is not None:
                await self._table.delete_record(session, team)
