from contextlib import asynccontextmanager

from fastapi import FastAPI

from app.api import cron, web
from app.api.v1 import (
    attachments,
    auth,
    comments,
    device_tokens,
    feedback,
    members,
    notifications,
    sync,
    task_status,
    tasks,
    teams,
    users,
)
from app.core.config import settings
from app.core.errors import register_error_handlers
from app.workers.scheduler import register_jobs, scheduler


@asynccontextmanager
async def lifespan(_: FastAPI):
    # Only one instance may run the scheduler, or every reminder is sent twice.
    if settings.run_scheduler:
        register_jobs()
        scheduler.start()
    yield
    if scheduler.running:
        scheduler.shutdown(wait=False)


app = FastAPI(title="Tandem API", version="0.1.0", lifespan=lifespan)
register_error_handlers(app)


@app.get("/health", tags=["health"])
async def health() -> dict[str, str]:
    """Used by the host's health check and by the free-tier keep-alive ping."""
    return {"status": "ok"}


# One line per router. Comments and attachments are N's collaboration feature;
# their API shapes are documented as a proposed extension pending team-lead approval.
# Other contract-only routers retain their 501 NOT_IMPLEMENTED responses until implemented.
for module in (
    auth,
    comments,
    attachments,
    users,
    teams,
    members,
    tasks,
    task_status,
    notifications,
    device_tokens,
    feedback,
    sync,
):
    app.include_router(module.router, prefix="/api/v1")
app.include_router(web.router)
app.include_router(cron.router)
