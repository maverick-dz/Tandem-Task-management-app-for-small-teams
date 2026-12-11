from datetime import UTC, datetime

from sqlalchemy import DateTime, String
from sqlalchemy import Enum as SAEnum
from sqlalchemy.dialects.postgresql import ENUM as PG_ENUM
from sqlalchemy.types import TypeDecorator


def pg_enum(pg_name: str, values: tuple[str, ...]) -> SAEnum:
    """Native PostgreSQL ENUM on Neon (existing type), VARCHAR on SQLite."""
    return SAEnum(
        *values,
        name=pg_name,
        native_enum=True,
        create_constraint=False,
    ).with_variant(
        PG_ENUM(*values, name=pg_name, create_type=False),
        "postgresql",
    )


class ReminderOffsetType(TypeDecorator):
    """Maps API `on_day` <-> Neon `on_the_day` for `reminder_offset`."""

    impl = String(32)
    cache_ok = True

    def load_dialect_impl(self, dialect):
        if dialect.name == "postgresql":
            return dialect.type_descriptor(
                PG_ENUM(
                    "none",
                    "on_the_day",
                    "one_day_before",
                    "one_hour_before",
                    name="reminder_offset",
                    create_type=False,
                )
            )
        return dialect.type_descriptor(String(32))

    def process_bind_param(self, value, dialect):
        if value is None:
            return "none"
        raw = value.value if hasattr(value, "value") else str(value)
        if raw == "on_day":
            return "on_the_day"
        return raw

    def process_result_value(self, value, dialect):
        if value is None or value == "none":
            return None
        if value == "on_the_day":
            return "on_day"
        return value


class UTCDateTime(TypeDecorator):
    """A timezone-aware UTC datetime on every database.

    PostgreSQL (Neon) keeps `timestamptz`. SQLite, used by the tests, drops the
    offset, so values are converted to UTC on the way in and tagged as UTC on
    the way out.
    """

    impl = DateTime(timezone=True)
    cache_ok = True

    def process_bind_param(self, value: datetime | None, dialect):
        if value is None:
            return None
        if value.tzinfo is None:
            raise ValueError("naive datetime: use timezone-aware values (UTC)")
        return value.astimezone(UTC)

    def process_result_value(self, value: datetime | None, dialect):
        if value is None:
            return None
        if value.tzinfo is None:
            return value.replace(tzinfo=UTC)
        return value.astimezone(UTC)
