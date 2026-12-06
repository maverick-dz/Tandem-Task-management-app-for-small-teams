import uuid
from datetime import datetime

from pydantic import BaseModel

from app.models.enums import Role


class MemberOut(BaseModel):
    """One row of Team and roles (screen 013). There is no email: no design shows one."""

    user_id: uuid.UUID
    full_name: str
    role: Role
    joined_at: datetime
    is_current_user: bool  # the "You" badge
    is_last_admin: bool  # the only Admin: the role cannot change and they cannot be removed


class RoleUpdate(BaseModel):
    role: Role
