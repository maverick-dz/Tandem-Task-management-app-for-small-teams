from urllib.parse import parse_qs, urlsplit

from app.core.config import settings
from app.services.object_storage import NeonObjectStorage


def _configure_storage(monkeypatch):
    monkeypatch.setattr(
        settings,
        "object_storage_endpoint_url",
        "https://br-test.storage.c-2.us-east-2.aws.neon.tech",
    )
    monkeypatch.setattr(settings, "object_storage_region", "us-east-2")
    monkeypatch.setattr(settings, "object_storage_access_key_id", "test-access-key")
    monkeypatch.setattr(settings, "object_storage_secret_access_key", "test-secret-key")
    monkeypatch.setattr(settings, "object_storage_bucket", "tandem-attachments")


def test_object_url_uses_path_style_and_keeps_filename_out_of_storage_key(monkeypatch):
    _configure_storage(monkeypatch)
    storage = NeonObjectStorage()

    url, host, region = storage._object_url("tasks/task-1/attachments/file-1")

    assert url == (
        "https://br-test.storage.c-2.us-east-2.aws.neon.tech/"
        "tandem-attachments/tasks/task-1/attachments/file-1"
    )
    assert host == "br-test.storage.c-2.us-east-2.aws.neon.tech"
    assert region == "us-east-2"


def test_upload_headers_are_signed_with_sigv4(monkeypatch):
    _configure_storage(monkeypatch)
    storage = NeonObjectStorage()
    url, host, region = storage._object_url("tasks/task-1/attachments/file-1")

    headers = storage._authorization_headers(
        method="PUT",
        url=url,
        host=host,
        region=region,
        content=b"test file",
        content_type="text/plain",
    )

    assert headers["Authorization"].startswith("AWS4-HMAC-SHA256 Credential=test-access-key/")
    assert (
        "SignedHeaders=content-type;host;x-amz-content-sha256;x-amz-date"
        in headers["Authorization"]
    )
    assert len(headers["Authorization"].rsplit("Signature=", maxsplit=1)[1]) == 64


def test_download_url_is_short_lived_and_signed(monkeypatch):
    _configure_storage(monkeypatch)
    storage = NeonObjectStorage()

    url = storage._presigned_get(
        "tasks/task-1/attachments/file-1", "final report.pdf", expires_in=300
    )
    parsed = urlsplit(url)
    query = parse_qs(parsed.query)

    assert "/tandem-attachments/tasks/task-1/attachments/file-1" in parsed.path
    assert query["X-Amz-Algorithm"] == ["AWS4-HMAC-SHA256"]
    assert query["X-Amz-Expires"] == ["300"]
    assert query["X-Amz-Signature"] and len(query["X-Amz-Signature"][0]) == 64
    assert "final%20report.pdf" in query["response-content-disposition"][0]


def test_upload_signature_matches_s3_sigv4_vector(monkeypatch):
    from datetime import UTC, datetime

    import app.services.object_storage as storage_module

    _configure_storage(monkeypatch)
    fixed = datetime(2027, 1, 1, 12, 0, 0, tzinfo=UTC)

    class FixedDateTime:
        @staticmethod
        def now(_tz=None):
            return fixed

    monkeypatch.setattr(storage_module, "datetime", FixedDateTime)
    storage = NeonObjectStorage()
    url, host, region = storage._object_url("tasks/task-1/attachments/file-1")
    headers = storage._authorization_headers(
        method="PUT",
        url=url,
        host=host,
        region=region,
        content=b"test file",
        content_type="text/plain",
    )

    assert headers["Authorization"].endswith(
        "Signature=f7d84acc3d505d1bd0801fc17ff1713b8fa54f40b31a3860dac81190d0bddde2"
    )


def test_presigned_download_signature_matches_s3_sigv4_vector(monkeypatch):
    from datetime import UTC, datetime

    import app.services.object_storage as storage_module

    _configure_storage(monkeypatch)
    fixed = datetime(2027, 1, 1, 12, 0, 0, tzinfo=UTC)

    class FixedDateTime:
        @staticmethod
        def now(_tz=None):
            return fixed

    monkeypatch.setattr(storage_module, "datetime", FixedDateTime)
    storage = NeonObjectStorage()
    url = storage._presigned_get(
        "tasks/task-1/attachments/file-1", "final report.pdf", expires_in=300
    )

    assert parse_qs(urlsplit(url).query)["X-Amz-Signature"] == [
        "a0a8f2ca2a0c352d622059a8e4fc061db010bbb6a2a8f1282523334c674f99fc"
    ]
