import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.consent import Consent
from app.repositories.consent_repo import AbstractConsentRepo
from app.repositories.tables.consent_table import ConsentTable


class ConsentDBRepo(AbstractConsentRepo):
    """`consents` on Neon, through `ConsentTable`."""

    def __init__(self) -> None:
        self._table = ConsentTable.get_instance()

    async def latest_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> Consent | None:
        """Shown in `UserOut.consent`."""
        raise NotImplementedError

    async def record(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        policy_version: str,
    ) -> Consent:
        """Idempotent: consenting twice to the same version keeps the first record."""
        raise NotImplementedError

    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
        raise NotImplementedError
