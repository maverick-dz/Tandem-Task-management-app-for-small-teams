"""Importing this package registers every table with `Base.metadata`.

`app.db.init_db` and the test fixtures create the tables from it.
"""

from app.models.attachment import Attachment
from app.models.comment import Comment
from app.models.consent import Consent
from app.models.device_token import DeviceToken
from app.models.feedback import Feedback
from app.models.notification import Notification
from app.models.password_reset_token import PasswordResetToken
from app.models.session import Session
from app.models.sync_operation import SyncOperation
from app.models.task import Task
from app.models.task_assignee import TaskAssignee
from app.models.team import Team
from app.models.team_member import TeamMember
from app.models.user import User

__all__ = [
    "Attachment",
    "Comment",
    "Consent",
    "DeviceToken",
    "Feedback",
    "Notification",
    "PasswordResetToken",
    "Session",
    "SyncOperation",
    "Task",
    "TaskAssignee",
    "Team",
    "TeamMember",
    "User",
]
