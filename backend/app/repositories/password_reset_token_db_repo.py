import uuid
from datetime import datetime

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.password_reset_token import PasswordResetToken
from app.repositories.password_reset_token_repo import AbstractPasswordResetTokenRepo
from app.repositories.tables.password_reset_token_table import PasswordResetTokenTable


class PasswordResetTokenDBRepo(AbstractPasswordResetTokenRepo):
    """`password_reset_tokens` on Neon, through `PasswordResetTokenTable`."""

    def __init__(self) -> None:
        self._table = PasswordResetTokenTable.get_instance()

    async def create(
        self,
        session: AsyncSession,
        *,
        user_id: uuid.UUID,
        token_hash: str,
        expires_at: datetime,
    ) -> PasswordResetToken:
        """Stores a new link."""
        row = PasswordResetToken(user_id=user_id, token_hash=token_hash, expires_at=expires_at)
        return await self._table.insert_record(session, row)

    async def get_by_hash(
        self,
        session: AsyncSession,
        token_hash: str,
    ) -> PasswordResetToken | None:
        """None for an unknown link."""
        return await self._table.find_by_hash(session, token_hash)

    async def mark_used(
        self,
        session: AsyncSession,
        row: PasswordResetToken,
        used_at: datetime,
    ) -> None:
        """The link now reads as `used`."""
        await self._table.update_record(session, row, {"used_at": used_at})

    async def invalidate_pending_for_user(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        at: datetime,
    ) -> int:
        """Only the newest link of a person works."""
        return await self._table.invalidate_pending(session, user_id, at)
    async def latest_created_at(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
    ) -> datetime | None:
        """When the person's newest link was made, or None."""
        return await self._table.latest_created_at(session, user_id)