import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.device_token import DeviceToken
from app.repositories.db_base_table import DBBaseTable


class DeviceTokenTable(DBBaseTable[DeviceToken]):
    """The `device_tokens` table.

    One row per installed app, for push. The token is unique: a phone that changes owner
    follows the newest sign-in.
    """

    model = DeviceToken

    # Queries of this table beyond the common ones.
    async def find_by_token(self, session: AsyncSession, token: str) -> DeviceToken | None:
        """The row of one token."""
        raise NotImplementedError

    async def delete_by_token(
        self,
        session: AsyncSession,
        token: str,
        *,
        user_id: uuid.UUID | None = None,
    ) -> None:
        """Deletes the token (only the person's own when `user_id` is given)."""
        raise NotImplementedError

    async def delete_by_tokens(self, session: AsyncSession, tokens: list[str]) -> None:
        """Tokens that Firebase said no longer work."""
        raise NotImplementedError

    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
        raise NotImplementedError

    async def tokens_with_language(
        self,
        session: AsyncSession,
        user_ids: list[uuid.UUID],
    ) -> list[tuple[str, str]]:
        """`(token, language of the owner)` for every token of these people."""
        raise NotImplementedError
