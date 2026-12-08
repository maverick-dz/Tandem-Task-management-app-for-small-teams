import hashlib
from datetime import UTC, datetime, timedelta

import pytest
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError

from app.core.security import hash_password, verify_password
from app.models.password_reset_token import PasswordResetToken
from app.models.user import User
from app.repositories.user_repo import AbstractUserRepo
from app.services.auth_service import set_reset_sender
from tests.factories import auth, make_user


class FakeResetEmailSender:
    def __init__(self) -> None:
        self.sent: list[tuple[str, str]] = []

    async def send(self, email: str, token: str) -> None:
        self.sent.append((email, token))


@pytest.fixture
def reset_emails():
    sender = FakeResetEmailSender()
    set_reset_sender(sender)
    yield sender
    set_reset_sender(None)


async def test_sign_up_creates_user_and_returns_valid_token(client, session):
    response = await client.post(
        "/api/v1/auth/sign-up",
        json={
            "full_name": "  Sara Benali  ",
            "email": "  Sara.B@Example.com ",
            "password": "  secret 1 ",
        },
    )
    assert response.status_code == 201
    body = response.json()
    assert body["token_type"] == "bearer"
    assert body["expires_in"] == 86400
    assert body["user"]["email"] == "sara.b@example.com"
    assert body["user"]["full_name"] == "Sara Benali"
    assert body["user"]["language"] == "en"
    assert body["user"]["consent"] is None

    db_user = await session.scalar(select(User).where(User.email == "sara.b@example.com"))
    assert db_user is not None
    assert db_user.password_hash != "  secret 1 "
    assert verify_password("  secret 1 ", db_user.password_hash)
    assert not verify_password("secret 1", db_user.password_hash)

    me = await client.get(
        "/api/v1/users/me", headers={"Authorization": f"Bearer {body['access_token']}"}
    )
    assert me.status_code == 200
    assert me.json()["id"] == body["user"]["id"]


async def test_sign_up_rejects_duplicate_email_case_insensitively(client):
    first = await client.post(
        "/api/v1/auth/sign-up",
        json={"full_name": "Sara", "email": "sara@example.com", "password": "password1"},
    )
    assert first.status_code == 201

    second = await client.post(
        "/api/v1/auth/sign-up",
        json={"full_name": "Other Sara", "email": "SARA@example.com", "password": "password2"},
    )
    assert second.status_code == 409
    assert second.json()["code"] == "EMAIL_TAKEN"


async def test_sign_up_maps_integrity_race_to_email_taken(client):
    real_repo = AbstractUserRepo.get_instance()

    class RacingUserRepo(type(real_repo)):
        async def email_taken(self, session, email, *, except_user_id=None):
            return False

        async def create(self, session, *, email, password_hash, full_name, language):
            raise IntegrityError("INSERT", {}, Exception("unique violation"))

    AbstractUserRepo.set_instance(RacingUserRepo())
    try:
        response = await client.post(
            "/api/v1/auth/sign-up",
            json={"full_name": "Sara", "email": "sara@example.com", "password": "password1"},
        )
    finally:
        AbstractUserRepo.set_instance(None)

    assert response.status_code == 409
    assert response.json()["code"] == "EMAIL_TAKEN"


async def test_sign_up_validation_errors(client):
    bad_payloads = [
        {"full_name": "A", "email": "sara@example.com", "password": "password1"},
        {"full_name": "Sara", "email": "not-an-email", "password": "password1"},
        {"full_name": "Sara", "email": "sara@example.com", "password": "short"},
    ]
    for payload in bad_payloads:
        response = await client.post("/api/v1/auth/sign-up", json=payload)
        assert response.status_code == 422
        assert response.json()["code"] == "VALIDATION_ERROR"


async def test_sign_up_allows_deleted_email_again(client, session):
    res = await client.post(
        "/api/v1/auth/sign-up",
        json={"full_name": "Sara", "email": "sara@example.com", "password": "password1"},
    )
    token = res.json()["access_token"]
    assert (
        await client.delete("/api/v1/users/me", headers={"Authorization": f"Bearer {token}"})
    ).status_code == 204

    again = await client.post(
        "/api/v1/auth/sign-up",
        json={"full_name": "Sara Two", "email": "sara@example.com", "password": "password2"},
    )
    assert again.status_code == 201
    assert again.json()["user"]["id"] != res.json()["user"]["id"]


async def test_sign_in_returns_token_and_latest_consent(client, session):
    await client.post(
        "/api/v1/auth/sign-up",
        json={"full_name": "Sara", "email": "sara@example.com", "password": "password1"},
    )
    first_in = await client.post(
        "/api/v1/auth/sign-in",
        json={"email": "  SARA@example.com ", "password": "password1"},
    )
    assert first_in.status_code == 200
    token = first_in.json()["access_token"]

    await client.post(
        "/api/v1/users/me/consent",
        json={"policy_version": "2026-11"},
        headers={"Authorization": f"Bearer {token}"},
    )
    second_in = await client.post(
        "/api/v1/auth/sign-in",
        json={"email": "sara@example.com", "password": "password1"},
    )
    assert second_in.status_code == 200
    assert second_in.json()["user"]["consent"]["policy_version"] == "2026-11"


async def test_sign_in_allows_short_existing_password_and_rejects_empty(client, session):
    user = User(
        email="legacy@example.com",
        full_name="Legacy",
        password_hash=hash_password("abc"),
    )
    session.add(user)
    await session.commit()

    ok = await client.post(
        "/api/v1/auth/sign-in",
        json={"email": "legacy@example.com", "password": "abc"},
    )
    assert ok.status_code == 200

    empty = await client.post(
        "/api/v1/auth/sign-in",
        json={"email": "legacy@example.com", "password": ""},
    )
    assert empty.status_code == 422


async def test_sign_in_rejects_wrong_unknown_and_deleted_identically(client, session):
    await client.post(
        "/api/v1/auth/sign-up",
        json={"full_name": "Sara", "email": "sara@example.com", "password": "password1"},
    )
    legacy_factory = await make_user(session, "Factory", email="factory@example.com")
    assert legacy_factory.password_hash == "x"

    wrong_pw = await client.post(
        "/api/v1/auth/sign-in",
        json={"email": "sara@example.com", "password": "wrong-password"},
    )
    unknown = await client.post(
        "/api/v1/auth/sign-in",
        json={"email": "nobody@example.com", "password": "password1"},
    )
    bad_hash = await client.post(
        "/api/v1/auth/sign-in",
        json={"email": "factory@example.com", "password": "x"},
    )

    sara_row = await session.scalar(select(User).where(User.email == "sara@example.com"))
    await client.delete("/api/v1/users/me", headers=auth(sara_row))
    deleted = await client.post(
        "/api/v1/auth/sign-in",
        json={"email": "sara@example.com", "password": "password1"},
    )

    for resp in (wrong_pw, unknown, bad_hash, deleted):
        assert resp.status_code == 401
        assert resp.json()["code"] == "INVALID_CREDENTIALS"


async def test_password_reset_full_flow_and_single_use(client, session, reset_emails):
    await client.post(
        "/api/v1/auth/sign-up",
        json={"full_name": "Sara", "email": "sara@example.com", "password": "oldpassword1"},
    )

    req = await client.post(
        "/api/v1/auth/password-reset/request",
        json={"email": "  SARA@example.com "},
    )
    assert req.status_code == 202
    assert req.content == b""
    assert len(reset_emails.sent) == 1
    sent_email, raw_token = reset_emails.sent[0]
    assert sent_email == "sara@example.com"

    # Only SHA-256 hash is stored in DB, never the raw token.
    row = await session.scalar(select(PasswordResetToken))
    assert row is not None
    assert row.token_hash == hashlib.sha256(raw_token.encode()).hexdigest()
    assert row.token_hash != raw_token

    status_res = await client.get(f"/api/v1/auth/password-reset/status?token={raw_token}")
    assert status_res.status_code == 200
    assert status_res.json() == {"status": "pending"}

    # Short password returns 422 and keeps the pending token usable.
    bad_pw = await client.post(
        "/api/v1/auth/password-reset/complete",
        json={"token": raw_token, "new_password": "short"},
    )
    assert bad_pw.status_code == 422
    assert (await client.get(f"/api/v1/auth/password-reset/status?token={raw_token}")).json() == {
        "status": "pending"
    }

    complete = await client.post(
        "/api/v1/auth/password-reset/complete",
        json={"token": raw_token, "new_password": "newpassword1"},
    )
    assert complete.status_code == 204
    assert complete.content == b""

    assert (await client.get(f"/api/v1/auth/password-reset/status?token={raw_token}")).json() == {
        "status": "used"
    }

    # Reusing the same link fails with 400 RESET_LINK_INVALID.
    reuse = await client.post(
        "/api/v1/auth/password-reset/complete",
        json={"token": raw_token, "new_password": "anotherpassword"},
    )
    assert reuse.status_code == 400
    assert reuse.json()["code"] == "RESET_LINK_INVALID"

    # Old password fails, new password succeeds.
    assert (
        await client.post(
            "/api/v1/auth/sign-in",
            json={"email": "sara@example.com", "password": "oldpassword1"},
        )
    ).status_code == 401
    assert (
        await client.post(
            "/api/v1/auth/sign-in",
            json={"email": "sara@example.com", "password": "newpassword1"},
        )
    ).status_code == 200


async def test_password_reset_newest_link_invalidates_previous_one(client, reset_emails):
    await client.post(
        "/api/v1/auth/sign-up",
        json={"full_name": "Sara", "email": "sara@example.com", "password": "password1"},
    )
    await client.post("/api/v1/auth/password-reset/request", json={"email": "sara@example.com"})
    await client.post("/api/v1/auth/password-reset/request", json={"email": "sara@example.com"})

    assert len(reset_emails.sent) == 2
    first_token = reset_emails.sent[0][1]
    second_token = reset_emails.sent[1][1]
    assert first_token != second_token

    assert (await client.get(f"/api/v1/auth/password-reset/status?token={first_token}")).json() == {
        "status": "used"
    }
    assert (
        await client.get(f"/api/v1/auth/password-reset/status?token={second_token}")
    ).json() == {"status": "pending"}

    old_res = await client.post(
        "/api/v1/auth/password-reset/complete",
        json={"token": first_token, "new_password": "password2"},
    )
    assert old_res.status_code == 400
    assert old_res.json()["code"] == "RESET_LINK_INVALID"

    new_res = await client.post(
        "/api/v1/auth/password-reset/complete",
        json={"token": second_token, "new_password": "password2"},
    )
    assert new_res.status_code == 204


async def test_password_reset_unknown_deleted_and_expired_states(client, session, reset_emails):
    # Unknown email: 202, no email sent, no token row created.
    unknown_req = await client.post(
        "/api/v1/auth/password-reset/request", json={"email": "missing@example.com"}
    )
    assert unknown_req.status_code == 202
    assert reset_emails.sent == []
    assert await session.scalar(select(func.count()).select_from(PasswordResetToken)) == 0

    # Unknown token status and complete.
    unknown_token = "u" * 32
    assert (
        await client.get(f"/api/v1/auth/password-reset/status?token={unknown_token}")
    ).json() == {"status": "none"}
    bad_complete = await client.post(
        "/api/v1/auth/password-reset/complete",
        json={"token": unknown_token, "new_password": "password123"},
    )
    assert bad_complete.status_code == 400
    assert bad_complete.json()["code"] == "RESET_LINK_INVALID"

    # Deleted user: 202, no email sent.
    sara = await make_user(session, "Sara", "sara@example.com")
    await client.delete("/api/v1/users/me", headers=auth(sara))
    del_req = await client.post(
        "/api/v1/auth/password-reset/request", json={"email": "sara@example.com"}
    )
    assert del_req.status_code == 202
    assert reset_emails.sent == []

    # Expired token: status == expired, complete == 400 RESET_LINK_INVALID.
    lina = await make_user(session, "Lina", "lina@example.com")
    await client.post("/api/v1/auth/password-reset/request", json={"email": "lina@example.com"})
    _, lina_token = reset_emails.sent[0]
    row = await session.scalar(
        select(PasswordResetToken).where(PasswordResetToken.user_id == lina.id)
    )
    row.expires_at = datetime.now(UTC) - timedelta(minutes=1)
    await session.commit()

    assert (await client.get(f"/api/v1/auth/password-reset/status?token={lina_token}")).json() == {
        "status": "expired"
    }
    expired_complete = await client.post(
        "/api/v1/auth/password-reset/complete",
        json={"token": lina_token, "new_password": "password123"},
    )
    assert expired_complete.status_code == 400
    assert expired_complete.json()["code"] == "RESET_LINK_INVALID"
