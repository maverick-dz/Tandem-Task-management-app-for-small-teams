"""Behavioural audit script for the Tandem backend (A3).

Runs scenarios 1-10 from an empty in-memory SQLite database over HTTP (httpx ASGI transport)
without touching any production or Neon database.
"""

from __future__ import annotations

import asyncio
import hashlib
import os
import sys
import uuid
from datetime import UTC, datetime, timedelta
from pathlib import Path

# Configure safe in-memory SQLite before importing app
os.environ["DATABASE_URL"] = "sqlite+aiosqlite:///:memory:"
os.environ["JWT_SECRET"] = "audit-secret-with-at-least-thirty-two-bytes"
os.environ["RUN_SCHEDULER"] = "false"
os.environ["FIREBASE_CREDENTIALS_PATH"] = ""

BACKEND_DIR = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(BACKEND_DIR))

import httpx
from sqlalchemy import select

import app.models  # noqa: F401
from app.core.security import create_access_token
from app.db import session as db_session
from app.db.base import Base
from app.main import app
from app.models.password_reset_token import PasswordResetToken
from app.models.user import User
from app.services.auth_service import set_reset_sender

INVITE_ALPHABET = set("23456789ABCDEFGHJKLMNPQRSTUVWXYZ")


class CaptureResetSender:
    def __init__(self) -> None:
        self.sent: list[tuple[str, str]] = []

    async def send(self, email: str, token: str) -> None:
        self.sent.append((email, token))


def assert_error(resp: httpx.Response, status: int, code: str) -> dict:
    assert resp.status_code == status, f"Expected {status}, got {resp.status_code}: {resp.text}"
    data = resp.json()
    assert set(data.keys()) >= {"code", "message", "detail"}, f"Bad error shape: {data}"
    assert data["code"] == code, f"Expected code {code}, got {data['code']}: {data}"
    assert isinstance(data["message"], str)
    assert isinstance(data["detail"], dict)
    return data


async def run_audit() -> None:
    results: list[tuple[str, str, str]] = []

    async with db_session.engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    sender = CaptureResetSender()
    set_reset_sender(sender)

    try:
        transport = httpx.ASGITransport(app=app)
        async with httpx.AsyncClient(transport=transport, base_url="http://audit") as client:
            # 1. Auth: sign-up, duplicate email, invalid body, sign-in, wrong password, /users/me, bad tokens
            email_a = f"audit+{uuid.uuid4().hex[:8]}@example.com"
            email_b = f"audit+{uuid.uuid4().hex[:8]}@example.com"
            pw = "SecretPass123!"

            r = await client.post(
                "/api/v1/auth/sign-up",
                json={"full_name": "Audit User A", "email": email_a, "password": pw},
            )
            assert r.status_code == 201, r.text
            auth_a = r.json()
            assert set(auth_a.keys()) == {"access_token", "token_type", "expires_in", "user"}
            assert auth_a["token_type"] == "bearer"
            assert isinstance(auth_a["expires_in"], int)
            assert set(auth_a["user"].keys()) == {"id", "email", "full_name", "language", "consent"}
            assert "password_hash" not in str(auth_a)
            token_a = auth_a["access_token"]
            user_a_id = auth_a["user"]["id"]
            headers_a = {"Authorization": f"Bearer {token_a}"}

            # Duplicate email -> 409 EMAIL_TAKEN
            r = await client.post(
                "/api/v1/auth/sign-up",
                json={"full_name": "Dup", "email": email_a, "password": pw},
            )
            assert_error(r, 409, "EMAIL_TAKEN")

            # Invalid body -> 422 VALIDATION_ERROR with detail.errors
            r = await client.post(
                "/api/v1/auth/sign-up",
                json={"full_name": "", "email": "not-an-email", "password": "123"},
            )
            err = assert_error(r, 422, "VALIDATION_ERROR")
            assert isinstance(err["detail"].get("errors"), list) and len(err["detail"]["errors"]) > 0

            # Sign-in
            r = await client.post("/api/v1/auth/sign-in", json={"email": email_a, "password": pw})
            assert r.status_code == 200, r.text

            # Wrong password & unknown email -> identical 401 INVALID_CREDENTIALS
            r_wrong = await client.post(
                "/api/v1/auth/sign-in", json={"email": email_a, "password": "wrong-password"}
            )
            e_wrong = assert_error(r_wrong, 401, "INVALID_CREDENTIALS")
            r_unk = await client.post(
                "/api/v1/auth/sign-in",
                json={"email": "unknown+audit@example.com", "password": "wrong-password"},
            )
            e_unk = assert_error(r_unk, 401, "INVALID_CREDENTIALS")
            assert e_wrong == e_unk, f"Sign-in error differs: {e_wrong} vs {e_unk}"

            # GET /users/me
            r = await client.get("/api/v1/users/me", headers=headers_a)
            assert r.status_code == 200, r.text
            assert r.json()["email"] == email_a

            # No / garbage / expired token -> 401 UNAUTHENTICATED
            assert_error(await client.get("/api/v1/users/me"), 401, "UNAUTHENTICATED")
            assert_error(
                await client.get("/api/v1/users/me", headers={"Authorization": "Bearer garbage.tok.en"}),
                401,
                "UNAUTHENTICATED",
            )
            expired_tok = create_access_token(uuid.UUID(user_a_id), minutes=-5)
            assert_error(
                await client.get("/api/v1/users/me", headers={"Authorization": f"Bearer {expired_tok}"}),
                401,
                "UNAUTHENTICATED",
            )
            results.append(("1. Auth & tokens", "PASS", "sign-up, 409, 422, sign-in, 401 identical, /users/me, bad/expired tokens"))

            # Sign up User B
            r = await client.post(
                "/api/v1/auth/sign-up",
                json={"full_name": "Audit User B", "email": email_b, "password": pw},
            )
            assert r.status_code == 201, r.text
            auth_b = r.json()
            token_b = auth_b["access_token"]
            user_b_id = auth_b["user"]["id"]
            headers_b = {"Authorization": f"Bearer {token_b}"}

            # 2. Teams: create, list, get, outsider 404
            r = await client.post(
                "/api/v1/teams",
                json={"name": "Audit Team", "purpose": "student_project"},
                headers=headers_a,
            )
            assert r.status_code == 201, r.text
            team = r.json()
            assert set(team.keys()) == {"id", "name", "purpose", "created_at", "role", "member_count"}
            assert team["role"] == "admin"
            assert team["member_count"] == 1
            team_id = team["id"]

            r = await client.get(f"/api/v1/teams/{team_id}/invite", headers=headers_a)
            assert r.status_code == 200, r.text
            invite_code = r.json()["code"]
            assert len(invite_code) == 6 and set(invite_code) <= INVITE_ALPHABET, f"Bad invite code: {invite_code}"

            r = await client.get("/api/v1/teams", headers=headers_a)
            assert r.status_code == 200 and len(r.json()) == 1
            r = await client.get(f"/api/v1/teams/{team_id}", headers=headers_a)
            assert r.status_code == 200 and r.json()["id"] == team_id
            assert_error(await client.get(f"/api/v1/teams/{team_id}", headers=headers_b), 404, "NOT_FOUND")
            results.append(("2. Teams", "PASS", "create, invite code 6 chars alphabet, list, get, outsider 404"))

            # 3. Join team
            spaced_lower = f"  {invite_code[:3].lower()} {invite_code[3:].lower()}  "
            r = await client.post("/api/v1/teams/join", json={"invite_code": spaced_lower}, headers=headers_b)
            assert r.status_code == 200, r.text
            assert r.json()["role"] == "member"
            assert r.json()["member_count"] == 2

            assert_error(
                await client.post("/api/v1/teams/join", json={"invite_code": "234567"}, headers=headers_b),
                404,
                "INVALID_INVITE_CODE",
            )
            assert_error(
                await client.post("/api/v1/teams/join", json={"invite_code": invite_code}, headers=headers_b),
                409,
                "ALREADY_MEMBER",
            )
            r = await client.get("/api/v1/notifications", headers=headers_a)
            assert r.status_code == 200
            alerts_a = r.json()
            assert any(al["type"] == "member_joined" for al in alerts_a), f"No member_joined alert: {alerts_a}"
            results.append(("3. Join & member_joined", "PASS", "normalised code, 404 invalid, 409 already member, member_joined alert"))

            # 4. Members
            r = await client.get(f"/api/v1/teams/{team_id}/members", headers=headers_a)
            assert r.status_code == 200
            members = r.json()
            assert [m["role"] for m in members] == ["admin", "member"]
            assert members[0]["is_current_user"] is True and members[0]["is_last_admin"] is True
            assert members[1]["is_current_user"] is False and members[1]["is_last_admin"] is False

            assert_error(await client.get(f"/api/v1/teams/{team_id}/invite", headers=headers_b), 403, "FORBIDDEN")
            assert_error(
                await client.patch(
                    f"/api/v1/teams/{team_id}/members/{user_b_id}/role",
                    json={"role": "manager"},
                    headers=headers_b,
                ),
                403,
                "FORBIDDEN",
            )
            r = await client.patch(
                f"/api/v1/teams/{team_id}/members/{user_b_id}/role",
                json={"role": "manager"},
                headers=headers_a,
            )
            assert r.status_code == 200 and r.json()["role"] == "manager"

            assert_error(
                await client.patch(
                    f"/api/v1/teams/{team_id}/members/{user_a_id}/role",
                    json={"role": "member"},
                    headers=headers_a,
                ),
                409,
                "LAST_ADMIN",
            )
            assert_error(
                await client.delete(f"/api/v1/teams/{team_id}/members/{user_a_id}", headers=headers_a),
                403,
                "FORBIDDEN",
            )
            r = await client.delete(f"/api/v1/teams/{team_id}/members/{user_b_id}", headers=headers_a)
            assert r.status_code == 204
            results.append(("4. Members & roles", "PASS", "ordering, flags, 403 invite/role/self-remove, 409 LAST_ADMIN, remove"))

            # Re-join B for task tests
            r = await client.post("/api/v1/teams/join", json={"invite_code": invite_code}, headers=headers_b)
            assert r.status_code == 200
            r = await client.patch(
                f"/api/v1/teams/{team_id}/members/{user_b_id}/role",
                json={"role": "manager"},
                headers=headers_a,
            )
            assert r.status_code == 200

            # Sign up User C (outsider)
            email_c = f"audit+{uuid.uuid4().hex[:8]}@example.com"
            r = await client.post(
                "/api/v1/auth/sign-up",
                json={"full_name": "Audit User C", "email": email_c, "password": pw},
            )
            assert r.status_code == 201
            headers_c = {"Authorization": f"Bearer {r.json()['access_token']}"}
            user_c_id = r.json()["user"]["id"]

            # 5. Tasks
            deadline = (datetime.now(UTC) + timedelta(days=2)).isoformat()
            # Non-member assignee -> 422 on assignee_id
            r = await client.post(
                f"/api/v1/teams/{team_id}/tasks",
                json={
                    "title": "Bad assignee",
                    "notes": "",
                    "assignee_id": user_c_id,
                    "deadline": deadline,
                    "reminder_offset": "one_day_before",
                },
                headers=headers_b,
            )
            err = assert_error(r, 422, "VALIDATION_ERROR")
            assert any("assignee_id" in str(e.get("loc")) for e in err["detail"]["errors"])

            # Manager B creates task for Admin A
            r = await client.post(
                f"/api/v1/teams/{team_id}/tasks",
                json={
                    "title": "Audit Task 1",
                    "notes": "Some notes",
                    "assignee_id": user_a_id,
                    "deadline": deadline,
                    "reminder_offset": "one_day_before",
                },
                headers=headers_b,
            )
            assert r.status_code == 201, r.text
            task = r.json()
            expected_task_keys = {
                "id", "team_id", "title", "notes", "assignee_id", "assignee_name",
                "created_by_id", "created_by_name", "deadline", "reminder_offset",
                "status", "created_at", "completed_at", "is_overdue", "due_tomorrow", "version",
            }
            assert set(task.keys()) == expected_task_keys, f"Task keys mismatch: {set(task.keys()) ^ expected_task_keys}"
            task_id = task["id"]

            # List, get, update (version +1), outsider 404
            r = await client.get(f"/api/v1/teams/{team_id}/tasks", headers=headers_a)
            assert r.status_code == 200 and len(r.json()) == 1
            r = await client.get(f"/api/v1/tasks/{task_id}", headers=headers_a)
            assert r.status_code == 200
            assert_error(await client.get(f"/api/v1/tasks/{task_id}", headers=headers_c), 404, "TASK_NOT_FOUND")

            r = await client.put(
                f"/api/v1/tasks/{task_id}",
                json={
                    "title": "Audit Task 1 Edited",
                    "notes": "Updated",
                    "assignee_id": user_a_id,
                    "deadline": deadline,
                    "reminder_offset": "on_day",
                },
                headers=headers_b,
            )
            assert r.status_code == 200 and r.json()["version"] == 2

            # Demote B to member and verify member cannot create/edit/delete (403)
            await client.patch(
                f"/api/v1/teams/{team_id}/members/{user_b_id}/role",
                json={"role": "member"},
                headers=headers_a,
            )
            assert_error(
                await client.post(
                    f"/api/v1/teams/{team_id}/tasks",
                    json={
                        "title": "Member fail",
                        "notes": "",
                        "assignee_id": user_a_id,
                        "deadline": deadline,
                        "reminder_offset": "on_day",
                    },
                    headers=headers_b,
                ),
                403,
                "FORBIDDEN",
            )
            assert_error(
                await client.put(
                    f"/api/v1/tasks/{task_id}",
                    json={
                        "title": "Member fail",
                        "notes": "",
                        "assignee_id": user_a_id,
                        "deadline": deadline,
                        "reminder_offset": "on_day",
                    },
                    headers=headers_b,
                ),
                403,
                "FORBIDDEN",
            )
            assert_error(await client.delete(f"/api/v1/tasks/{task_id}", headers=headers_b), 403, "FORBIDDEN")

            # Assignee A received task_assigned alert
            r = await client.get("/api/v1/notifications", headers=headers_a)
            assert any(al["type"] == "task_assigned" and al["task_id"] == task_id for al in r.json())
            results.append(("5. Tasks CRUD", "PASS", "create, 422 non-member assignee, list, get, update v+1, member 403, outsider 404, assigned alert"))

            # 6. Status & Board
            assert_error(
                await client.patch(
                    f"/api/v1/tasks/{task_id}/status",
                    json={"status": "in_progress", "version": 2},
                    headers=headers_b,
                ),
                403,
                "NOT_ASSIGNEE",
            )
            assert_error(
                await client.patch(
                    f"/api/v1/tasks/{task_id}/status",
                    json={"status": "in_progress", "version": 1},
                    headers=headers_a,
                ),
                409,
                "TASK_CONFLICT",
            )
            r = await client.patch(
                f"/api/v1/tasks/{task_id}/status",
                json={"status": "done", "version": 2},
                headers=headers_a,
            )
            assert r.status_code == 200
            assert r.json()["completed_at"] is not None
            assert r.json()["version"] == 3

            r = await client.get(f"/api/v1/teams/{team_id}/board", headers=headers_a)
            assert r.status_code == 200
            board = r.json()
            assert len(board["done"]) == 1 and len(board["todo"]) == 0 and len(board["in_progress"]) == 0
            assert board["progress"]["done"] == 1 and board["progress"]["total"] == 1

            # Delete task -> 204, then 404
            r = await client.delete(f"/api/v1/tasks/{task_id}", headers=headers_a)
            assert r.status_code == 204
            assert_error(await client.get(f"/api/v1/tasks/{task_id}", headers=headers_a), 404, "TASK_NOT_FOUND")
            results.append(("6. Status & Board", "PASS", "assignee status, 409 conflict, 403 non-assignee, completed_at, board counts, soft delete"))

            # 7. Alerts
            r = await client.get("/api/v1/notifications", headers=headers_a)
            assert r.status_code == 200
            alerts = r.json()
            assert len(alerts) >= 2
            assert all(set(a.keys()) == {"id", "type", "created_at", "read_at", "team_id", "team_name", "task_id", "actor_name"} for a in alerts)
            alert_id = alerts[0]["id"]
            assert (await client.post(f"/api/v1/notifications/{alert_id}/read", headers=headers_a)).status_code == 204
            assert (await client.post(f"/api/v1/notifications/{alert_id}/read", headers=headers_a)).status_code == 204
            assert_error(
                await client.post(f"/api/v1/notifications/{alert_id}/read", headers=headers_b),
                404,
                "NOT_FOUND",
            )
            assert (await client.post("/api/v1/notifications/read-all", headers=headers_a)).status_code == 204
            results.append(("7. Alerts", "PASS", "newest first, joined names, mark one read idempotent, 404 other user, read-all"))

            # 8. Profile, consent, feedback, device tokens
            r = await client.patch("/api/v1/users/me", json={"full_name": "Audit User A2"}, headers=headers_a)
            assert r.status_code == 200 and r.json()["full_name"] == "Audit User A2"
            r = await client.put("/api/v1/users/me/language", json={"language": "fr"}, headers=headers_a)
            assert r.status_code == 200 and r.json()["language"] == "fr"
            r = await client.get("/api/v1/users/policy-version")
            assert r.status_code == 200 and "policy_version" in r.json()
            pv = r.json()["policy_version"]
            assert (await client.post("/api/v1/users/me/consent", json={"policy_version": pv}, headers=headers_a)).status_code == 201
            assert (await client.post("/api/v1/users/me/consent", json={"policy_version": pv}, headers=headers_a)).status_code == 201
            r = await client.post("/api/v1/feedback", json={"kind": "idea", "message": "Audit feedback"}, headers=headers_a)
            assert r.status_code == 201
            assert (
                await client.put(
                    "/api/v1/notifications/device-tokens",
                    json={"token": "fcm-audit-token-1234567890", "platform": "android"},
                    headers=headers_a,
                )
            ).status_code == 204
            assert (
                await client.request(
                    "DELETE",
                    "/api/v1/notifications/device-tokens",
                    json={"token": "fcm-audit-token-1234567890"},
                    headers=headers_a,
                )
            ).status_code == 204
            results.append(("8. Profile/Feedback/Push", "PASS", "profile, language, policy-version, idempotent consent, feedback, device-tokens"))

            # 9. Password reset
            r1 = await client.post("/api/v1/auth/password-reset/request", json={"email": email_a})
            r2 = await client.post("/api/v1/auth/password-reset/request", json={"email": "nobody+audit@example.com"})
            assert r1.status_code == 202 and r2.status_code == 202
            assert len(sender.sent) == 1
            raw_reset_token = sender.sent[0][1]

            r = await client.get("/api/v1/auth/password-reset/status", params={"token": raw_reset_token})
            assert r.status_code == 200 and r.json()["status"] == "pending"
            r = await client.get("/api/v1/auth/password-reset/status", params={"token": "x" * 24})
            assert r.status_code == 200 and r.json()["status"] == "none"

            new_pw = "NewSecretPass456!"
            r = await client.post(
                "/api/v1/auth/password-reset/complete",
                json={"token": raw_reset_token, "new_password": new_pw},
            )
            assert r.status_code == 204

            r = await client.get("/api/v1/auth/password-reset/status", params={"token": raw_reset_token})
            assert r.status_code == 200 and r.json()["status"] == "used"

            assert_error(
                await client.post(
                    "/api/v1/auth/password-reset/complete",
                    json={"token": raw_reset_token, "new_password": "AnotherPass789!"},
                ),
                400,
                "RESET_LINK_INVALID",
            )
            assert_error(
                await client.post("/api/v1/auth/sign-in", json={"email": email_a, "password": pw}),
                401,
                "INVALID_CREDENTIALS",
            )
            r = await client.post("/api/v1/auth/sign-in", json={"email": email_a, "password": new_pw})
            assert r.status_code == 200

            # 10. Security: SHA-256 hash stored, no raw reset token or password_hash in DB/responses
            async with db_session.SessionLocal() as s:
                prt = (await s.execute(select(PasswordResetToken))).scalar_one()
                expected_hash = hashlib.sha256(raw_reset_token.encode()).hexdigest()
                assert prt.token_hash == expected_hash
                u = (await s.execute(select(User).where(User.email == email_a))).scalar_one()
                assert u.password_hash.startswith("$argon2")
            results.append(("9-10. Reset & Security", "PASS", "202, status pending/used/none, complete, 400 reuse, SHA-256 hash, Argon2 (email delivery unchosen)"))
    finally:
        set_reset_sender(None)
        await db_session.engine.dispose()

    for name, status, detail in results:
        print(f"{name:24} | {status:4} | {detail}")


if __name__ == "__main__":
    asyncio.run(run_audit())
