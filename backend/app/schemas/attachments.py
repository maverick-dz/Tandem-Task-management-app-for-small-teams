import uuid
from datetime import datetime

from pydantic import BaseModel, Field


class AttachmentOut(BaseModel):
    id: uuid.UUID
    task_id: uuid.UUID
    uploaded_by_id: uuid.UUID | None
    uploaded_by_name: str
    filename: str
    content_type: str
    size_bytes: int = Field(ge=0)
    created_at: datetime


class AttachmentDownloadOut(BaseModel):
    download_url: str
    expires_at: datetime
