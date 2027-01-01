from __future__ import annotations

import pytest

from app.core.config import settings
from app.services.object_storage import ObjectStorage, set_object_storage
from tests.factories import auth, make_task, make_team, make_user


class FakeObjectStorage(ObjectStorage):
    def __init__(self) -> None:
        self.objects: dict[str, tuple[bytes, str]] = {}
        self.deleted: list[str] = []

    async def upload(self, key: str, content: bytes, content_type: str) -> None:
        self.objects[key] = (content, content_type)

    async def delete(self, key: str) -> None:
        self.deleted.append(key)
        self.objects.pop(key, None)

    async def download_url(self, key: str, filename: str, expires_in: int) -> str:
        assert key in self.objects
        return f"https://storage.example.test/{key}?expires={expires_in}"


async def _fixture(session):
    sara = await make_user(session, "Sara")
    lina = await make_user(session, "Lina")
    omar = await make_user(session, "Omar")
    outsider = await make_user(session, "Yacine")
    team = await make_team(session, [(sara, "admin"), (lina, "manager"), (omar, "member")])
    task = await make_task(session, team, omar, title="Prepare demo")
    return task, sara, lina, omar, outsider


@pytest.fixture
def storage():
    provider = FakeObjectStorage()
    set_object_storage(provider)
    yield provider
    set_object_storage(None)


async def test_upload_list_download_and_delete_attachment(client, session, storage):
    task, sara, _lina, _omar, _outsider = await _fixture(session)
    response = await client.post(
        f"/api/v1/tasks/{task.id}/attachments",
        files={"file": ("brief.txt", b"hello tandem", "text/plain")},
        headers=auth(sara),
    )
    assert response.status_code == 201, response.text
    item = response.json()
    assert item["filename"] == "brief.txt"
    assert item["size_bytes"] == len(b"hello tandem")
    assert item["uploaded_by_name"] == "Sara"
    assert len(storage.objects) == 1

    listed = await client.get(f"/api/v1/tasks/{task.id}/attachments", headers=auth(sara))
    assert listed.status_code == 200
    assert len(listed.json()) == 1

    download = await client.get(
        f"/api/v1/attachments/{item['id']}/download", headers=auth(sara)
    )
    assert download.status_code == 200
    assert download.json()["download_url"].startswith("https://storage.example.test/")

    removed = await client.delete(
        f"/api/v1/attachments/{item['id']}", headers=auth(sara)
    )
    assert removed.status_code == 204
    assert storage.deleted
    assert (
        await client.get(f"/api/v1/tasks/{task.id}/attachments", headers=auth(sara))
    ).json() == []
    # Soft-deleted metadata is no longer available to request a download URL.
    assert (
        await client.get(f"/api/v1/attachments/{item['id']}/download", headers=auth(sara))
    ).status_code == 404


async def test_attachment_permissions_and_team_isolation(client, session, storage):
    task, sara, _lina, omar, outsider = await _fixture(session)
    uploaded = await client.post(
        f"/api/v1/tasks/{task.id}/attachments",
        files={"file": ("notes.txt", b"private", "text/plain")},
        headers=auth(sara),
    )
    attachment_id = uploaded.json()["id"]

    outside = await client.get(
        f"/api/v1/tasks/{task.id}/attachments", headers=auth(outsider)
    )
    assert outside.status_code == 404

    member_cannot_delete_other_upload = await client.delete(
        f"/api/v1/attachments/{attachment_id}", headers=auth(omar)
    )
    assert member_cannot_delete_other_upload.status_code == 403

    member_cannot_get_download_as_outsider = await client.get(
        f"/api/v1/attachments/{attachment_id}/download", headers=auth(outsider)
    )
    assert member_cannot_get_download_as_outsider.status_code == 404


async def test_attachment_rejects_empty_and_oversized_files(client, session, storage, monkeypatch):
    task, sara, _lina, _omar, _outsider = await _fixture(session)

    empty = await client.post(
        f"/api/v1/tasks/{task.id}/attachments",
        files={"file": ("empty.txt", b"", "text/plain")},
        headers=auth(sara),
    )
    assert empty.status_code == 422

    monkeypatch.setattr(settings, "attachment_max_bytes", 4)
    oversized = await client.post(
        f"/api/v1/tasks/{task.id}/attachments",
        files={"file": ("big.txt", b"12345", "text/plain")},
        headers=auth(sara),
    )
    assert oversized.status_code == 413
    assert oversized.json()["code"] == "FILE_TOO_LARGE"
    assert storage.objects == {}
