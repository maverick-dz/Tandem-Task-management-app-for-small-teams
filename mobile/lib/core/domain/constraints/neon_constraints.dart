/// Limits and patterns of the database, and the extra rules of the app.
///
/// `[Neon]` means the supplied DDL enforces it. `[Flutter-only]` means the app
/// adds it and Neon does not. The backend stays the authority for both.
///
/// Postgres counts characters, so lengths here are counted in code points
/// (`String.runes`), not in UTF-16 units: an emoji is one character.

/// [Neon] `users_full_name_check`: trimmed length 2 to 120.
const int fullNameMinLength = 2;
const int fullNameMaxLength = 120;

/// [Neon] `teams_name_check`: trimmed length 1 to 80.
const int teamNameMinLength = 1;
const int teamNameMaxLength = 80;

/// [Neon] `users_email_check`: `^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$`
/// on a case-insensitive column (citext). The Dart form uses `\s`.
final RegExp emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// [Neon] `teams_invite_code_format`: `^[A-HJ-NP-Z2-9]{6}$` (no I, O, 0, 1).
const int inviteCodeLength = 6;
const String inviteCodeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
final RegExp inviteCodePattern = RegExp(r'^[A-HJ-NP-Z2-9]{6}$');

/// [Flutter-only] Neon only requires `password_hash NOT NULL`. The app asks
/// for at least this many characters and sets no composition rules.
const int passwordMinLength = 8;
