import 'package:tandem/core/domain/enums/team_purpose.dart';

/// A row of the Neon `teams` table, as the mock store keeps it. The
/// `organisation_id` column is left out (after v1).
class TeamRecord {
  TeamRecord({
    required this.id,
    required this.name,
    required this.purpose,
    required this.inviteCode,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    this.archivedAt,
    this.deletedAt,
  });

  final String id;
  String name;
  TeamPurpose purpose;
  final String inviteCode;
  final String createdBy;
  final DateTime createdAt;
  DateTime updatedAt;
  DateTime? archivedAt;
  DateTime? deletedAt;

  /// A team people can still reach: not deleted and not archived. v1 has no
  /// screen for an archived team, so it is hidden like a deleted one.
  bool get isLive => deletedAt == null && archivedAt == null;
}
