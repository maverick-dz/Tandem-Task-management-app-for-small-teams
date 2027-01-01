import uuid
from abc import ABC, abstractmethod
from typing import ClassVar

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.attachment import Attachment
from app.repositories.rows import AttachmentRow


class AbstractAttachmentRepo(ABC):
    """Attachment metadata persistence contract. Files live in Neon Object Storage."""

    _instance: ClassVar["AbstractAttachmentRepo | None"] = None

    @staticmethod
    def get_instance() -> "AbstractAttachmentRepo":
        if AbstractAttachmentRepo._instance is None:
            from app.repositories.attachment_db_repo import AttachmentDBRepo

            AbstractAttachmentRepo._instance = AttachmentDBRepo()
        return AbstractAttachmentRepo._instance

    @staticmethod
    def set_instance(repo: "AbstractAttachmentRepo | None") -> None:
        AbstractAttachmentRepo._instance = repo

    @abstractmethod
    async def list_for_task(
        self, session: AsyncSession, task_id: uuid.UUID
    ) -> list[AttachmentRow]:
        raise NotImplementedError

    @abstractmethod
    async def get(self, session: AsyncSession, attachment_id: uuid.UUID) -> AttachmentRow | None:
        raise NotImplementedError

    @abstractmethod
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
        raise NotImplementedError

    @abstractmethod
    async def soft_delete(
        self, session: AsyncSession, attachment: Attachment, deleted_at
    ) -> None:
        raise NotImplementedError
