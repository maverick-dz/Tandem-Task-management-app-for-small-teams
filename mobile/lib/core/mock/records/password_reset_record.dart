/// A simulated row of the Neon `password_reset_tokens` table.
///
/// There is no `token_hash` and no token string anywhere in the prototype: the
/// screens read the status of the current request instead.
class PasswordResetRecord {
  PasswordResetRecord({
    required this.id,
    required this.userId,
    required this.expiresAt,
    required this.createdAt,
    this.usedAt,
  });

  final String id;
  final String userId;
  final DateTime expiresAt;
  final DateTime createdAt;
  DateTime? usedAt;

  bool get isUsed => usedAt != null;

  /// Expired from the moment [now] reaches [expiresAt].
  bool isExpiredAt(DateTime now) => !now.isBefore(expiresAt);
}
