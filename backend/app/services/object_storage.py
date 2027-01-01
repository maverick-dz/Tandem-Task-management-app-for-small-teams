"""Private Neon Object Storage adapter using its S3-compatible HTTP API.

The project already depends on httpx, so this module signs S3 requests with AWS SigV4
without adding another runtime dependency. Neon Object Storage requires path-style URLs
and SigV4.
"""

import hashlib
import hmac
from abc import ABC, abstractmethod
from datetime import UTC, datetime
from urllib.parse import quote, urlencode, urlsplit

import httpx

from app.core.config import settings


class ObjectStorageError(RuntimeError):
    """The object-storage provider could not complete an operation."""


class ObjectStorageNotConfigured(ObjectStorageError):
    """Neon Object Storage credentials or bucket are missing."""


class ObjectStorage(ABC):
    @abstractmethod
    async def upload(self, key: str, content: bytes, content_type: str) -> None:
        raise NotImplementedError

    @abstractmethod
    async def delete(self, key: str) -> None:
        raise NotImplementedError

    @abstractmethod
    async def download_url(self, key: str, filename: str, expires_in: int) -> str:
        raise NotImplementedError


def _hmac(key: bytes, value: str) -> bytes:
    return hmac.new(key, value.encode("utf-8"), hashlib.sha256).digest()


def _signing_key(secret: str, date_stamp: str, region: str) -> bytes:
    date_key = _hmac(("AWS4" + secret).encode("utf-8"), date_stamp)
    region_key = hmac.new(date_key, region.encode("utf-8"), hashlib.sha256).digest()
    service_key = hmac.new(region_key, b"s3", hashlib.sha256).digest()
    return hmac.new(service_key, b"aws4_request", hashlib.sha256).digest()


def _sha256(content: bytes) -> str:
    return hashlib.sha256(content).hexdigest()


class NeonObjectStorage(ObjectStorage):
    """Neon Object Storage adapter using AWS Signature Version 4."""

    def _configuration(self) -> tuple[str, str, str, str, str]:
        values = (
            settings.object_storage_endpoint_url,
            settings.object_storage_region,
            settings.object_storage_access_key_id,
            settings.object_storage_secret_access_key,
            settings.object_storage_bucket,
        )
        if not all(values):
            raise ObjectStorageNotConfigured(
                "Configure Neon Object Storage endpoint, region, credentials and bucket."
            )
        return values  # type: ignore[return-value]

    def _object_url(self, key: str) -> tuple[str, str, str]:
        endpoint, region, access_key, secret_key, bucket = self._configuration()
        parsed = urlsplit(endpoint)
        if parsed.scheme != "https" or not parsed.netloc:
            raise ObjectStorageNotConfigured("The Neon Object Storage endpoint must use HTTPS.")
        path = f"{parsed.path.rstrip('/')}/{bucket}/{key.lstrip('/')}"
        canonical_uri = quote(path, safe="/-_.~")
        url = f"{parsed.scheme}://{parsed.netloc}{canonical_uri}"
        return url, parsed.netloc, region

    def _authorization_headers(
        self, *, method: str, url: str, host: str, region: str, content: bytes, content_type: str
    ) -> dict[str, str]:
        _, _, access_key, secret_key, _ = self._configuration()
        now = datetime.now(UTC)
        amz_date = now.strftime("%Y%m%dT%H%M%SZ")
        date_stamp = now.strftime("%Y%m%d")
        payload_hash = _sha256(content)
        canonical_headers = (
            f"content-type:{content_type.strip()}\n"
            f"host:{host}\n"
            f"x-amz-content-sha256:{payload_hash}\n"
            f"x-amz-date:{amz_date}\n"
        )
        signed_headers = "content-type;host;x-amz-content-sha256;x-amz-date"
        canonical_uri = urlsplit(url).path
        canonical_request = "\n".join(
            (method, canonical_uri, "", canonical_headers, signed_headers, payload_hash)
        )
        scope = f"{date_stamp}/{region}/s3/aws4_request"
        string_to_sign = "\n".join(
            (
                "AWS4-HMAC-SHA256",
                amz_date,
                scope,
                _sha256(canonical_request.encode("utf-8")),
            )
        )
        signature = hmac.new(
            _signing_key(secret_key, date_stamp, region),
            string_to_sign.encode("utf-8"),
            hashlib.sha256,
        ).hexdigest()
        return {
            "Content-Type": content_type,
            "x-amz-content-sha256": payload_hash,
            "x-amz-date": amz_date,
            "Authorization": (
                f"AWS4-HMAC-SHA256 Credential={access_key}/{scope}, "
                f"SignedHeaders={signed_headers}, Signature={signature}"
            ),
        }

    def _presigned_get(self, key: str, filename: str, expires_in: int) -> str:
        _, _, access_key, secret_key, _ = self._configuration()
        url, host, region = self._object_url(key)
        now = datetime.now(UTC)
        amz_date = now.strftime("%Y%m%dT%H%M%SZ")
        date_stamp = now.strftime("%Y%m%d")
        scope = f"{date_stamp}/{region}/s3/aws4_request"
        safe_filename = filename.replace("\r", "").replace("\n", "")
        disposition = f"attachment; filename*=UTF-8''{quote(safe_filename, safe='')}"
        query = {
            "X-Amz-Algorithm": "AWS4-HMAC-SHA256",
            "X-Amz-Credential": f"{access_key}/{scope}",
            "X-Amz-Date": amz_date,
            "X-Amz-Expires": str(expires_in),
            "X-Amz-SignedHeaders": "host",
            "response-content-disposition": disposition,
            "response-content-type": "application/octet-stream",
        }
        canonical_query = urlencode(sorted(query.items()), quote_via=quote, safe="-_.~")
        canonical_request = "\n".join(
            (
                "GET",
                urlsplit(url).path,
                canonical_query,
                f"host:{host}\n",
                "host",
                "UNSIGNED-PAYLOAD",
            )
        )
        string_to_sign = "\n".join(
            (
                "AWS4-HMAC-SHA256",
                amz_date,
                scope,
                _sha256(canonical_request.encode("utf-8")),
            )
        )
        signature = hmac.new(
            _signing_key(secret_key, date_stamp, region),
            string_to_sign.encode("utf-8"),
            hashlib.sha256,
        ).hexdigest()
        return f"{url}?{canonical_query}&X-Amz-Signature={signature}"

    async def upload(self, key: str, content: bytes, content_type: str) -> None:
        url, host, region = self._object_url(key)
        headers = self._authorization_headers(
            method="PUT",
            url=url,
            host=host,
            region=region,
            content=content,
            content_type=content_type,
        )
        try:
            async with httpx.AsyncClient(timeout=45.0) as client:
                response = await client.put(url, content=content, headers=headers)
                response.raise_for_status()
        except httpx.HTTPError as exc:
            raise ObjectStorageError("Could not upload the file to Neon Object Storage.") from exc

    async def delete(self, key: str) -> None:
        url, host, region = self._object_url(key)
        headers = self._authorization_headers(
            method="DELETE",
            url=url,
            host=host,
            region=region,
            content=b"",
            content_type="application/octet-stream",
        )
        try:
            async with httpx.AsyncClient(timeout=30.0) as client:
                response = await client.delete(url, headers=headers)
                response.raise_for_status()
        except httpx.HTTPError as exc:
            raise ObjectStorageError("Could not delete the file from Neon Object Storage.") from exc

    async def download_url(self, key: str, filename: str, expires_in: int) -> str:
        try:
            return self._presigned_get(key, filename, expires_in)
        except ObjectStorageError:
            raise
        except Exception as exc:  # noqa: BLE001 - URL signing can fail on bad config
            raise ObjectStorageError("Could not create a download link.") from exc


_provider: ObjectStorage | None = None
_default_provider = NeonObjectStorage()


def get_object_storage() -> ObjectStorage:
    return _provider or _default_provider


def set_object_storage(provider: ObjectStorage | None) -> None:
    """Swap storage in tests. Passing None restores Neon Object Storage."""
    global _provider
    _provider = provider
