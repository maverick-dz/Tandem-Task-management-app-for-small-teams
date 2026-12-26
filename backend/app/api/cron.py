import hmac

from fastapi import APIRouter, Header, HTTPException

from app.core.config import settings
from app.workers.scheduler import send_due_reminders, send_overdue_alerts

router = APIRouter()


@router.get("/internal/run-jobs")
async def run_jobs(authorization: str = Header("")) -> dict[str, int]:
    expected = f"Bearer {settings.cron_secret}"
    if not settings.cron_secret or not hmac.compare_digest(
        authorization.encode(), expected.encode()
    ):
        raise HTTPException(status_code=401)
    return {
        "reminders": len(await send_due_reminders()),
        "overdue": len(await send_overdue_alerts()),
    }
