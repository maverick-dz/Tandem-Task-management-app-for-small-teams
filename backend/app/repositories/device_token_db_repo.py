import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import Platform
from app.repositories.device_token_repo import AbstractDeviceTokenRepo
from app.repositories.tables.device_token_table import DeviceTokenTable


class DeviceTokenDBRepo(AbstractDeviceTokenRepo):
    """`device_tokens` on Neon, through `DeviceTokenTable`."""

    def __init__(self) -> None:
        self._table = DeviceTokenTable.get_instance()

    async def register(
        self,
        session: AsyncSession,
        *,
        user_id: uuid.UUID,
        token: str,
        platform: Platform,
    ) -> None:
        """Upsert: a known token moves to this person (the phone changed owner or the app was
        reinstalled)."""
        raise NotImplementedError

    async def unregister(self, session: AsyncSession, *, user_id: uuid.UUID, token: str) -> None:
        """Sign-out: only the person's own token is deleted."""
        raise NotImplementedError

    async def tokens_by_language(
        self,
        session: AsyncSession,
        user_ids: list[uuid.UUID],
    ) -> dict[str, list[str]]:
        """Tokens of these people grouped by the owner's language, so one text per language
        is sent."""
        raise NotImplementedError

    async def remove_invalid(self, session: AsyncSession, tokens: list[str]) -> None:
        """Cleans tokens that Firebase rejected."""
        raise NotImplementedError

    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
        raise NotImplementedError
