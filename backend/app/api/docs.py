"""Documents the error answers of an endpoint in the OpenAPI page (`/docs`)."""

from typing import Any

from app.core.errors import ErrorCode
from app.schemas.errors import ErrorOut


def errors(*pairs: tuple[int, ErrorCode]) -> dict[int | str, dict[str, Any]]:
    """`responses=errors((404, ErrorCode.NOT_FOUND), (409, ErrorCode.LAST_ADMIN))`.

    Several codes on one status are written as several pairs.
    """
    out: dict[int | str, dict[str, Any]] = {}
    for status, code in pairs:
        entry = out.setdefault(status, {"model": ErrorOut, "description": ""})
        entry["description"] = (entry["description"] + " / " + code.value).strip(" /")
    return out
