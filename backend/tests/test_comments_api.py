import uuid


from app.models.comment import Comment
from tests.factories import auth, make_task, make_team, make_user


async def _fixture(session):
    sara = await make_user(session, "Sara")
    lina = await make_user(session, "Lina")
    omar = await make_user(session, "Omar")
    outsider = await make_user(session, "Yacine")
    team = await make_team(session, [(sara, "admin"), (lina, "manager"), (omar, "member")])
    task = await make_task(session, team, omar, title="Prepare demo")
    return team, task, sara, lina, omar, outsider


async def test_comments_create_list_update_and_delete(client, session):
    _team, task, _sara, lina, _omar, _outsider = await _fixture(session)

    created = await client.post(
        f"/api/v1/tasks/{task.id}/comments",
        json={"body": "  Looks good!  "},
        headers=auth(lina),
    )
    assert created.status_code == 201, created.text
    body = created.json()
    assert body["body"] == "Looks good!"
    assert body["author_name"] == "Lina"
    assert body["task_id"] == str(task.id)

    listed = await client.get(f"/api/v1/tasks/{task.id}/comments", headers=auth(lina))
    assert listed.status_code == 200
    assert len(listed.json()) == 1
    assert listed.json()[0]["id"] == body["id"]

    updated = await client.patch(
        f"/api/v1/comments/{body['id']}",
        json={"body": "Updated comment"},
        headers=auth(lina),
    )
    assert updated.status_code == 200
    assert updated.json()["body"] == "Updated comment"

    deleted = await client.delete(f"/api/v1/comments/{body['id']}", headers=auth(lina))
    assert deleted.status_code == 204
    assert deleted.content == b""
    assert (
        await client.get(f"/api/v1/tasks/{task.id}/comments", headers=auth(lina))
    ).json() == []


async def test_comments_are_team_private_and_edits_are_author_only(client, session):
    _team, task, _sara, lina, _omar, outsider = await _fixture(session)
    comment = Comment(task_id=task.id, user_id=lina.id, body="For review")
    session.add(comment)
    await session.commit()

    outsider_list = await client.get(
        f"/api/v1/tasks/{task.id}/comments", headers=auth(outsider)
    )
    assert outsider_list.status_code == 404

    non_author_edit = await client.patch(
        f"/api/v1/comments/{comment.id}",
        json={"body": "Changed"},
        headers=auth(outsider),
    )
    assert non_author_edit.status_code == 404

    # Sara is an Admin but comments can only be edited by their author.
    sara = await make_user(session, "Sara2")
    # Add as another Admin for the same team.
    from app.models.team_member import TeamMember

    session.add(TeamMember(team_id=task.team_id, user_id=sara.id, role="admin"))
    await session.commit()
    admin_edit = await client.patch(
        f"/api/v1/comments/{comment.id}",
        json={"body": "Changed"},
        headers=auth(sara),
    )
    assert admin_edit.status_code == 403


async def test_member_cannot_delete_another_members_comment_and_author_can(client, session):
    _team, task, _sara, lina, omar, _outsider = await _fixture(session)
    comment = Comment(task_id=task.id, user_id=lina.id, body="Manager comment")
    session.add(comment)
    await session.commit()

    member_delete = await client.delete(
        f"/api/v1/comments/{comment.id}", headers=auth(omar)
    )
    assert member_delete.status_code == 403

    manager_delete = await client.delete(
        f"/api/v1/comments/{comment.id}", headers=auth(lina)
    )
    assert manager_delete.status_code == 204


async def test_comment_validation_and_missing_task(client, session):
    _team, task, _sara, lina, _omar, _outsider = await _fixture(session)
    empty = await client.post(
        f"/api/v1/tasks/{task.id}/comments", json={"body": "   "}, headers=auth(lina)
    )
    assert empty.status_code == 422
    assert empty.json()["code"] == "VALIDATION_ERROR"

    missing = await client.get(
        f"/api/v1/tasks/{uuid.uuid4()}/comments", headers=auth(lina)
    )
    assert missing.status_code == 404


async def test_comment_author_can_delete_own_comment(client, session):
    _team, task, _sara, _lina, omar, _outsider = await _fixture(session)
    comment = Comment(task_id=task.id, user_id=omar.id, body="My update")
    session.add(comment)
    await session.commit()

    deleted = await client.delete(
        f"/api/v1/comments/{comment.id}", headers=auth(omar)
    )
    assert deleted.status_code == 204
