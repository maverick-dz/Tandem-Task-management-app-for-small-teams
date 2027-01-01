from pydantic import AliasChoices, Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore", populate_by_name=True)

    # Neon: the pooled URL (-pooler host). The schema is created from the models
    # (`python -m app.db.init_db`); there are no migrations.
    database_url: str

    jwt_secret: str
    jwt_algorithm: str = "HS256"
    access_token_minutes: int = 60 * 24

    # true only on the one instance that should send reminders
    run_scheduler: bool = False
    app_timezone: str = "Africa/Algiers"

    # Push (Firebase Cloud Messaging). Without credentials push is a no-op and
    # the in-app Alerts list still works.
    firebase_credentials_path: str | None = None
    firebase_credentials_json: str | None = None

    # Version of the privacy policy a person consents to (screen 054).
    policy_version: str = "2026-11"

    # How long a password-reset link stays usable (the app shows "expired" after this).
    password_reset_minutes: int = 30

    # Password-reset emails go out over SMTP (for example Gmail with an App Password).
    # Without host, user and password, no email is sent.
    mail_from: str = ""  # shown as the sender; falls back to smtp_user when empty
    smtp_host: str | None = None
    smtp_port: int = 465  # 465 = implicit TLS, 587 = STARTTLS
    smtp_user: str | None = None
    smtp_password: str | None = None

    # Neon Object Storage (S3-compatible). Neon CLI uses the AWS_* environment names.
    object_storage_endpoint_url: str | None = Field(
        default=None,
        validation_alias=AliasChoices("OBJECT_STORAGE_ENDPOINT_URL", "AWS_ENDPOINT_URL_S3"),
    )
    object_storage_region: str | None = Field(
        default=None,
        validation_alias=AliasChoices("OBJECT_STORAGE_REGION", "AWS_REGION"),
    )
    object_storage_access_key_id: str | None = Field(
        default=None,
        validation_alias=AliasChoices("OBJECT_STORAGE_ACCESS_KEY_ID", "AWS_ACCESS_KEY_ID"),
    )
    object_storage_secret_access_key: str | None = Field(
        default=None,
        validation_alias=AliasChoices("OBJECT_STORAGE_SECRET_ACCESS_KEY", "AWS_SECRET_ACCESS_KEY"),
    )
    object_storage_bucket: str | None = Field(
        default=None,
        validation_alias=AliasChoices("NEON_STORAGE_BUCKET", "OBJECT_STORAGE_BUCKET"),
    )
    attachment_max_bytes: int = Field(default=10 * 1024 * 1024, gt=0)
    # S3-compatible presigned URLs support expiry values up to seven days.
    attachment_download_url_seconds: int = Field(default=300, gt=0, le=604800)

    public_base_url: str = ""
    cron_secret: str = ""


settings = Settings()
