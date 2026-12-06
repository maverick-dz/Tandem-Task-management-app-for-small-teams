import uuid
from abc import ABC, abstractmethod
from typing import ClassVar

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.consent import Consent


class AbstractConsentRepo(ABC):
    """What the services need from the `consents` table.

    Which version of the privacy policy each person accepted (screen 054).

    Methods take the request's `AsyncSession` first. They add and change rows (flush) but never
    commit: the service decides where the transaction ends.
    """

    _instance: ClassVar["AbstractConsentRepo | None"] = None

    @staticmethod
    def get_instance() -> "AbstractConsentRepo":
        if AbstractConsentRepo._instance is None:
            # Imported here: consent_db_repo imports this file.
            from app.repositories.consent_db_repo import ConsentDBRepo

            AbstractConsentRepo._instance = ConsentDBRepo()
        return AbstractConsentRepo._instance

    @staticmethod
    def set_instance(repo: "AbstractConsentRepo | None") -> None:
        """Tests put a fake here (the `TodoDummy` of the course). None goes back to the database."""
        AbstractConsentRepo._instance = repo

    @abstractmethod
    async def latest_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> Consent | None:
        """Shown in `UserOut.consent`."""

    @abstractmethod
    async def record(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        policy_version: str,
    ) -> Consent:
        """Idempotent: consenting twice to the same version keeps the first record."""

    @abstractmethod
    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
