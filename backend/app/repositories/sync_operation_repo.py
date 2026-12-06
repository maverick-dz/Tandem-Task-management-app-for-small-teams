import uuid
from abc import ABC, abstractmethod
from typing import Any, ClassVar

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.sync_operation import SyncOperation


class AbstractSyncOperationRepo(ABC):
    """What the services need from the `sync_operations` table.

    Which client operations were already handled, so a retried replay is answered again
    and not applied twice.

    Methods take the request's `AsyncSession` first. They add and change rows (flush) but never
    commit: the service decides where the transaction ends.
    """

    _instance: ClassVar["AbstractSyncOperationRepo | None"] = None

    @staticmethod
    def get_instance() -> "AbstractSyncOperationRepo":
        if AbstractSyncOperationRepo._instance is None:
            # Imported here: sync_operation_db_repo imports this file.
            from app.repositories.sync_operation_db_repo import SyncOperationDBRepo

            AbstractSyncOperationRepo._instance = SyncOperationDBRepo()
        return AbstractSyncOperationRepo._instance

    @staticmethod
    def set_instance(repo: "AbstractSyncOperationRepo | None") -> None:
        """Tests put a fake here (the `TodoDummy` of the course). None goes back to the database."""
        AbstractSyncOperationRepo._instance = repo

    @abstractmethod
    async def get(self, session: AsyncSession, client_id: uuid.UUID) -> SyncOperation | None:
        """The stored answer of an operation, if it was handled."""

    @abstractmethod
    async def record(
        self,
        session: AsyncSession,
        *,
        client_id: uuid.UUID,
        user_id: uuid.UUID,
        result: dict[str, Any],
    ) -> SyncOperation:
        """Remembers the answer of an operation."""
