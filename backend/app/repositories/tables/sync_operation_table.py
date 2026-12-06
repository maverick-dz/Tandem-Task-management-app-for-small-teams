from app.models.sync_operation import SyncOperation
from app.repositories.db_base_table import DBBaseTable


class SyncOperationTable(DBBaseTable[SyncOperation]):
    """The `sync_operations` table.

    Which client operations were already handled, so a retried replay is answered again
    and not applied twice.
    """

    model = SyncOperation

    # Queries of this table beyond the common ones.
    # Only the common functions of `DBBaseTable` (the primary key is the whole lookup).
