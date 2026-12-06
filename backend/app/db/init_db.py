"""Creates the tables that do not exist yet. This replaces Alembic (team decision).

    python -m app.db.init_db

Safe to run again: existing tables are left alone. It never alters a table that
already exists, so a changed column on Neon is applied by hand with plain SQL
(`ALTER TABLE ...`), and the model is changed in the same commit.
"""

import asyncio

import app.models  # noqa: F401  (registers every table with Base.metadata)
from app.db.base import Base
from app.db.session import engine


async def create_tables() -> None:
    async with engine.begin() as connection:
        await connection.run_sync(Base.metadata.create_all)


if __name__ == "__main__":
    asyncio.run(create_tables())
