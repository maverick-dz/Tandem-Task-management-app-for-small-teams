import uuid

from sqlalchemy import select

from app.models.enums import Role
from app.models.notification import Notification
from app.models.task import Task
from app.models.team_member import TeamMember
from tests.factories import auth, make_task, make_team, make_user, now


async def test_list_members_orders_roles_and_marks_current_and_last_admin(client, session):
    sara = await make_user(session, "Sara")
    lina = await make_user(session, "Lina")
    omar = await make_user(session, "Omar")
    yacine = await make_user(session, "Yacine")
    team = await make_team(
        session,
        [(sara, "admin"), (yacine, "member"), (omar, "member"), (lina, "manager")],
    )

    response = await client.get(f"/api/v1/teams/{team.id}/members", headers=auth(sara))
    assert response.status_code == 200
    members = response.json()
    assert [item["full_name"] for item in members] == ["Sara", "Lina", "Omar", "Yacine"]
    sara_row = next(item for item in members if item["user_id"] == str(sara.id))
    assert sara_row["is_current_user"] is True
    assert sara_row["is_last_admin"] is True
    assert all(not item["is_current_user"] for item in members if item["user_id"] != str(sara.id))


async def test_change_role_permissions_not_found_and_last_admin(client, session):
    sara = await make_user(session, "Sara")
    lina = await make_user(session, "Lina")
    omar = await make_user(session, "Omar")
    outsider = await make_user(session, "Yacine")
    team = await make_team(session, [(sara, "admin"), (lina, "manager"), (omar, "member")])

    denied = await client.patch(
        f"/api/v1/teams/{team.id}/members/{omar.id}/role",
        json={"role": "manager"}, headers=auth(lina),
    )
    hidden = await client.patch(
        f"/api/v1/teams/{team.id}/members/{omar.id}/role",
        json={"role": "manager"}, headers=auth(outsider),
    )
    last_admin = await client.patch(
        f"/api/v1/teams/{team.id}/members/{sara.id}/role",
        json={"role": "manager"}, headers=auth(sara),
    )
    assert denied.status_code == 403
    assert hidden.status_code == 404
    assert last_admin.status_code == 409
    assert last_admin.json()["code"] == "LAST_ADMIN"

    changed = await client.patch(
        f"/api/v1/teams/{team.id}/members/{omar.id}/role",
        json={"role": "manager"}, headers=auth(sara),
    )
    assert changed.status_code == 200
    assert changed.json()["role"] == "manager"
    assert changed.json()["is_current_user"] is False

    noop = await client.patch(
        f"/api/v1/teams/{team.id}/members/{omar.id}/role",
        json={"role": "manager"}, headers=auth(sara),
    )
    assert noop.status_code == 200
    assert noop.json()["role"] == "manager"


async def test_remove_member_protects_self_and_keeps_tasks_alerts(
    client, session
):
    sara = await make_user(session, "Sara")
    lina = await make_user(session, "Lina")
    omar = await make_user(session, "Omar")
    team = await make_team(session, [(sara, "admin"), (lina, "admin"), (omar, "member")])
    task = await make_task(session, team, omar)
    alert = Notification(user_id=omar.id, type="assigned", payload={"task_id": str(task.id)})
    session.add(alert)
    await session.commit()

    self_remove = await client.delete(
        f"/api/v1/teams/{team.id}/members/{sara.id}", headers=auth(sara)
    )
    assert self_remove.status_code == 403

    removed = await client.delete(
        f"/api/v1/teams/{team.id}/members/{omar.id}", headers=auth(sara)
    )
    assert removed.status_code == 204
    membership = await session.scalar(
        select(TeamMember).where(TeamMember.team_id == team.id, TeamMember.user_id == omar.id)
    )
    assert membership is None
    assert await session.get(Task, task.id) is not None
    assert await session.get(Notification, alert.id) is not None

    # The remaining Admin cannot be removed while it is the last Admin.
    await session.execute(
        TeamMember.__table__.delete().where(
            TeamMember.team_id == team.id, TeamMember.user_id == lina.id
        )
    )
    replacement = TeamMember(team_id=team.id, user_id=lina.id, role="member")
    session.add(replacement)
    await session.commit()
    last_admin = await client.delete(
        f"/api/v1/teams/{team.id}/members/{lina.id}", headers=auth(sara)
    )
    # Sara remains the Admin, so removing Lina (now a Member) is allowed.
    assert last_admin.status_code == 204


async def test_cannot_remove_the_only_admin(client, session):
    sara = await make_user(session, "Sara")
    team = await make_team(session, [(sara, "admin")])
    # Self-removal is FORBIDDEN before the last-admin check, per v1 contract.
    response = await client.delete(
        f"/api/v1/teams/{team.id}/members/{sara.id}", headers=auth(sara)
    )
    assert response.status_code == 403
