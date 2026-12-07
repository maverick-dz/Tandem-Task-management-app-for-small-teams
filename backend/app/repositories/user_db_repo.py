import uuid
from datetime import UTC, datetime
from typing import Any

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import Language
from app.models.user import User
from app.repositories.tables.user_table import UserTable
from app.repositories.user_repo import AbstractUserRepo


class UserDBRepo(AbstractUserRepo):
    """`users` on Neon, through `UserTable`."""

    def __init__(self) -> None:
        self._table = UserTable.get_instance()

    async def get_by_id(self, session: AsyncSession, user_id: uuid.UUID) -> User | None:
        """The person, unless the account is deleted. Used to authenticate a token."""
        user = await self._table.get_by_id(session, user_id)
        if user is None or user.deleted_at is not None:
            return None
        return user

    async def get_by_email(self, session: AsyncSession, email: str) -> User | None:
        """The person with this email (normalised first), unless the account is deleted."""
        user = await self._table.find_by_email(session, email.strip().lower())
        if user is None or user.deleted_at is not None:
            return None
        return user

    async def email_taken(
        self,
        session: AsyncSession,
        email: str,
        *,
        except_user_id: uuid.UUID | None = None,
    ) -> bool:
        """Used by sign-up and by the profile edit."""
        return await self._table.email_exists(
            session, email.strip().lower(), except_user_id=except_user_id
        )

    async def create(
        self,
        session: AsyncSession,
        *,
        email: str,
        password_hash: str,
        full_name: str,
        language: Language,
    ) -> User:
        """Adds the account. Two sign-ups racing for one email end in EMAIL_TAKEN (409): the
        unique index decides."""
        user = User(
            email=email.strip().lower(),
            password_hash=password_hash,
            full_name=full_name,
            language=language.value,
        )
        return await self._table.insert_record(session, user)

    async def update_profile(
        self,
        session: AsyncSession,
        user: User,
        *,
        full_name: str | None,
        email: str | None,
    ) -> User:
        """Changes only the fields given. EMAIL_TAKEN (409) when another account has the
        email."""
        values: dict[str, Any] = {}
        if full_name is not None:
            values["full_name"] = full_name
        if email is not None:
            values["email"] = email.strip().lower()
        if not values:
            return user
        return await self._table.update_record(session, user, values)

    async def set_language(self, session: AsyncSession, user: User, language: Language) -> User:
        """Also the language of push messages."""
        return await self._table.update_record(session, user, {"language": language.value})

    async def set_password_hash(
        self,
        session: AsyncSession,
        user: User,
        password_hash: str,
    ) -> None:
        """After a password reset."""
        await self._table.update_record(session, user, {"password_hash": password_hash})

    async def anonymise(self, session: AsyncSession, user: User) -> None:
        """Account deletion (Law 18-07): email, name and password hash are replaced and
        `deleted_at` is set. The row stays."""
        await self._table.update_record(
            session,
            user,
            {
                "email": f"deleted-{user.id}@deleted.invalid",
                "full_name": "Deleted user",
                "password_hash": "",
                "deleted_at": datetime.now(UTC),
            },
        )
