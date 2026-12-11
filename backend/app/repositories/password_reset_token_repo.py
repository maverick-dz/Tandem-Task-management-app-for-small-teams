import uuid
from abc import ABC, abstractmethod
from datetime import datetime
from typing import ClassVar

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.password_reset_token import PasswordResetToken


class AbstractPasswordResetTokenRepo(ABC):
    """What the services need from the `password_reset_tokens` table.

    Password-reset links. Only the SHA-256 hash of the token is stored.

    Methods take the request's `AsyncSession` first. They add and change rows (flush) but never
    commit: the service decides where the transaction ends.
    """

    _instance: ClassVar["AbstractPasswordResetTokenRepo | None"] = None

    @staticmethod
    def get_instance() -> "AbstractPasswordResetTokenRepo":
        if AbstractPasswordResetTokenRepo._instance is None:
            # Imported here: password_reset_token_db_repo imports this file.
            from app.repositories.password_reset_token_db_repo import PasswordResetTokenDBRepo

            AbstractPasswordResetTokenRepo._instance = PasswordResetTokenDBRepo()
        return AbstractPasswordResetTokenRepo._instance

    @staticmethod
    def set_instance(repo: "AbstractPasswordResetTokenRepo | None") -> None:
        """Tests put a fake here (the `TodoDummy` of the course). None goes back to the database."""
        AbstractPasswordResetTokenRepo._instance = repo

    @abstractmethod
    async def create(
        self,
        session: AsyncSession,
        *,
        user_id: uuid.UUID,
        token_hash: str,
        expires_at: datetime,
    ) -> PasswordResetToken:
        """Stores a new link."""

    @abstractmethod
    async def get_by_hash(
        self,
        session: AsyncSession,
        token_hash: str,
    ) -> PasswordResetToken | None:
        """None for an unknown link."""

    @abstractmethod
    async def mark_used(
        self,
        session: AsyncSession,
        row: PasswordResetToken,
        used_at: datetime,
    ) -> None:
        """The link now reads as `used`."""

    @abstractmethod
    async def invalidate_pending_for_user(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        at: datetime,
    ) -> int:
        """Only the newest link of a person works."""

    @abstractmethod
    async def latest_created_at(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
    ) -> datetime | None:
        """When the person's newest link was made, or None."""
        
