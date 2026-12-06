"""Rules shared by the request schemas. They mirror `core/domain/constraints` of the app."""

import re

EMAIL_PATTERN = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")

FULL_NAME_MIN = 2
FULL_NAME_MAX = 120
PASSWORD_MIN = 8
PASSWORD_MAX = 128
TEAM_NAME_MIN = 1
TEAM_NAME_MAX = 80
TASK_TITLE_MAX = 200
TASK_NOTES_MAX = 2000

# Six characters, no I, O, 0 or 1 (the app shows them in groups of three).
INVITE_CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
INVITE_CODE_PATTERN = re.compile(r"^[A-HJ-NP-Z2-9]{6}$")


def clean_name(value: str, *, minimum: int, maximum: int) -> str:
    """Trimmed, and between `minimum` and `maximum` characters (code points, as Postgres counts)."""
    value = value.strip()
    if not minimum <= len(value) <= maximum:
        raise ValueError(f"must be {minimum} to {maximum} characters")
    return value


def clean_email(value: str) -> str:
    """Trimmed and lower-cased: the column is compared case-insensitively."""
    value = value.strip().lower()
    if not EMAIL_PATTERN.match(value):
        raise ValueError("invalid email address")
    return value
