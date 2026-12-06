import uuid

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
        raise NotImplementedError

    async def get_by_email(self, session: AsyncSession, email: str) -> User | None:
        """The person with this email (normalised first), unless the account is deleted."""
        raise NotImplementedError

    async def email_taken(
        self,
        session: AsyncSession,
        email: str,
        *,
        except_user_id: uuid.UUID | None = None,
    ) -> bool:
        """Used by sign-up and by the profile edit."""
        raise NotImplementedError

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
        raise NotImplementedError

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
        raise NotImplementedError

    async def set_language(self, session: AsyncSession, user: User, language: Language) -> User:
        """Also the language of push messages."""
        raise NotImplementedError

    async def set_password_hash(
        self,
        session: AsyncSession,
        user: User,
        password_hash: str,
    ) -> None:
        """After a password reset."""
        raise NotImplementedError

    async def anonymise(self, session: AsyncSession, user: User) -> None:
        """Account deletion (Law 18-07): email, name and password hash are replaced and
        `deleted_at` is set. The row stays."""
        raise NotImplementedError
