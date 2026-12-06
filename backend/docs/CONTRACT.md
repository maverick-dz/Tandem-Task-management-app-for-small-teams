# Tandem API contract

Base URL: `/api/v1` (the Flutter app's `API_BASE_URL`). JSON, `snake_case`. Times are ISO 8601 with a
time zone (UTC). Every endpoint except `/auth/*`, `GET /users/policy-version` and `/health` needs
`Authorization: Bearer <access_token>`.

**34 endpoints: 12 written (✅), 22 contract only (📝).** A 📝 endpoint exists, is documented in
`/docs`, validates its request, and answers `501 NOT_IMPLEMENTED` until its body is written.

## Layers

```
api/v1 (routers)  ->  services  ->  Abstract<X>Repo.get_instance()  ->  <X>DBRepo  ->  <X>Table  ->  Neon
```

This is the repository pattern of the course (`Flutter UI -> REPO -> Singleton -> DBTodo -> Database`):

| Course | Here |
|---|---|
| `AbstractTodoRepo` with `getInstance()` | `Abstract<X>Repo` with `get_instance()` (`app/repositories/<x>_repo.py`) |
| `TodoDBRepo` | `<X>DBRepo` (`<x>_db_repo.py`) |
| `TodoDummy` (a fake for tests) | `Abstract<X>Repo.set_instance(fake)` |
| `DBBaseTable` + `TodoDB` singleton | `DBBaseTable` + `<X>Table.get_instance()` (`tables/<x>_table.py`) |
| Model per table | `app/models/<x>.py`; `app/repositories/rows.py` for joined read models |

Repositories take the request's `AsyncSession`, flush but never commit, and never raise HTTP errors.
Services own the transaction and choose the `AppError`. The services already written (`users`,
`feedback`, `task_status`, `sync`, push) still query through the session; they move behind the
repositories when they are next touched.

## Database: no Alembic

The schema is the models. `python -m app.db.init_db` creates the tables that do not exist yet on Neon
(the pooled `DATABASE_URL` is enough). It never alters an existing table: a changed column is applied
with plain SQL on Neon, and the model changes in the same commit. The only new table of this contract
is `password_reset_tokens`.

## Endpoints

| Method | Path | OK | State | Needs | Errors | What it does |
|---|---|---|---|---|---|---|
| POST | `/auth/sign-up` | 201 | 📝 contract | - | EMAIL_TAKEN 409, VALIDATION_ERROR 422 | Create an account and sign in (screen 003). |
| POST | `/auth/sign-in` | 200 | 📝 contract | - | INVALID_CREDENTIALS 401 | Sign in (screens 004 and 043). |
| POST | `/auth/password-reset/request` | 202 | 📝 contract | - | VALIDATION_ERROR 422 | Ask for a reset link (screen 016, then 017). |
| GET | `/auth/password-reset/status` | 200 | 📝 contract | - | - | Where a link stands: `pending`, `expired`, `used` or `none` (unknown). |
| POST | `/auth/password-reset/complete` | 204 | 📝 contract | - | RESET_LINK_INVALID 400 | Set the new password (screen 042). |
| GET | `/users/me` | 200 | ✅ written | signed in | see the router |  |
| PATCH | `/users/me` | 200 | ✅ written | signed in | see the router | Edit profile (screen 057). |
| PUT | `/users/me/language` | 200 | ✅ written | signed in | see the router | Language (screen 053): also the language of push messages. |
| POST | `/users/me/consent` | 201 | ✅ written | signed in | see the router | Privacy consent (screen 054). |
| GET | `/users/policy-version` | 200 | ✅ written | - | see the router | The version the app should ask people to accept. |
| DELETE | `/users/me` | 204 | ✅ written | signed in | see the router |  |
| GET | `/teams` | 200 | 📝 contract | signed in | - | The person's teams, oldest membership first (team gate and switcher, screen 020). |
| POST | `/teams` | 201 | 📝 contract | signed in | VALIDATION_ERROR 422 | Team setup (screen 005). |
| POST | `/teams/join` | 200 | 📝 contract | signed in | INVALID_INVITE_CODE 404, ALREADY_MEMBER 409 | Join with a code or a pasted link (screen 018). |
| GET | `/teams/{team_id}` | 200 | 📝 contract | member | NOT_FOUND 404 | One of the person's teams, with their role ("You joined", screen 045). |
| PATCH | `/teams/{team_id}` | 200 | 📝 contract | `manage_team` | FORBIDDEN 403, NOT_FOUND 404, VALIDATION_ERROR 422 | Team settings (screen 046). |
| GET | `/teams/{team_id}/invite` | 200 | 📝 contract | `manage_members` | FORBIDDEN 403, NOT_FOUND 404 | Invite members (screen 019). |
| GET | `/teams/{team_id}/members` | 200 | 📝 contract | `view_team` | NOT_FOUND 404 | Team and roles (screen 013), and the people a task can be assigned to. |
| PATCH | `/teams/{team_id}/members/{user_id}/role` | 200 | 📝 contract | `manage_roles` | FORBIDDEN 403, NOT_FOUND 404, LAST_ADMIN 409 | Change a member's role. |
| DELETE | `/teams/{team_id}/members/{user_id}` | 204 | 📝 contract | `manage_members` | FORBIDDEN 403 (also: removing yourself), NOT_FOUND 404, LAST_ADMIN 409 | Remove a member. |
| GET | `/teams/{team_id}/tasks` | 200 | 📝 contract | `view_team` | NOT_FOUND 404 | Every live task of the team, earliest deadline first (Dashboard, Tasks, Progress). |
| POST | `/teams/{team_id}/tasks` | 201 | 📝 contract | `create_task` + `assign_task` | FORBIDDEN 403, NOT_FOUND 404, VALIDATION_ERROR 422 | New task (screen 008). |
| GET | `/tasks/{task_id}` | 200 | 📝 contract | `view_team` | TASK_NOT_FOUND 404 | Task detail (screen 023). |
| PUT | `/tasks/{task_id}` | 200 | 📝 contract | `edit_task` | FORBIDDEN 403, TASK_NOT_FOUND 404, VALIDATION_ERROR 422 | Edit task (screen 024): every field is sent. |
| DELETE | `/tasks/{task_id}` | 204 | 📝 contract | `delete_task` | FORBIDDEN 403, TASK_NOT_FOUND 404 | Delete a task (soft delete). |
| PATCH | `/tasks/{task_id}/status` | 200 | ✅ written | signed in | see the router | One tap from the list or one move on the board (spec F4 and F10). |
| GET | `/teams/{team_id}/board` | 200 | ✅ written | signed in | see the router | Board view (spec F10): three columns and the team progress. |
| GET | `/notifications` | 200 | 📝 contract | signed in | - | The person's alerts from all their teams, newest first. |
| POST | `/notifications/read-all` | 204 | 📝 contract | signed in | - | Mark every unread alert as read. |
| POST | `/notifications/{notification_id}/read` | 204 | 📝 contract | signed in | NOT_FOUND 404 | Mark one alert as read. |
| PUT | `/notifications/device-tokens` | 204 | ✅ written | signed in | see the router | Called by the app after sign-in and whenever Firebase rotates the token. |
| DELETE | `/notifications/device-tokens` | 204 | ✅ written | signed in | see the router | Called on sign out, so the next owner of the phone gets nothing meant for you. |
| POST | `/feedback` | 201 | ✅ written | signed in | see the router | Feedback (screen 058). |
| POST | `/sync` | 200 | ✅ written | signed in | see the router | Replays queued changes in order. |

Roles: Member = `view_team`, `change_own_task_status`; Manager adds `create_task`, `assign_task`,
`edit_task`, `delete_task`; Admin adds `manage_members`, `manage_roles`, `manage_team`
(`app/core/permissions.py`, identical to the app's table).

**A person outside a team gets 404, never 403**, on every team and task endpoint, so the existence of
a team or task is not revealed. 403 is only for a member who lacks the permission.

## Error body

```json
{"code": "LAST_ADMIN", "message": "Make another member an Admin before you leave.", "detail": {}}
```

The app translates `code`; it never shows `message`. Validation errors are `422 VALIDATION_ERROR` with
`detail.errors = [{loc, msg, type}]`.

| Code | Status | When |
|---|---|---|
| UNAUTHENTICATED | 401 | No, bad or expired token; the app signs the person out |
| INVALID_CREDENTIALS | 401 | Sign-in failed (wrong password, unknown email, deleted account alike) |
| FORBIDDEN | 403 | A member who lacks the permission; removing yourself |
| NOT_FOUND / TASK_NOT_FOUND | 404 | Unknown, or not in your team |
| VALIDATION_ERROR | 422 | The request body or query is invalid |
| EMAIL_TAKEN | 409 | Sign-up or profile edit with an email in use |
| LAST_ADMIN | 409 | Would leave a team without an Admin (`detail.team_ids` on account deletion) |
| TASK_CONFLICT / NOT_ASSIGNEE | 409 / 403 | Status change (already written) |
| INVALID_INVITE_CODE | 404 | Join code badly formed or unknown (they look the same) |
| ALREADY_MEMBER | 409 | Join code of a team the person is in |
| RESET_LINK_INVALID | 400 | Reset link unknown, expired or used |
| NOT_IMPLEMENTED | 501 | A 📝 endpoint. Removed with the last stub |

## Shapes of the new endpoints

```jsonc
// POST /auth/sign-up, /auth/sign-in  ->  AuthOut
{"access_token": "...", "token_type": "bearer", "expires_in": 86400,
 "user": {"id": "...", "email": "...", "full_name": "...", "language": "en", "consent": null}}

// TeamWithRoleOut  (GET /teams, POST /teams, POST /teams/join, GET /teams/{id})
{"id": "...", "name": "Studio 4", "purpose": "student_project", "created_at": "...",
 "role": "admin", "member_count": 4}

// MemberOut  (GET /teams/{id}/members)
{"user_id": "...", "full_name": "Sara", "role": "manager", "joined_at": "...",
 "is_current_user": false, "is_last_admin": false}

// TaskOut  (GET /teams/{id}/tasks, GET/PUT /tasks/{id}); POST/PUT bodies: title, notes,
// assignee_id, deadline, reminder_offset
{"id": "...", "team_id": "...", "title": "...", "notes": "", "assignee_id": "...",
 "assignee_name": "Sara", "created_by_id": "...", "created_by_name": "Omar",
 "deadline": "...", "reminder_offset": "one_day_before", "status": "todo", "created_at": "...",
 "completed_at": null, "is_overdue": false, "due_tomorrow": true, "version": 1}

// AlertOut  (GET /notifications)
{"id": "...", "type": "task_assigned", "created_at": "...", "read_at": null,
 "team_id": "...", "team_name": "Studio 4", "task_id": "...", "actor_name": "Omar"}
```

Enum values: `role` = admin | manager | member; `purpose` = student_project | small_business |
volunteer_group | other; `status` = todo | in_progress | done; `reminder_offset` = on_day |
one_day_before | one_hour_before; alert `type` = task_assigned | task_reminder | task_overdue |
task_completed | member_joined | weekly_summary (stored internally as `NotificationKind`;
`NOTIFICATION_API_TYPE` maps one to the other).

Alert payload (`notifications.payload`): `task_id`, `team_id`, `actor_id`, all optional. The alert
list takes the team from `payload.team_id`, else from the task. Never a task title.

## What the app still has to change

These are gaps between the current Flutter code and this contract, not backend work:

1. **Password reset needs a token.** The app's `AuthRepository` simulates a reset with no token
   (`resetStatus()` and `completePasswordReset(newPassword)` take none). The real flow reads the
   token from the emailed link, so those two methods gain a `token` parameter. Sending the email is an
   open decision (no provider chosen).
2. **Three error codes to add to `ApiError`'s `_kinds` map:** `INVALID_INVITE_CODE` (notFound),
   `ALREADY_MEMBER` (validation) and `RESET_LINK_INVALID` (validation). Without them the app reads
   them as `unknown`.
3. **Alert types.** The app's `NotificationType` already matches the API values above.
4. **Nullable fields in `TaskOut`.** `assignee_*` and `created_by_*` are null when the account is gone;
   the app's `TaskView` treats them as required, so it maps null to an empty name.
5. **Team ids for the Alerts screen** come from `GET /teams` (no extra endpoint).
6. **Sign-out** is the app forgetting the token plus `DELETE /notifications/device-tokens` (written).
   There is no `/auth/sign-out`: tokens are stateless.
7. **Create and join answer the same `TeamWithRoleOut`** (flat, with `role` and `member_count`); the
   app's `Team` + `TeamWithRole` are built from it.

## Not in version 1

`billing.py`, `attachments.py`, `progress.py` and `entitlement_service.py` are placeholders. The
Progress screen is computed by the app from `GET /teams/{id}/tasks`; the board's counts come from
`GET /teams/{id}/board`.
