from datetime import UTC, datetime, timedelta
import uuid

from sqlalchemy import select

from app.models.enums import NotificationKind
from app.models.notification import Notification
from tests.factories import auth, make_task, make_team, make_user, now


async def test_list_alerts_maps_types_joins_names_and_is_private(client, session):
    sara = await make_user(session, "Sara")
    omar = await make_user(session, "Omar")
    team = await make_team(session, [(sara, "admin"), (omar, "member")])
    task = await make_task(session, team, sara, title="Private task title")
    alert = Notification(
        user_id=sara.id,
        type=NotificationKind.assigned.value,
        payload={
            "team_id": str(team.id),
            "task_id": str(task.id),
            "actor_id": str(omar.id),
        },
    )
    other_alert = Notification(
        user_id=omar.id, type=NotificationKind.overdue.value, payload={"team_id": str(team.id)}
    )
    session.add_all([alert, other_alert])
    await session.commit()

    response = await client.get("/api/v1/notifications", headers=auth(sara))
    assert response.status_code == 200
    body = response.json()
    assert len(body) == 1
    assert body[0]["id"] == str(alert.id)
    assert body[0]["type"] == "task_assigned"
    assert body[0]["team_id"] == str(team.id)
    assert body[0]["team_name"] == team.name
    assert body[0]["task_id"] == str(task.id)
    assert body[0]["actor_name"] == "Omar"
    assert body[0]["read_at"] is None
    assert "Private task title" not in str(body)


async def test_mark_one_read_is_idempotent_and_cannot_read_another_users_alert(client, session):
    sara = await make_user(session, "Sara")
    omar = await make_user(session, "Omar")
    alert = Notification(user_id=sara.id, type="assigned", payload={})
    other = Notification(user_id=omar.id, type="assigned", payload={})
    session.add_all([alert, other])
    await session.commit()

    first = await client.post(f"/api/v1/notifications/{alert.id}/read", headers=auth(sara))
    await session.refresh(alert)
    first_read_at = alert.read_at
    second = await client.post(f"/api/v1/notifications/{alert.id}/read", headers=auth(sara))
    await session.refresh(alert)
    forbidden_by_ownership = await client.post(
        f"/api/v1/notifications/{other.id}/read", headers=auth(sara)
    )
    unknown = await client.post(
        f"/api/v1/notifications/{uuid.uuid4()}/read", headers=auth(sara)
    )
    assert first.status_code == second.status_code == 204
    assert alert.read_at == first_read_at
    assert forbidden_by_ownership.status_code == unknown.status_code == 404
    assert forbidden_by_ownership.json()["code"] == "NOT_FOUND"


async def test_mark_all_read_only_changes_callers_unread_alerts(client, session):
    sara = await make_user(session, "Sara")
    omar = await make_user(session, "Omar")
    already_read = now() - timedelta(days=1)
    sara_unread = Notification(user_id=sara.id, type="assigned", payload={})
    sara_read = Notification(user_id=sara.id, type="overdue", payload={}, read_at=already_read)
    omar_unread = Notification(user_id=omar.id, type="assigned", payload={})
    session.add_all([sara_unread, sara_read, omar_unread])
    await session.commit()

    response = await client.post("/api/v1/notifications/read-all", headers=auth(sara))
    await session.refresh(sara_unread)
    await session.refresh(sara_read)
    await session.refresh(omar_unread)
    assert response.status_code == 204
    assert sara_unread.read_at is not None
    assert sara_read.read_at == already_read
    assert omar_unread.read_at is None
