import uuid
from abc import ABC, abstractmethod
from typing import ClassVar

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.enums import Language
from app.models.user import User


class AbstractUserRepo(ABC):
    """What the services need from the `users` table.

    People with an account. A person who deleted their account keeps an anonymous row
    (`deleted_at` set), so history stays consistent.

    Methods take the request's `AsyncSession` first. They add and change rows (flush) but never
    commit: the service decides where the transaction ends.
    """

    _instance: ClassVar["AbstractUserRepo | None"] = None

    @staticmethod
    def get_instance() -> "AbstractUserRepo":
        if AbstractUserRepo._instance is None:
            # Imported here: user_db_repo imports this file.
            from app.repositories.user_db_repo import UserDBRepo

            AbstractUserRepo._instance = UserDBRepo()
        return AbstractUserRepo._instance

    @staticmethod
    def set_instance(repo: "AbstractUserRepo | None") -> None:
        """Tests put a fake here (the `TodoDummy` of the course). None goes back to the database."""
        AbstractUserRepo._instance = repo

    @abstractmethod
    async def get_by_id(self, session: AsyncSession, user_id: uuid.UUID) -> User | None:
        """The person, unless the account is deleted. Used to authenticate a token."""

    @abstractmethod
    async def get_by_email(self, session: AsyncSession, email: str) -> User | None:
        """The person with this email (normalised first), unless the account is deleted."""

    @abstractmethod
    async def email_taken(
        self,
        session: AsyncSession,
        email: str,
        *,
        except_user_id: uuid.UUID | None = None,
    ) -> bool:
        """Used by sign-up and by the profile edit."""

    @abstractmethod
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

    @abstractmethod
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

    @abstractmethod
    async def set_language(self, session: AsyncSession, user: User, language: Language) -> User:
        """Also the language of push messages."""

    @abstractmethod
    async def set_password_hash(
        self,
        session: AsyncSession,
        user: User,
        password_hash: str,
    ) -> None:
        """After a password reset."""

    @abstractmethod
    async def anonymise(self, session: AsyncSession, user: User) -> None:
        """Account deletion (Law 18-07): email, name and password hash are replaced and
        `deleted_at` is set. The row stays."""
