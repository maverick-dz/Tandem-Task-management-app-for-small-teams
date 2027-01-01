import uuid
from datetime import datetime

from pydantic import BaseModel, Field, field_validator

MAX_COMMENT_LENGTH = 4000


class CommentCreate(BaseModel):
    body: str = Field(min_length=1, max_length=MAX_COMMENT_LENGTH)

    @field_validator("body")
    @classmethod
    def _not_blank(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("comment must not be blank")
        return value


class CommentUpdate(CommentCreate):
    pass


class CommentOut(BaseModel):
    id: uuid.UUID
    task_id: uuid.UUID
    user_id: uuid.UUID
    author_name: str
    body: str
    created_at: datetime
    updated_at: datetime
