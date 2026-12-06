from typing import Any
import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.sync_operation import SyncOperation
from app.repositories.sync_operation_repo import AbstractSyncOperationRepo
from app.repositories.tables.sync_operation_table import SyncOperationTable


class SyncOperationDBRepo(AbstractSyncOperationRepo):
    """`sync_operations` on Neon, through `SyncOperationTable`."""

    def __init__(self) -> None:
        self._table = SyncOperationTable.get_instance()

    async def get(self, session: AsyncSession, client_id: uuid.UUID) -> SyncOperation | None:
        """The stored answer of an operation, if it was handled."""
        raise NotImplementedError

    async def record(
        self,
        session: AsyncSession,
        *,
        client_id: uuid.UUID,
        user_id: uuid.UUID,
        result: dict[str, Any],
    ) -> SyncOperation:
        """Remembers the answer of an operation."""
        raise NotImplementedError
