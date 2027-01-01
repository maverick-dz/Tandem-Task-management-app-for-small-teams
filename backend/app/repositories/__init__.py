"""The repository layer, in the style of the course (`Flutter UI -> REPO -> table singleton -> DB`).

    api (routers) -> services -> Abstract<X>Repo.get_instance() -> <X>DBRepo -> <X>Table -> Neon

* `Abstract<X>Repo` (`<x>_repo.py`): the contract the services program against, and the
  `get_instance()` of the singleton. Tests swap it with `set_instance(fake)`.
* `<X>DBRepo` (`<x>_db_repo.py`): the implementation on the database. It turns rows into what the
  service needs (joins, defaults, normalised input).
* `<X>Table` (`tables/<x>_table.py`): one singleton per table on `DBBaseTable`; the only place
  that writes queries.
* `app/models`: one model per table. `rows.py`: read models of joined rows.

Repositories never commit and never raise HTTP errors: the service owns the transaction and
decides which `AppError` a missing row or a conflict becomes.
"""

from app.repositories.attachment_repo import AbstractAttachmentRepo
from app.repositories.comment_repo import AbstractCommentRepo
from app.repositories.consent_repo import AbstractConsentRepo
from app.repositories.device_token_repo import AbstractDeviceTokenRepo
from app.repositories.feedback_repo import AbstractFeedbackRepo
from app.repositories.notification_repo import AbstractNotificationRepo
from app.repositories.password_reset_token_repo import AbstractPasswordResetTokenRepo
from app.repositories.sync_operation_repo import AbstractSyncOperationRepo
from app.repositories.task_assignee_repo import AbstractTaskAssigneeRepo
from app.repositories.task_repo import AbstractTaskRepo
from app.repositories.team_member_repo import AbstractTeamMemberRepo
from app.repositories.team_repo import AbstractTeamRepo
from app.repositories.user_repo import AbstractUserRepo

__all__ = [
    "AbstractAttachmentRepo",
    "AbstractCommentRepo",
    "AbstractConsentRepo",
    "AbstractDeviceTokenRepo",
    "AbstractFeedbackRepo",
    "AbstractNotificationRepo",
    "AbstractPasswordResetTokenRepo",
    "AbstractSyncOperationRepo",
    "AbstractTaskAssigneeRepo",
    "AbstractTaskRepo",
    "AbstractTeamMemberRepo",
    "AbstractTeamRepo",
    "AbstractUserRepo",
]
