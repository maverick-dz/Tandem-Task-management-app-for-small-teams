from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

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

    public_base_url: str = ""  # e.g. https://tandem-task-management-app-for-smal.vercel.app


settings = Settings()
