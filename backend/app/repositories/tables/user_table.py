import uuid

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.user import User
from app.repositories.db_base_table import DBBaseTable


class UserTable(DBBaseTable[User]):
    """The `users` table.

    People with an account. A person who deleted their account keeps an anonymous row
    (`deleted_at` set), so history stays consistent.
    """

    model = User

    # Queries of this table beyond the common ones.
    async def find_by_email(self, session: AsyncSession, email: str) -> User | None:
        """The row whose email equals `email`, case-insensitively. Deleted accounts included."""
        return await session.scalar(
            select(User).where(func.lower(User.email) == email.strip().lower())
        )

    async def email_exists(
        self,
        session: AsyncSession,
        email: str,
        *,
        except_user_id: uuid.UUID | None = None,
    ) -> bool:
        """True when another account (not `except_user_id`) uses the email."""
        stmt = select(User.id).where(func.lower(User.email) == email.strip().lower())
        if except_user_id is not None:
            stmt = stmt.where(User.id != except_user_id)
        return (await session.scalar(stmt)) is not None
