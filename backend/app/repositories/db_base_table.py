from typing import Any, ClassVar, Generic, Self, TypeVar

from sqlalchemy import func, inspect, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.db.base import Base

ModelT = TypeVar("ModelT", bound=Base)


class DBBaseTable(Generic[ModelT]):
    """The functions every table has (the `DBBaseTable` of the course): get, insert, update,
    delete. A table class adds the queries that belong only to its table.

    There is one instance per table class: `UserTable.get_instance()` always returns the same
    object. It holds no connection and no session: every function receives the request's
    `AsyncSession`, so one instance is safe for every request.
    """

    model: type[ModelT]
    _instance: ClassVar[Any] = None

    @classmethod
    def get_instance(cls) -> Self:
        if cls.__dict__.get("_instance") is None:
            cls._instance = cls()
        return cls._instance

    async def get_records(
        self, session: AsyncSession, *, limit: int | None = None, offset: int = 0
    ) -> list[ModelT]:
        """Rows of the table, in primary-key order."""
        pk_cols = tuple(inspect(self.model).primary_key)
        stmt = select(self.model).order_by(*pk_cols).offset(offset)
        if limit is not None:
            stmt = stmt.limit(limit)
        return list(await session.scalars(stmt))

    async def get_by_id(self, session: AsyncSession, record_id: Any) -> ModelT | None:
        """The row with this primary key, or None."""
        return await session.get(self.model, record_id)

    async def insert_record(self, session: AsyncSession, record: ModelT) -> ModelT:
        """Adds the row and flushes, so its defaults (id, timestamps) are filled."""
        session.add(record)
        await session.flush()
        return record

    async def update_record(
        self, session: AsyncSession, record: ModelT, values: dict[str, Any]
    ) -> ModelT:
        """Sets the given columns and flushes."""
        for key, value in values.items():
            setattr(record, key, value)
        await session.flush()
        return record

    async def delete_record(self, session: AsyncSession, record: ModelT) -> None:
        """Deletes the row and flushes."""
        await session.delete(record)
        await session.flush()

    async def count_records(self, session: AsyncSession) -> int:
        """Number of rows."""
        total = await session.scalar(select(func.count()).select_from(self.model))
        return int(total or 0)
