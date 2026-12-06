"""Tasks of a team. CONTRACT ONLY: every body is `raise NotImplementedError`. Rules live in
`task_service`.

The status change (`PATCH /tasks/{id}/status`) and the board (`GET /teams/{id}/board`) are
already written, in `task_status.py`.

A person who is not a member of the task's team gets 404 (NOT_FOUND on a team, TASK_NOT_FOUND on
a task), never 403.
"""

import uuid

from fastapi import APIRouter, Response, status

from app.api.docs import errors
from app.core.deps import CurrentUser, DbSession
from app.core.errors import ErrorCode
from app.schemas.tasks import TaskCreate, TaskOut, TaskUpdate

router = APIRouter(tags=["tasks"])


@router.get(
    "/teams/{team_id}/tasks",
    response_model=list[TaskOut],
    responses=errors((404, ErrorCode.NOT_FOUND)),
)
async def list_tasks(team_id: uuid.UUID, user: CurrentUser, session: DbSession) -> list[TaskOut]:
    """Every live task of the team, earliest deadline first (Dashboard, Tasks, Progress). Needs
    `view_team`."""
    raise NotImplementedError


@router.post(
    "/teams/{team_id}/tasks",
    response_model=TaskOut,
    status_code=status.HTTP_201_CREATED,
    responses=errors(
        (403, ErrorCode.FORBIDDEN), (404, ErrorCode.NOT_FOUND), (422, ErrorCode.VALIDATION_ERROR)
    ),
)
async def create_task(
    team_id: uuid.UUID, body: TaskCreate, user: CurrentUser, session: DbSession
) -> TaskOut:
    """New task (screen 008). Needs `create_task` and `assign_task` (Manager, Admin). The assignee
    must be a member of the team (else 422 with `assignee_id` in `detail.errors`) and gets an
    `assigned` alert and a push."""
    raise NotImplementedError


@router.get(
    "/tasks/{task_id}",
    response_model=TaskOut,
    responses=errors((404, ErrorCode.TASK_NOT_FOUND)),
)
async def read_task(task_id: uuid.UUID, user: CurrentUser, session: DbSession) -> TaskOut:
    """Task detail (screen 023). Needs `view_team`."""
    raise NotImplementedError


@router.put(
    "/tasks/{task_id}",
    response_model=TaskOut,
    responses=errors(
        (403, ErrorCode.FORBIDDEN),
        (404, ErrorCode.TASK_NOT_FOUND),
        (422, ErrorCode.VALIDATION_ERROR),
    ),
)
async def update_task(
    task_id: uuid.UUID, body: TaskUpdate, user: CurrentUser, session: DbSession
) -> TaskOut:
    """Edit task (screen 024): every field is sent. Needs `edit_task` (Manager, Admin).

    Adds 1 to `version` and resets the reminders; a new assignee gets an `assigned` alert."""
    raise NotImplementedError


@router.delete(
    "/tasks/{task_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    responses=errors((403, ErrorCode.FORBIDDEN), (404, ErrorCode.TASK_NOT_FOUND)),
)
async def delete_task(task_id: uuid.UUID, user: CurrentUser, session: DbSession) -> Response:
    """Delete a task (soft delete). Needs `delete_task` (Manager, Admin)."""
    raise NotImplementedError
