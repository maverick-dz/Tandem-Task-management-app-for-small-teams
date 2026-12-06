from datetime import datetime
import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.password_reset_token import PasswordResetToken
from app.repositories.db_base_table import DBBaseTable


class PasswordResetTokenTable(DBBaseTable[PasswordResetToken]):
    """The `password_reset_tokens` table.

    Password-reset links. Only the SHA-256 hash of the token is stored.
    """

    model = PasswordResetToken

    # Queries of this table beyond the common ones.
    async def find_by_hash(
        self,
        session: AsyncSession,
        token_hash: str,
    ) -> PasswordResetToken | None:
        """The row of one link."""
        raise NotImplementedError

    async def invalidate_pending(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        at: datetime,
    ) -> int:
        """Marks the person's unused links as used, so only the newest link works."""
        raise NotImplementedError
