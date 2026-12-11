import enum


class ReminderOffset(str, enum.Enum):
    on_day = "on_day"  # 08:00 on the day of the deadline
    one_day_before = "one_day_before"
    one_hour_before = "one_hour_before"


class Role(str, enum.Enum):
    admin = "admin"
    manager = "manager"
    member = "member"


class TaskStatus(str, enum.Enum):
    todo = "todo"
    in_progress = "in_progress"
    done = "done"


class Language(str, enum.Enum):
    device = "device"
    ar = "ar"
    fr = "fr"
    en = "en"


class FeedbackKind(str, enum.Enum):
    problem = "problem"
    idea = "idea"
    other = "other"


class NotificationKind(str, enum.Enum):
    """What is stored in `notifications.type` (and what the jobs and services pass around)."""

    assigned = "assigned"
    due_soon = "due_soon"
    overdue = "overdue"
    task_done = "task_done"
    member_joined = "member_joined"  # someone joined with the invite code: told to the Admins
    weekly_summary = "weekly_summary"  # after version 1 (spec 5.3), reserved


class NotificationType(str, enum.Enum):
    """What the API sends in `type` of an alert: the values of the app's `NotificationType`."""

    task_assigned = "task_assigned"
    task_reminder = "task_reminder"
    task_overdue = "task_overdue"
    task_completed = "task_completed"
    member_joined = "member_joined"
    weekly_summary = "weekly_summary"


# Stored kind -> API type. Kept here so the two vocabularies cannot drift apart.
NOTIFICATION_API_TYPE: dict[NotificationKind, NotificationType] = {
    NotificationKind.assigned: NotificationType.task_assigned,
    NotificationKind.due_soon: NotificationType.task_reminder,
    NotificationKind.overdue: NotificationType.task_overdue,
    NotificationKind.task_done: NotificationType.task_completed,
    NotificationKind.member_joined: NotificationType.member_joined,
    NotificationKind.weekly_summary: NotificationType.weekly_summary,
}


class TeamPurpose(str, enum.Enum):
    student_project = "student_project"
    small_business = "small_business"
    volunteer_group = "volunteer_group"
    other = "other"


class ResetStatus(str, enum.Enum):
    """Where a password-reset link stands (the app's `ResetStatus`)."""

    none = "none"  # no usable request, or the link is unknown
    pending = "pending"  # can still be used
    expired = "expired"  # older than `password_reset_minutes`
    used = "used"  # already set a new password


class Platform(str, enum.Enum):
    android = "android"
    ios = "ios"
    web = "web"
