import 'package:tandem/core/domain/constraints/neon_constraints.dart';

/// What is wrong with a field. Screens turn this into translated text.
enum FieldIssue { required, tooShort, tooLong, invalidFormat, mismatch }

/// Length in characters (code points), as Postgres `length()` counts them.
int _length(String value) => value.runes.length;

/// [Neon] 2 to 120 characters after trimming.
FieldIssue? validateFullName(String value) {
  final length = _length(value.trim());
  if (length == 0) return FieldIssue.required;
  if (length < fullNameMinLength) return FieldIssue.tooShort;
  if (length > fullNameMaxLength) return FieldIssue.tooLong;
  return null;
}

/// The form of an email as kept for comparison: trimmed and lower-cased,
/// because the column is case-insensitive.
String normalizeEmail(String value) => value.trim().toLowerCase();

/// [Neon] the `users_email_check` pattern, after trimming.
FieldIssue? validateEmail(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return FieldIssue.required;
  return emailPattern.hasMatch(trimmed) ? null : FieldIssue.invalidFormat;
}

/// [Flutter-only] at least [passwordMinLength] characters. Passwords are
/// never trimmed or changed.
FieldIssue? validatePassword(String value) {
  if (value.isEmpty) return FieldIssue.required;
  if (_length(value) < passwordMinLength) return FieldIssue.tooShort;
  return null;
}

/// [Flutter-only] the confirmation must equal the password.
FieldIssue? validatePasswordConfirmation(String password, String confirmation) {
  if (confirmation.isEmpty) return FieldIssue.required;
  return confirmation == password ? null : FieldIssue.mismatch;
}

/// [Neon] 1 to 80 characters after trimming.
FieldIssue? validateTeamName(String value) {
  final length = _length(value.trim());
  if (length < teamNameMinLength) return FieldIssue.required;
  if (length > teamNameMaxLength) return FieldIssue.tooLong;
  return null;
}

/// Prepares a typed or pasted invite code: removes whitespace and hyphens and
/// upper-cases the ASCII letters. Other characters are left as they are, so a
/// code that is wrong stays wrong (Dart's `toUpperCase` would turn `ß` into
/// `SS` and could make a wrong code look right).
String normalizeInviteCode(String value) {
  final buffer = StringBuffer();
  for (final rune in value.runes) {
    final char = String.fromCharCode(rune);
    if (char == '-' || char.trim().isEmpty) continue;
    if (rune >= 0x61 && rune <= 0x7A) {
      buffer.writeCharCode(rune - 0x20);
    } else {
      buffer.write(char);
    }
  }
  return buffer.toString();
}

/// [Neon] six characters from [inviteCodeAlphabet], after normalizing. An
/// unknown code is a different failure and comes from the repository.
FieldIssue? validateInviteCode(String value) {
  final code = normalizeInviteCode(value);
  if (code.isEmpty) return FieldIssue.required;
  return inviteCodePattern.hasMatch(code) ? null : FieldIssue.invalidFormat;
}
