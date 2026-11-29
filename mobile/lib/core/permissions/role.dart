/// A person's role in one team. Mirrors the Neon enum `team_role`
/// (`admin`, `manager`, `member`) and the backend `Role`.
enum Role {
  admin('admin'),
  manager('manager'),
  member('member');

  const Role(this.apiValue);

  /// The value the API and the database use.
  final String apiValue;

  /// Throws [FormatException] for an unknown value, like `TaskStatus.fromApi`.
  static Role fromApi(String value) {
    for (final role in values) {
      if (role.apiValue == value) return role;
    }
    throw FormatException('Unknown team role: $value');
  }

  /// Returns null for null or an unknown value, so callers that only ask
  /// "may I?" never throw. An unknown role grants nothing.
  static Role? tryFromApi(String? value) {
    if (value == null) return null;
    for (final role in values) {
      if (role.apiValue == value) return role;
    }
    return null;
  }
}
