from datetime import datetime
import uuid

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
        raise NotImplementedError

    async def get_by_hash(
        self,
        session: AsyncSession,
        token_hash: str,
    ) -> PasswordResetToken | None:
        """None for an unknown link."""
        raise NotImplementedError

    async def mark_used(
        self,
        session: AsyncSession,
        row: PasswordResetToken,
        used_at: datetime,
    ) -> None:
        """The link now reads as `used`."""
        raise NotImplementedError

    async def invalidate_pending_for_user(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        at: datetime,
    ) -> int:
        """Only the newest link of a person works."""
        raise NotImplementedError
