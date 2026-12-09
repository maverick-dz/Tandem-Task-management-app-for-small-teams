import uuid
from datetime import UTC, datetime, timedelta

from sqlalchemy import select

from app.models.notification import Notification
from app.models.task import Task
from app.models.task_assignee import TaskAssignee
from tests.factories import add_token, auth, make_task, make_team, make_user, now


async def _team(session):
    sara = await make_user(session, "Sara")  # admin
    lina = await make_user(session, "Lina")  # manager
    omar = await make_user(session, "Omar", language="fr")  # member
    team = await make_team(session, [(sara, "admin"), (lina, "manager"), (omar, "member")])
    return team, sara, lina, omar


async def test_list_tasks_orders_earliest_deadline_first_and_skips_deleted(client, session):
    team, sara, lina, omar = await _team(session)
    base = datetime(2030, 1, 10, 12, 0, tzinfo=UTC)
    await make_task(session, team, omar, title="Later", deadline=base + timedelta(days=5))
    await make_task(session, team, lina, title="Soon", deadline=base + timedelta(days=1))
    await make_task(session, team, sara, title="Deleted", deadline=base, deleted_at=now())

    res = await client.get(f"/api/v1/teams/{team.id}/tasks", headers=auth(omar))
    assert res.status_code == 200
    titles = [item["title"] for item in res.json()]
    assert titles == ["Soon", "Later"]


async def test_list_tasks_flags_agree_with_board_and_handle_deleted_accounts(client, session):
    team, sara, lina, omar = await _team(session)
    await make_task(
        session,
        team,
        omar,
        title="Overdue",
        deadline=now() - timedelta(days=2),
        created_by=sara.id,
    )
    await make_task(
        session,
        team,
        omar,
        title="Tomorrow",
        deadline=now() + timedelta(days=1),
        created_by=sara.id,
    )
    await make_task(
        session,
        team,
        omar,
        title="Done late",
        status="done",
        deadline=now() - timedelta(days=3),
        completed_at=now(),
        created_by=sara.id,
    )

    # List flags match board flags.
    tasks = {
        t["title"]: t
        for t in (await client.get(f"/api/v1/teams/{team.id}/tasks", headers=auth(omar))).json()
    }
    board = (await client.get(f"/api/v1/teams/{team.id}/board", headers=auth(omar))).json()
    board_cards = {c["title"]: c for col in ("todo", "in_progress", "done") for c in board[col]}
    for title in ("Overdue", "Tomorrow", "Done late"):
        assert tasks[title]["is_overdue"] == board_cards[title]["is_overdue"]
        assert tasks[title]["due_tomorrow"] == board_cards[title]["due_tomorrow"]

    # Promote Lina to Admin so Sara is not blocked by LAST_ADMIN, then delete Omar and Sara.
    from app.models.team_member import TeamMember

    lina_membership = await session.scalar(
        select(TeamMember).where(TeamMember.team_id == team.id, TeamMember.user_id == lina.id)
    )
    lina_membership.role = "admin"
    await session.commit()

    assert (await client.delete("/api/v1/users/me", headers=auth(omar))).status_code == 204
    assert (await client.delete("/api/v1/users/me", headers=auth(sara))).status_code == 204
    after = (await client.get(f"/api/v1/teams/{team.id}/tasks", headers=auth(lina))).json()
    assert after[0]["assignee_id"] is None
    assert after[0]["assignee_name"] is None
    assert after[0]["created_by_id"] is None
    assert after[0]["created_by_name"] is None


async def test_list_and_detail_hide_team_and_tasks_from_outsiders(client, session):
    team, _sara, _lina, omar = await _team(session)
    task = await make_task(session, team, omar)
    stranger = await make_user(session, "Yacine")

    assert (await client.get(f"/api/v1/teams/{team.id}/tasks")).status_code == 401
    assert (await client.get(f"/api/v1/tasks/{task.id}")).status_code == 401

    res_list = await client.get(f"/api/v1/teams/{team.id}/tasks", headers=auth(stranger))
    assert res_list.status_code == 404
    assert res_list.json()["code"] == "NOT_FOUND"

    res_unknown_team = await client.get(f"/api/v1/teams/{uuid.uuid4()}/tasks", headers=auth(omar))
    assert res_unknown_team.status_code == 404
    assert res_unknown_team.json()["code"] == "NOT_FOUND"

    res_detail = await client.get(f"/api/v1/tasks/{task.id}", headers=auth(stranger))
    assert res_detail.status_code == 404
    assert res_detail.json()["code"] == "TASK_NOT_FOUND"


async def test_create_task_by_manager_and_admin_notifies_assignee(client, session, push):
    team, sara, lina, omar = await _team(session)
    await add_token(session, omar, "tok-omar")
    deadline = (now() + timedelta(days=3)).isoformat()

    res = await client.post(
        f"/api/v1/teams/{team.id}/tasks",
        json={
            "title": "  Prepare slides  ",
            "notes": "Include architecture diagram",
            "assignee_id": str(omar.id),
            "deadline": deadline,
            "reminder_offset": "one_day_before",
        },
        headers=auth(lina),
    )
    assert res.status_code == 201
    body = res.json()
    assert body["team_id"] == str(team.id)
    assert body["title"] == "Prepare slides"
    assert body["notes"] == "Include architecture diagram"
    assert body["assignee_id"] == str(omar.id)
    assert body["assignee_name"] == "Omar"
    assert body["created_by_id"] == str(lina.id)
    assert body["created_by_name"] == "Lina"
    assert body["status"] == "todo"
    assert body["version"] == 1
    assert body["completed_at"] is None
    assert body["reminder_offset"] == "one_day_before"

    db_task = await session.get(Task, uuid.UUID(body["id"]))
    assert db_task.reminder == "one_day_before"

    alerts = (await session.scalars(select(Notification))).all()
    assert len(alerts) == 1
    assert alerts[0].user_id == omar.id
    assert alerts[0].type == "task_assigned"
    assert str(alerts[0].task_id) == body["id"]
    assert len(push.calls) == 1
    assert push.calls[0]["tokens"] == ["tok-omar"]

    # Admin can also create tasks.
    admin_res = await client.post(
        f"/api/v1/teams/{team.id}/tasks",
        json={
            "title": "Submit report",
            "assignee_id": str(lina.id),
            "deadline": deadline,
            "reminder_offset": "on_day",
        },
        headers=auth(sara),
    )
    assert admin_res.status_code == 201
    assert admin_res.json()["notes"] == ""


async def test_create_task_permissions_and_validation(client, session):
    team, _sara, lina, omar = await _team(session)
    outsider = await make_user(session, "Yacine")
    deadline = (now() + timedelta(days=3)).isoformat()

    # Member lacks create_task/assign_task -> 403 FORBIDDEN.
    member_res = await client.post(
        f"/api/v1/teams/{team.id}/tasks",
        json={"title": "Task", "assignee_id": str(omar.id), "deadline": deadline},
        headers=auth(omar),
    )
    assert member_res.status_code == 403
    assert member_res.json()["code"] == "FORBIDDEN"

    # Outsider gets 404 NOT_FOUND, never 403.
    outsider_res = await client.post(
        f"/api/v1/teams/{team.id}/tasks",
        json={"title": "Task", "assignee_id": str(omar.id), "deadline": deadline},
        headers=auth(outsider),
    )
    assert outsider_res.status_code == 404
    assert outsider_res.json()["code"] == "NOT_FOUND"

    # Non-member assignee -> 422 VALIDATION_ERROR naming assignee_id in detail.errors.
    bad_assignee = await client.post(
        f"/api/v1/teams/{team.id}/tasks",
        json={"title": "Task", "assignee_id": str(outsider.id), "deadline": deadline},
        headers=auth(lina),
    )
    assert bad_assignee.status_code == 422
    err = bad_assignee.json()
    assert err["code"] == "VALIDATION_ERROR"
    assert "assignee_id" in str(err["detail"]["errors"])

    # Past reminder_at is cleared to None on creation.
    soon = (now() + timedelta(minutes=10)).isoformat()
    past_rem = await client.post(
        f"/api/v1/teams/{team.id}/tasks",
        json={
            "title": "Urgent task",
            "assignee_id": str(omar.id),
            "deadline": soon,
            "reminder_offset": "one_day_before",
        },
        headers=auth(lina),
    )
    assert past_rem.status_code == 201
    db_task = await session.get(Task, uuid.UUID(past_rem.json()["id"]))
    assert db_task.reminder == "one_day_before"


async def test_read_task_detail_and_deleted(client, session):
    team, _sara, _lina, omar = await _team(session)
    task = await make_task(session, team, omar, title="Detail task")
    gone = await make_task(session, team, omar, title="Deleted task", deleted_at=now())

    res = await client.get(f"/api/v1/tasks/{task.id}", headers=auth(omar))
    assert res.status_code == 200
    assert res.json()["title"] == "Detail task"
    assert res.json()["assignee_id"] == str(omar.id)

    assert (await client.get(f"/api/v1/tasks/{gone.id}", headers=auth(omar))).status_code == 404
    assert (
        await client.get(f"/api/v1/tasks/{uuid.uuid4()}", headers=auth(omar))
    ).status_code == 404


async def test_update_task_bumps_version_resets_reminders_and_notifies_new_assignee(
    client, session, push
):
    team, sara, lina, omar = await _team(session)
    await add_token(session, sara, "tok-sara")
    await add_token(session, omar, "tok-omar")

    task = await make_task(
        session,
        team,
        omar,
        title="Old title",
        status="in_progress",
        reminder_offset="one_hour_before",
        reminder_sent_at=now() - timedelta(hours=1),
        overdue_notified_at=now() - timedelta(hours=1),
    )
    new_deadline = (now() + timedelta(days=5)).isoformat()

    # Same assignee: updates fields, bumps version, resets reminders, does NOT send assigned alert.
    same_res = await client.put(
        f"/api/v1/tasks/{task.id}",
        json={
            "title": "  Updated title  ",
            "notes": "New notes",
            "assignee_id": str(omar.id),
            "deadline": new_deadline,
            "reminder_offset": "one_day_before",
        },
        headers=auth(lina),
    )
    assert same_res.status_code == 200
    same_body = same_res.json()
    assert same_body["title"] == "Updated title"
    assert same_body["notes"] == "New notes"
    assert same_body["version"] == 2
    assert same_body["status"] == "in_progress"
    assert push.calls == []

    await session.refresh(task)
    assert task.reminder == "one_day_before"
    assert task.reminder_sent_at is None
    assert task.overdue_notified_at is None

    # Reassigning to Sara sends an assigned alert + push and preserves task status on TaskAssignee.
    reassign_res = await client.put(
        f"/api/v1/tasks/{task.id}",
        json={
            "title": "Reassigned title",
            "notes": "",
            "assignee_id": str(sara.id),
            "deadline": new_deadline,
            "reminder_offset": "one_hour_before",
        },
        headers=auth(lina),
    )
    assert reassign_res.status_code == 200
    assert reassign_res.json()["version"] == 3
    assert reassign_res.json()["assignee_id"] == str(sara.id)
    assert len(push.calls) == 1
    assert push.calls[0]["tokens"] == ["tok-sara"]

    assignees = (
        await session.scalars(select(TaskAssignee).where(TaskAssignee.task_id == task.id))
    ).all()
    assert len(assignees) == 1
    assert assignees[0].user_id == sara.id
    assert assignees[0].status == "in_progress"

    # New assignee can change status via PATCH /status, old assignee gets 403 NOT_ASSIGNEE.
    assert (
        await client.patch(
            f"/api/v1/tasks/{task.id}/status", json={"status": "done"}, headers=auth(omar)
        )
    ).status_code == 403
    assert (
        await client.patch(
            f"/api/v1/tasks/{task.id}/status", json={"status": "done"}, headers=auth(sara)
        )
    ).status_code == 200


async def test_update_task_access_and_validation(client, session):
    team, _sara, lina, omar = await _team(session)
    outsider = await make_user(session, "Yacine")
    task = await make_task(session, team, omar)
    payload = {
        "title": "Edit",
        "notes": "",
        "assignee_id": str(omar.id),
        "deadline": (now() + timedelta(days=2)).isoformat(),
        "reminder_offset": "one_day_before",
    }

    assert (
        await client.put(f"/api/v1/tasks/{task.id}", json=payload, headers=auth(omar))
    ).status_code == 403
    assert (
        await client.put(f"/api/v1/tasks/{task.id}", json=payload, headers=auth(outsider))
    ).status_code == 404
    assert (
        await client.put(f"/api/v1/tasks/{uuid.uuid4()}", json=payload, headers=auth(lina))
    ).status_code == 404

    bad_payload = {**payload, "assignee_id": str(outsider.id)}
    bad = await client.put(f"/api/v1/tasks/{task.id}", json=bad_payload, headers=auth(lina))
    assert bad.status_code == 422
    assert bad.json()["code"] == "VALIDATION_ERROR"
    assert "assignee_id" in str(bad.json()["detail"]["errors"])


async def test_delete_task_soft_deletes_and_enforces_permissions(client, session):
    team, sara, _lina, omar = await _team(session)
    outsider = await make_user(session, "Yacine")
    task = await make_task(session, team, omar)

    # Member -> 403 FORBIDDEN; outsider -> 404 TASK_NOT_FOUND.
    assert (await client.delete(f"/api/v1/tasks/{task.id}", headers=auth(omar))).status_code == 403
    assert (
        await client.delete(f"/api/v1/tasks/{task.id}", headers=auth(outsider))
    ).status_code == 404

    res = await client.delete(f"/api/v1/tasks/{task.id}", headers=auth(sara))
    assert res.status_code == 204
    assert res.content == b""

    await session.refresh(task)
    assert task.deleted_at is not None

    # Hidden everywhere after soft delete.
    assert (await client.get(f"/api/v1/teams/{team.id}/tasks", headers=auth(sara))).json() == []
    assert (await client.get(f"/api/v1/tasks/{task.id}", headers=auth(sara))).status_code == 404
    assert (await client.delete(f"/api/v1/tasks/{task.id}", headers=auth(sara))).status_code == 404
    board = (await client.get(f"/api/v1/teams/{team.id}/board", headers=auth(sara))).json()
    assert board["progress"] == {"done": 0, "total": 0}
