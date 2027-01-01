import uuid
from datetime import datetime

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.attachment import Attachment
from app.repositories.attachment_repo import AbstractAttachmentRepo
from app.repositories.rows import AttachmentRow
from app.repositories.tables.attachment_table import AttachmentTable


class AttachmentDBRepo(AbstractAttachmentRepo):
    """Attachment metadata stored in Neon PostgreSQL."""

    def __init__(self) -> None:
        self._table = AttachmentTable.get_instance()

    async def list_for_task(
        self, session: AsyncSession, task_id: uuid.UUID
    ) -> list[AttachmentRow]:
        return await self._table.rows_for_task(session, task_id)

    async def get(self, session: AsyncSession, attachment_id: uuid.UUID) -> AttachmentRow | None:
        return await self._table.row_by_id(session, attachment_id)

    async def create(
        self,
        session: AsyncSession,
        *,
        task_id: uuid.UUID,
        uploaded_by_id: uuid.UUID,
        uploaded_by_name: str,
        filename: str,
        content_type: str,
        size_bytes: int,
        storage_key: str,
    ) -> Attachment:
        attachment = Attachment(
            task_id=task_id,
            uploaded_by_id=uploaded_by_id,
            uploaded_by_name=uploaded_by_name,
            filename=filename,
            content_type=content_type,
            size_bytes=size_bytes,
            storage_key=storage_key,
        )
        return await self._table.insert_record(session, attachment)

    async def soft_delete(
        self, session: AsyncSession, attachment: Attachment, deleted_at: datetime
    ) -> None:
        await self._table.update_record(session, attachment, {"deleted_at": deleted_at})
