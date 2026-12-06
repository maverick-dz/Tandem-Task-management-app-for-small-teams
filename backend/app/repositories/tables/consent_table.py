import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.consent import Consent
from app.repositories.db_base_table import DBBaseTable


class ConsentTable(DBBaseTable[Consent]):
    """The `consents` table.

    Which version of the privacy policy each person accepted (screen 054).
    """

    model = Consent

    # Queries of this table beyond the common ones.
    async def latest_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> Consent | None:
        """The most recently accepted consent of the person."""
        raise NotImplementedError

    async def find(
        self,
        session: AsyncSession,
        user_id: uuid.UUID,
        policy_version: str,
    ) -> Consent | None:
        """The consent of the person for one version."""
        raise NotImplementedError

    async def delete_for_user(self, session: AsyncSession, user_id: uuid.UUID) -> None:
        """Account deletion."""
        raise NotImplementedError
