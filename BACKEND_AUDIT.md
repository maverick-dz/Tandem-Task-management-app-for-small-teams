# Backend Completeness Audit

**Date:** 2026-12-09  
**Target:** `backend/` (`app.main:app`, `docs/CONTRACT.md`)  
**Overall Verdict:** **PARTIAL**

All 34 contract endpoints (+ `/health`) are implemented and pass behavioural HTTP tests against an in-memory SQLite database (`tools/audit_backend.py`). However:
1. **Live Neon schema check:** **NOT RUN** — `backend/.env` contains a placeholder `DATABASE_URL` (`ep-xxxx-pooler.REGION.aws.neon.tech/neondb`), so no live Neon database is reachable.
2. **Password reset email delivery:** **NOT RUN / UNPROVEN** — `auth_service.py` notes that no email provider is chosen yet (`get_reset_sender()`). The HTTP endpoints (`/request`, `/status`, `/complete`) pass when tested with an in-process `CaptureResetSender`, so in PART B password reset remains on the mock/unlinked for email delivery.
3. **Static checks:** `ruff check .` reports 17 lint errors (import sorting / unused imports), `tests/test_contract.py::test_contract_endpoint_is_registered` fails (22/58) on FastAPI 0.162.0 (`_IncludedRouter` in `app.routes`), and 4 DB repository classes (`FeedbackDBRepo`, `SyncOperationDBRepo`, `DeviceTokenDBRepo`, `ConsentDBRepo`) still raise `NotImplementedError` because their services query `AsyncSession` directly.

---

## A1. Static Checks Summary

| Check | Command | Result | Notes |
|---|---|---|---|
| Dependencies | `uv sync --extra dev` | PASS | Installed runtime + dev extras (`pytest`, `httpx`, `ruff`, `aiosqlite`). |
| Linter | `uv run ruff check .` | FAIL (17 errors) | Import sorting (`I001`) and unused imports (`F401`). |
| Test suite | `uv run pytest -q` | 140 passed, 22 failed | All 22 failures are `test_contract_endpoint_is_registered` due to FastAPI 0.162.0 `_IncludedRouter`. |
| Stubs / `501` | `grep -rnE "NotImplementedError\|TODO\|501" backend/app/` | PARTIAL | No endpoint returns 501; 4 unused DB repos (`feedback`, `sync_operation`, `device_token`, `consent`) and their `tables/*` still raise `NotImplementedError`. |
| OpenAPI routes | `app.openapi()["paths"]` vs `docs/CONTRACT.md` | PASS | All 34 contract endpoints + `GET /health` match method, path, status codes, and auth. |
| Repo singletons | `Abstract<X>Repo.get_instance()` | PASS | All 11 singletons return `<X>DBRepo`. |

---

## A2. Schema Check (SQLAlchemy Models vs Live Neon)

- **Live Neon comparison:** **NOT RUN** (no reachable Neon DB; `.env` has placeholder URL).
- **Model inspection (`backend/app/models/`):**
  - `tasks` uses `task_assignees` table (not `tasks.owner_id`) and `reminder_offset` (not `reminder`).
  - `notifications` uses `type` + `payload` JSON (`team_id`, `task_id`, `actor_id` optional).
  - `device_tokens` table (not `devices.push_token`).
  - `consents` table (not `user_consents`).
  - `sync_operations` table (not `sync_mutations`).
  - `users.language` is `String(2)` with `Language` enum (`ar`, `fr`, `en` — no `device` value).
  - `TeamPurpose` enum: `student_project`, `small_business`, `volunteer_group`, `other`.
  - `NotificationKind` (DB): `assigned`, `due_soon`, `overdue`, `task_done`, `member_joined`, `weekly_summary`; `NotificationType` (API): `task_assigned`, `task_reminder`, `task_overdue`, `task_completed`, `member_joined`, `weekly_summary`.
  - `sessions` table: does not exist; JWT access tokens are stateless (`app/core/security.py`).

## A2. Schema compatibility (Postgres)

- **Target:** `ep-wispy-cloud-bakcl866-pooler.c-8.eu-central-1.aws.neon.tech` (Neon pooler endpoint, `neondb`)
- **Date:** 2026-12-09
- **Server version:** NOT RUN
- **Safety check:** Stopped before running any query per Safety Rule 1 — `DATABASE_URL` in `backend/.env` points to `ep-wispy-cloud-bakcl866-pooler.c-8.eu-central-1.aws.neon.tech` (`neondb`), which is neither a local Postgres nor identifiable as a Neon *test branch* (and uses the `-pooler` host).
- **Step 1 (Connectivity):** NOT RUN (stopped by Safety Rule 1).
- **Step 2 (Schema comparison):** NOT RUN (stopped by Safety Rule 1).
- **Step 3 (Query-level check):** NOT RUN (stopped by Safety Rule 1).
- **Step 4 (Behaviour tests on Postgres):** NOT RUN (stopped by Safety Rule 1).

SCHEMA VERDICT: NOT RUN

---

## A3. Endpoint Audit Table (via `backend/tools/audit_backend.py`)

Command: `cd backend && .venv/bin/python tools/audit_backend.py` (in-memory SQLite + `httpx.ASGITransport(app=app)`).

### 1. Auth
| Method | Path | Status | Evidence |
|---|---|---|---|
| POST | `/api/v1/auth/sign-up` | PASS | 201 `AuthOut`, 409 `EMAIL_TAKEN`, 422 `VALIDATION_ERROR` with `detail.errors` |
| POST | `/api/v1/auth/sign-in` | PASS | 200 `AuthOut`, 401 `INVALID_CREDENTIALS` (identical for wrong pw & unknown email) |
| POST | `/api/v1/auth/password-reset/request` | PARTIAL | 202 for known/unknown email; email delivery provider not configured |
| GET | `/api/v1/auth/password-reset/status` | PASS | 200 `pending` / `used` / `none` (tested with captured token) |
| POST | `/api/v1/auth/password-reset/complete` | PASS | 204 sets Argon2 hash, 400 `RESET_LINK_INVALID` on reuse, old pw rejected |

### 2. Teams & Members
| Method | Path | Status | Evidence |
|---|---|---|---|
| GET | `/api/v1/teams` | PASS | 200 list of `TeamWithRoleOut` |
| POST | `/api/v1/teams` | PASS | 201 `TeamWithRoleOut` (`role=admin`, `member_count=1`) |
| POST | `/api/v1/teams/join` | PASS | 200 normalised code, 404 `INVALID_INVITE_CODE`, 409 `ALREADY_MEMBER`, triggers `member_joined` |
| GET | `/api/v1/teams/{team_id}` | PASS | 200 for member, 404 `NOT_FOUND` for outsider |
| PATCH | `/api/v1/teams/{team_id}` | PASS | 200 for admin, 403/404 enforced |
| GET | `/api/v1/teams/{team_id}/invite` | PASS | 200 `{team_id, code}` (6 chars of allowed alphabet) for admin, 403 for member |
| GET | `/api/v1/teams/{team_id}/members` | PASS | 200 ordered `[admin, manager, member]` with `is_current_user`, `is_last_admin` |
| PATCH | `/api/v1/teams/{team_id}/members/{user_id}/role` | PASS | 200 promote/demote, 403 for member, 409 `LAST_ADMIN` |
| DELETE | `/api/v1/teams/{team_id}/members/{user_id}` | PASS | 204 remove member, 403 on self-removal |

### 3. Tasks & Board
| Method | Path | Status | Evidence |
|---|---|---|---|
| GET | `/api/v1/teams/{team_id}/tasks` | PASS | 200 list of `TaskOut` |
| POST | `/api/v1/teams/{team_id}/tasks` | PASS | 201 `TaskOut`, 422 on non-member `assignee_id`, 403 for member, triggers `task_assigned` |
| GET | `/api/v1/tasks/{task_id}` | PASS | 200 `TaskOut`, 404 `TASK_NOT_FOUND` for outsider |
| PUT | `/api/v1/tasks/{task_id}` | PASS | 200 increments `version`, 403 for member |
| DELETE | `/api/v1/tasks/{task_id}` | PASS | 204 soft delete, subsequent GET -> 404 `TASK_NOT_FOUND` |
| PATCH | `/api/v1/tasks/{task_id}/status` | PASS | 200 sets `completed_at` on `done`, 409 `TASK_CONFLICT`, 403 `NOT_ASSIGNEE` |
| GET | `/api/v1/teams/{team_id}/board` | PASS | 200 `{team_id, todo, in_progress, done, progress: {done, total}}` |

### 4. Alerts
| Method | Path | Status | Evidence |
|---|---|---|---|
| GET | `/api/v1/notifications` | PASS | 200 newest first with `team_name`/`actor_name` |
| POST | `/api/v1/notifications/{notification_id}/read` | PASS | 204 idempotent, 404 for another user's alert |
| POST | `/api/v1/notifications/read-all` | PASS | 204 marks all read |

### 5. Profile, Consent, Feedback, Push, Sync
| Method | Path | Status | Evidence |
|---|---|---|---|
| GET | `/api/v1/users/me` | PASS | 200 `UserOut`; 401 `UNAUTHENTICATED` on missing/bad/expired token |
| PATCH | `/api/v1/users/me` | PASS | 200 updates `full_name` |
| PUT | `/api/v1/users/me/language` | PASS | 200 updates `language` (`ar`/`fr`/`en`) |
| GET | `/api/v1/users/policy-version` | PASS | 200 `{policy_version}` |
| POST | `/api/v1/users/me/consent` | PASS | 201 idempotent on repeat |
| DELETE | `/api/v1/users/me` | PASS | Registered and tested in `pytest` |
| POST | `/api/v1/feedback` | PASS | 201 `{id, created_at}` (expects `kind`, `message`) |
| PUT | `/api/v1/notifications/device-tokens` | PASS | 204 `{token, platform}` |
| DELETE | `/api/v1/notifications/device-tokens` | PASS | 204 `{token}` |
| POST | `/api/v1/sync` | PASS | Registered and tested in `pytest` |

---

## A3.11. API vs Flutter App Consistency

1. **Password reset token:** Flutter `AuthRepository` (`resetStatus()` / `completePasswordReset(newPassword)`) currently takes no `token`, whereas the API requires `token`. Furthermore, email delivery is unconfigured on the backend.
2. **Error codes in `ApiError`:** `INVALID_INVITE_CODE`, `ALREADY_MEMBER`, and `RESET_LINK_INVALID` need to be mapped in `mobile/lib/core/network/api_error.dart` so they don't fall back to `unknown`.
3. **Optional fields in `UserDto`:** `UserDto` has optional fields (`timezone`, `notify_assigned`, `notify_reminders`, `notify_overdue`, `default_reminder`, `email_verified_at`, `created_at`, `updated_at`, `deleted_at`) not sent by `UserOut`; `UserDto.fromJson` safely defaults them. `UserDto` supports `language == 'device'`, whereas backend `PUT /users/me/language` only accepts `ar`, `fr`, `en`.
4. **Optional fields in `TeamDto`, `TeamMemberDto`, `TaskDto`, `NotificationDto`:** Extra Neon/client fields (`created_by`, `updated_at`, `archived_at`, `deleted_at`, `organisation_id`, `user_id`, `actor_id`) are omitted by the API and safely nullable in the DTOs.
