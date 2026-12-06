import uuid
from datetime import datetime

from pydantic import BaseModel

from app.models.enums import NotificationType


class AlertOut(BaseModel):
    """One row of the Alerts screen (012).

    The row of `notifications` joined with the team name and the actor name. Team, task
    and actor can each be missing (a deleted team, a deleted task, an account that is
    gone), and the app copes with each. The title of the task is never here: the app
    loads it after it opens the alert.
    """

    id: uuid.UUID
    type: NotificationType
    created_at: datetime
    read_at: datetime | None  # null while unread
    team_id: uuid.UUID | None
    team_name: str | None
    task_id: uuid.UUID | None
    actor_name: str | None
