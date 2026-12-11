import uuid
from datetime import datetime

from sqlalchemy import func, select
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
        return await session.scalar(
            select(PasswordResetToken).where(PasswordResetToken.token_hash == token_hash)
        )

    async def invalidate_pending(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        at: datetime,
    ) -> int:
        """Marks the person's unused links as used, so only the newest link works."""
        rows = list(
            await session.scalars(
                select(PasswordResetToken).where(
                    PasswordResetToken.user_id == user_id,
                    PasswordResetToken.used_at.is_(None),
                    PasswordResetToken.expires_at > at,
                )
            )
        )
        for row in rows:
            row.used_at = at
        await session.flush()
        return len(rows)

    async def latest_created_at(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
    ) -> datetime | None:
        """When the person's newest link was made, or None if they never asked."""
        return await session.scalar(
            select(func.max(PasswordResetToken.created_at)).where(
                PasswordResetToken.user_id == user_id
            )
        )
