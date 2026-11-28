/// A row of the Neon `users` table, as the mock store keeps it. Only
/// `MockStore` touches it. Screens see `CurrentUser`.
///
/// There is no `password_hash`: [password] is an in-memory demo credential that
/// lives as long as the process and is never stored or logged. The notify and
/// reminder columns belong to the profile and settings screens (M, N).
class UserRecord {
  UserRecord({
    required this.id,
    required this.fullName,
    required this.email,
    required this.password,
    required this.createdAt,
    this.language = 'device',
    this.timezone = 'Africa/Algiers',
    this.emailVerifiedAt,
    this.deletedAt,
  });

  final String id;
  final String fullName;

  /// As typed (trimmed). Compared case-insensitively, like the `citext` column.
  final String email;

  String password;
  final String language;
  final String timezone;
  final DateTime? emailVerifiedAt;
  final DateTime createdAt;
  DateTime? deletedAt;

  bool get isActive => deletedAt == null;
}
