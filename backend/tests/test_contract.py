"""Pins the endpoint contract and the repository wiring.

The original API is contract-first. This test also pins N's proposed comments and attachments
routes while their extension document is reviewed by the team lead. The request-shape check only
verifies that documented requests are accepted by routing/validation; feature tests verify behavior.
"""

import pkgutil
import uuid
from datetime import UTC, datetime, timedelta

import httpx
import pytest
from fastapi import FastAPI

import app.repositories.tables as tables_package
from app import repositories
from app.core.errors import register_error_handlers
from app.main import app
from app.repositories.db_base_table import DBBaseTable
from tests.factories import auth, make_user

ID = str(uuid.uuid4())
OTHER_ID = str(uuid.uuid4())
TOKEN = "t" * 24
DEADLINE = (datetime.now(UTC) + timedelta(days=3)).isoformat()
TASK_BODY = {
    "title": "Draft survey questions",
    "notes": "",
    "assignee_id": OTHER_ID,
    "deadline": DEADLINE,
    "reminder_offset": "one_day_before",
}

SIGN_UP_BODY = {"full_name": "Sara Ben", "email": "sara@example.com", "password": "12345678"}
RESET_BODY = {"token": TOKEN, "new_password": "12345678"}

# (method, path, json body or None, needs a signed-in person)
CONTRACT: list[tuple[str, str, dict | None, bool]] = [
    ("POST", "/api/v1/auth/sign-up", SIGN_UP_BODY, False),
    ("POST", "/api/v1/auth/sign-in", {"email": "sara@example.com", "password": "x"}, False),
    ("POST", "/api/v1/auth/password-reset/request", {"email": "sara@example.com"}, False),
    ("GET", f"/api/v1/auth/password-reset/status?token={TOKEN}", None, False),
    ("POST", "/api/v1/auth/password-reset/complete", RESET_BODY, False),
    ("GET", "/api/v1/teams", None, True),
    ("POST", "/api/v1/teams", {"name": "Studio 4", "purpose": "student_project"}, True),
    ("POST", "/api/v1/teams/join", {"invite_code": "QX4 7MP"}, True),
    ("GET", f"/api/v1/teams/{ID}", None, True),
    ("PATCH", f"/api/v1/teams/{ID}", {"name": "Studio 5", "purpose": "other"}, True),
    ("GET", f"/api/v1/teams/{ID}/invite", None, True),
    ("GET", f"/api/v1/teams/{ID}/members", None, True),
    ("PATCH", f"/api/v1/teams/{ID}/members/{OTHER_ID}/role", {"role": "manager"}, True),
    ("DELETE", f"/api/v1/teams/{ID}/members/{OTHER_ID}", None, True),
    ("GET", f"/api/v1/teams/{ID}/tasks", None, True),
    ("POST", f"/api/v1/teams/{ID}/tasks", TASK_BODY, True),
    ("GET", f"/api/v1/tasks/{ID}", None, True),
    ("GET", f"/api/v1/tasks/{ID}/comments", None, True),
    ("POST", f"/api/v1/tasks/{ID}/comments", {"body": "Looks good"}, True),
    ("PATCH", f"/api/v1/comments/{ID}", {"body": "Updated"}, True),
    ("DELETE", f"/api/v1/comments/{ID}", None, True),
    ("GET", f"/api/v1/tasks/{ID}/attachments", None, True),
    ("POST", f"/api/v1/tasks/{ID}/attachments", {"__file_upload__": True}, True),
    ("GET", f"/api/v1/attachments/{ID}/download", None, True),
    ("DELETE", f"/api/v1/attachments/{ID}", None, True),
    ("PUT", f"/api/v1/tasks/{ID}", TASK_BODY, True),
    ("DELETE", f"/api/v1/tasks/{ID}", None, True),
    ("GET", "/api/v1/notifications", None, True),
    ("POST", "/api/v1/notifications/read-all", None, True),
    ("POST", f"/api/v1/notifications/{ID}/read", None, True),
]


def _registered() -> set[tuple[str, str]]:
    found = set()
    for route in app.routes:
        for method in getattr(route, "methods", None) or ():
            if method not in {"HEAD", "OPTIONS"}:
                found.add((method, route.path))
    return found


def _template(path: str) -> str:
    """`/api/v1/teams/<uuid>/members/<uuid>/role` -> `/api/v1/teams/{team_id}/...` shape check."""
    parts = []
    for part in path.split("?")[0].split("/"):
        try:
            uuid.UUID(part)
            parts.append("{id}")
        except ValueError:
            parts.append(part)
    return "/".join(parts)


def _registered_shapes() -> set[tuple[str, str]]:
    shapes = set()
    for method, path in _registered():
        shapes.add((method, "/".join("{id}" if p.startswith("{") else p for p in path.split("/"))))
    return shapes


@pytest.mark.parametrize(("method", "path", "body", "needs_user"), CONTRACT)
def test_contract_endpoint_is_registered(method, path, body, needs_user):
    assert (method, _template(path)) in _registered_shapes()


@pytest.mark.parametrize(("method", "path", "body", "needs_user"), CONTRACT)
async def test_contract_endpoint_accepts_the_documented_request(
    client: httpx.AsyncClient, session, method, path, body, needs_user
):
    headers = auth(await make_user(session)) if needs_user else {}
    if body == {"__file_upload__": True}:
        response = await client.request(
            method, path, files={"file": ("contract.txt", b"contract", "text/plain")}, headers=headers
        )
    else:
        response = await client.request(method, path, json=body, headers=headers)
    # 405: wrong method for the path. 422: the documented request was rejected.
    assert response.status_code not in (405, 422), response.text


async def test_unwritten_endpoint_answers_501_not_500():
    """The handler that turns `raise NotImplementedError` into a 501 with the usual body."""
    mini = FastAPI()
    register_error_handlers(mini)

    @mini.get("/stub")
    async def stub() -> None:
        raise NotImplementedError

    transport = httpx.ASGITransport(app=mini)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as c:
        response = await c.get("/stub")
    assert response.status_code == 501
    assert response.json()["code"] == "NOT_IMPLEMENTED"


@pytest.mark.parametrize("name", repositories.__all__)
def test_repository_is_a_singleton_with_a_database_implementation(name):
    abstract = getattr(repositories, name)
    first = abstract.get_instance()
    assert first is abstract.get_instance()
    assert isinstance(first, abstract)
    assert type(first) is not abstract  # every abstract method is implemented


def test_set_instance_swaps_the_repository_and_restores_it():
    abstract = repositories.AbstractUserRepo
    fake = object()
    abstract.set_instance(fake)  # type: ignore[arg-type]
    try:
        assert abstract.get_instance() is fake
    finally:
        abstract.set_instance(None)
    assert abstract.get_instance() is not fake


def _table_classes():
    for info in pkgutil.iter_modules(tables_package.__path__):
        module = __import__(f"{tables_package.__name__}.{info.name}", fromlist=["x"])
        for value in vars(module).values():
            if (
                isinstance(value, type)
                and issubclass(value, DBBaseTable)
                and value is not DBBaseTable
                and value.__module__ == module.__name__
            ):
                yield value


def test_every_table_is_a_singleton_with_a_model():
    classes = list(_table_classes())
    assert len(classes) == 13
    for table in classes:
        assert table.get_instance() is table.get_instance()
        assert table.model.__tablename__
