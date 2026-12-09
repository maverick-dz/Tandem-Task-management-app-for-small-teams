import re
import uuid

import pytest
from sqlalchemy import select

from app.models.enums import Role
from app.models.notification import Notification
from app.models.team import Team
from app.models.team_member import TeamMember
from tests.factories import auth, make_team, make_user


async def test_create_team_makes_creator_admin_and_lists_membership(client, session):
    sara = await make_user(session, "Sara")
    response = await client.post(
        "/api/v1/teams",
        json={"name": "Studio 4 Capstone", "purpose": "student_project"},
        headers=auth(sara),
    )
    assert response.status_code == 201, response.text
    body = response.json()
    assert body["name"] == "Studio 4 Capstone"
    assert body["purpose"] == "student_project"
    assert body["role"] == "admin"
    assert body["member_count"] == 1
    created_team = await session.get(Team, uuid.UUID(body["id"]))
    assert created_team is not None
    assert re.fullmatch(r"[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{6}", created_team.invite_code)

    listed = await client.get("/api/v1/teams", headers=auth(sara))
    assert listed.status_code == 200
    assert listed.json() == [body]


def _set_invite(team: Team, code: str) -> None:
    team.invite_code = code


async def test_join_team_normalizes_code_notifies_admins_and_rejects_duplicate(
    client, session
):
    admin = await make_user(session, "Sara")
    joiner = await make_user(session, "Omar")
    team = await make_team(session, [(admin, "admin")])
    _set_invite(team, "QX47MP")
    await session.commit()

    joined = await client.post(
        "/api/v1/teams/join", json={"invite_code": "QX4 7-MP"}, headers=auth(joiner)
    )
    assert joined.status_code == 200, joined.text
    assert joined.json()["role"] == "member"
    assert joined.json()["member_count"] == 2

    membership = await session.scalar(
        select(TeamMember).where(TeamMember.team_id == team.id, TeamMember.user_id == joiner.id)
    )
    assert membership is not None and membership.role == Role.member.value

    alert = await session.scalar(select(Notification).where(Notification.user_id == admin.id))
    assert alert is not None
    assert alert.type == "member_joined"
    assert alert.payload == {"team_id": str(team.id), "actor_id": str(joiner.id)}

    duplicate = await client.post(
        "/api/v1/teams/join", json={"invite_code": "QX47MP"}, headers=auth(joiner)
    )
    assert duplicate.status_code == 409
    assert duplicate.json()["code"] == "ALREADY_MEMBER"


async def test_bad_or_unknown_invite_codes_are_same_404(client, session):
    user = await make_user(session, "Sara")
    malformed = await client.post(
        "/api/v1/teams/join", json={"invite_code": "bad-code!"}, headers=auth(user)
    )
    unknown = await client.post(
        "/api/v1/teams/join", json={"invite_code": "QX47MP"}, headers=auth(user)
    )
    assert malformed.status_code == unknown.status_code == 404
    assert malformed.json()["code"] == unknown.json()["code"] == "INVALID_INVITE_CODE"


async def test_team_privacy_permissions_and_invite_visibility(client, session):
    admin = await make_user(session, "Sara")
    manager = await make_user(session, "Lina")
    outsider = await make_user(session, "Yacine")
    team = await make_team(session, [(admin, "admin"), (manager, "manager")])

    own_team = await client.get(f"/api/v1/teams/{team.id}", headers=auth(admin))
    assert own_team.status_code == 200
    assert own_team.json()["role"] == "admin"
    assert own_team.json()["member_count"] == 2

    # Existing member without manage_team is forbidden; a non-member is not told it exists.
    denied = await client.patch(
        f"/api/v1/teams/{team.id}",
        json={"name": "Renamed", "purpose": "other"},
        headers=auth(manager),
    )
    hidden = await client.get(f"/api/v1/teams/{team.id}", headers=auth(outsider))
    assert denied.status_code == 403 and denied.json()["code"] == "FORBIDDEN"
    assert hidden.status_code == 404 and hidden.json()["code"] == "NOT_FOUND"

    manager_invite = await client.get(f"/api/v1/teams/{team.id}/invite", headers=auth(manager))
    outsider_invite = await client.get(f"/api/v1/teams/{team.id}/invite", headers=auth(outsider))
    admin_invite = await client.get(f"/api/v1/teams/{team.id}/invite", headers=auth(admin))
    assert manager_invite.status_code == 403
    assert outsider_invite.status_code == 404
    assert admin_invite.status_code == 200
    assert admin_invite.json() == {"team_id": str(team.id), "code": team.invite_code}

    updated = await client.patch(
        f"/api/v1/teams/{team.id}",
        json={"name": "New name", "purpose": "volunteer_group"},
        headers=auth(admin),
    )
    assert updated.status_code == 200
    assert updated.json()["name"] == "New name"
    assert updated.json()["purpose"] == "volunteer_group"
