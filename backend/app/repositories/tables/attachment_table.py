import uuid

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.attachment import Attachment
from app.repositories.db_base_table import DBBaseTable
from app.repositories.rows import AttachmentRow


class AttachmentTable(DBBaseTable[Attachment]):
    """Queries for attachment metadata. The private object bytes live in Neon Object Storage."""

    model = Attachment

    async def rows_for_task(
        self, session: AsyncSession, task_id: uuid.UUID
    ) -> list[AttachmentRow]:
        rows = (
            await session.scalars(
                select(Attachment)
                .where(Attachment.task_id == task_id, Attachment.deleted_at.is_(None))
                .order_by(Attachment.created_at.asc(), Attachment.id.asc())
            )
        ).all()
        return [
            AttachmentRow(attachment=row, uploaded_by_name=row.uploaded_by_name)
            for row in rows
        ]

    async def row_by_id(
        self, session: AsyncSession, attachment_id: uuid.UUID
    ) -> AttachmentRow | None:
        row = await session.scalar(
            select(Attachment).where(
                Attachment.id == attachment_id,
                Attachment.deleted_at.is_(None),
            )
        )
        if row is None:
            return None
        return AttachmentRow(attachment=row, uploaded_by_name=row.uploaded_by_name)
