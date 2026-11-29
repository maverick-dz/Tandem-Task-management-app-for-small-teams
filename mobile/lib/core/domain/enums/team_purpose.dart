/// What a team is for. Mirrors the Neon enum `team_purpose`.
enum TeamPurpose {
  studentProject('student_project'),
  smallBusiness('small_business'),
  volunteerGroup('volunteer_group'),
  other('other');

  const TeamPurpose(this.apiValue);

  /// The value the API and the database use.
  final String apiValue;

  /// The database default (`teams.purpose DEFAULT 'other'`).
  static const TeamPurpose defaultValue = TeamPurpose.other;

  /// Throws [FormatException] for an unknown value.
  static TeamPurpose fromApi(String value) {
    for (final purpose in values) {
      if (purpose.apiValue == value) return purpose;
    }
    throw FormatException('Unknown team purpose: $value');
  }

  /// Returns null for null or an unknown value.
  static TeamPurpose? tryFromApi(String? value) {
    if (value == null) return null;
    for (final purpose in values) {
      if (purpose.apiValue == value) return purpose;
    }
    return null;
  }
}
