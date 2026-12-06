import uuid
from abc import ABC, abstractmethod
from typing import ClassVar

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import Platform


class AbstractDeviceTokenRepo(ABC):
    """What the services need from the `device_tokens` table.

    One row per installed app, for push. The token is unique: a phone that changes owner
    follows the newest sign-in.

    Methods take the request's `AsyncSession` first. They add and change rows (flush) but never
    commit: the service decides where the transaction ends.
    """

    _instance: ClassVar["AbstractDeviceTokenRepo | None"] = None

    @staticmethod
    def get_instance() -> "AbstractDeviceTokenRepo":
        if AbstractDeviceTokenRepo._instance is None:
            # Imported here: device_token_db_repo imports this file.
            from app.repositories.device_token_db_repo import DeviceTokenDBRepo

            AbstractDeviceTokenRepo._instance = DeviceTokenDBRepo()
        return AbstractDeviceTokenRepo._instance

    @staticmethod
    def set_instance(repo: "AbstractDeviceTokenRepo | None") -> None:
        """Tests put a fake here (the `TodoDummy` of the course). None goes back to the database."""
        AbstractDeviceTokenRepo._instance = repo

    @abstractmethod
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

    @abstractmethod
    async def unregister(self, session: AsyncSession, *, user_id: uuid.UUID, token: str) -> None:
        """Sign-out: only the person's own token is deleted."""

    @abstractmethod
    async def tokens_by_language(
        self,
        session: AsyncSession,
        user_ids: list[uuid.UUID],
    ) -> dict[str, list[str]]:
        """Tokens of these people grouped by the owner's language, so one text per language
        is sent."""

    @abstractmethod
    async def remove_invalid(self, session: AsyncSession, tokens: list[str]) -> None:
        """Cleans tokens that Firebase rejected."""

    @abstractmethod
    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
