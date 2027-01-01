"""Read models: what a repository returns when a row alone is not enough.

A repository joins a few tables (the member's name, the team's member count, the alert's team
name) so that a service never runs a query of its own. These are plain, frozen records, like
the `done == 1` to `bool` mapping of the course's `TodoDBRepo`.
"""

import uuid
from dataclasses import dataclass
from datetime import datetime

from app.models.attachment import Attachment
from app.models.comment import Comment
from app.models.notification import Notification
from app.models.task import Task
from app.models.team import Team


@dataclass(frozen=True, slots=True)
class TeamRow:
    """A team with the signed-in person's role and the number of members."""

    team: Team
    role: str
    member_count: int
    joined_at: datetime  # when the person joined: lists are "oldest membership first"


@dataclass(frozen=True, slots=True)
class MemberRow:
    """One member of a team with the name of the person."""

    user_id: uuid.UUID
    full_name: str
    role: str
    joined_at: datetime


@dataclass(frozen=True, slots=True)
class TaskRow:
    """A task with its single assignee and its creator. Both are None when the account is gone."""

    task: Task
    assignee_id: uuid.UUID | None
    assignee_name: str | None
    created_by_name: str | None


@dataclass(frozen=True, slots=True)
class AlertRow:
    """An alert with the names the Alerts screen shows. Each of them can be None."""

    notification: Notification
    team_id: uuid.UUID | None
    team_name: str | None
    task_id: uuid.UUID | None
    actor_name: str | None


@dataclass(frozen=True, slots=True)
class CommentRow:
    """A task comment with its author's display name."""

    comment: Comment
    author_name: str


@dataclass(frozen=True, slots=True)
class AttachmentRow:
    """Attachment metadata with the uploader's display name snapshot."""

    attachment: Attachment
    uploaded_by_name: str
