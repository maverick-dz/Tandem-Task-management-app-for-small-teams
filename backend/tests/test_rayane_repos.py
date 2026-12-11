from datetime import UTC, datetime, timedelta

from app.models.enums import Language, ReminderOffset, TaskStatus
from app.repositories.password_reset_token_repo import AbstractPasswordResetTokenRepo
from app.repositories.tables.user_table import UserTable
from app.repositories.task_assignee_repo import AbstractTaskAssigneeRepo
from app.repositories.task_repo import AbstractTaskRepo
from app.repositories.user_repo import AbstractUserRepo
from tests.factories import make_team, make_user


async def test_user_repo_operations_flush_without_committing(session):
    repo = AbstractUserRepo.get_instance()
    table = UserTable.get_instance()

    user = await repo.create(
        session,
        email="  Sara@Example.com ",
        password_hash="hashed",
        full_name="Sara",
        language=Language.en,
    )
    # Flushed (id & defaults exist) inside an uncommitted transaction.
    assert session.in_transaction()
    assert user.id is not None
    assert await table.count_records(session) == 1
    assert len(await table.get_records(session)) == 1

    assert await repo.get_by_id(session, user.id) is user
    assert await repo.get_by_email(session, "SARA@example.com") is user
    assert await repo.email_taken(session, "sara@example.com")
    assert not await repo.email_taken(session, "sara@example.com", except_user_id=user.id)

    await repo.update_profile(session, user, full_name="Sara B", email="SB@Example.com")
    assert user.full_name == "Sara B"
    assert user.email == "sb@example.com"

    await repo.set_language(session, user, Language.ar)
    assert user.language == "ar"

    await repo.set_password_hash(session, user, "new-hash")
    assert user.password_hash == "new-hash"

    await repo.anonymise(session, user)
    assert user.deleted_at is not None
    assert await repo.get_by_id(session, user.id) is None
    assert await repo.get_by_email(session, user.email) is None
    assert await table.find_by_email(session, user.email) is user

    # Rollback proves the repository never committed on its own.
    await session.rollback()
    assert await table.count_records(session) == 0


async def test_password_reset_token_repo_invalidation_and_mark_used(session):
    user = await make_user(session, "Sara", "sara@example.com")
    repo = AbstractPasswordResetTokenRepo.get_instance()
    now = datetime.now(UTC)

    expired = await repo.create(
        session,
        user_id=user.id,
        token_hash="a" * 64,
        expires_at=now - timedelta(minutes=5),
    )
    pending = await repo.create(
        session,
        user_id=user.id,
        token_hash="b" * 64,
        expires_at=now + timedelta(minutes=30),
    )

    count = await repo.invalidate_pending_for_user(session, user.id, now)
    assert count == 1
    assert expired.used_at is None
    assert pending.used_at == now

    newest = await repo.create(
        session,
        user_id=user.id,
        token_hash="c" * 64,
        expires_at=now + timedelta(minutes=30),
    )
    assert await repo.get_by_hash(session, "c" * 64) is newest
    assert await repo.get_by_hash(session, "z" * 64) is None
    await repo.mark_used(session, newest, now)
    assert newest.used_at == now


async def test_task_and_assignee_repos_replace_assignee_and_soft_delete(session):
    sara = await make_user(session, "Sara")
    omar = await make_user(session, "Omar")
    team = await make_team(session, [(sara, "admin"), (omar, "member")])

    task_repo = AbstractTaskRepo.get_instance()
    assignee_repo = AbstractTaskAssigneeRepo.get_instance()
    deadline = datetime.now(UTC) + timedelta(days=2)

    task = await task_repo.create(
        session,
        team_id=team.id,
        title="Spec",
        notes="v1",
        deadline=deadline,
        reminder_offset=ReminderOffset.one_day_before,
        owner_id=omar.id,
        created_by=sara.id,
    )
    await assignee_repo.assign(session, task_id=task.id, user_id=omar.id, status=TaskStatus.todo)

    row = await task_repo.get(session, task.id)
    assert row is not None
    assert row.assignee_id == omar.id
    assert row.assignee_name == "Omar"
    assert row.created_by_name == "Sara"

    # Re-assigning replaces the previous assignee cleanly.
    await assignee_repo.assign(
        session, task_id=task.id, user_id=sara.id, status=TaskStatus.in_progress
    )
    assert await assignee_repo.get(session, task.id, omar.id) is None
    assert await assignee_repo.get(session, task.id, sara.id) is not None

    await task_repo.update(
        session,
        task,
        title="Spec v2",
        notes="updated",
        deadline=deadline + timedelta(days=1),
        reminder_offset=ReminderOffset.on_day,
    )
    assert task.version == 2
    assert task.title == "Spec v2"

    rows = await task_repo.list_for_team(session, team.id)
    assert [r.task.id for r in rows] == [task.id]

    await assignee_repo.delete_for_user(session, sara.id)
    assert await assignee_repo.get(session, task.id, sara.id) is None

    await task_repo.soft_delete(session, task, datetime.now(UTC))
    assert await task_repo.get(session, task.id) is None
    assert await task_repo.list_for_team(session, team.id) == []
