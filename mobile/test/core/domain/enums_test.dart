import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';

void main() {
  group('TeamPurpose', () {
    test('has exactly the Neon team_purpose values', () {
      expect(TeamPurpose.values.map((p) => p.apiValue).toList(), <String>[
        'student_project',
        'small_business',
        'volunteer_group',
        'other',
      ]);
    });

    test('the default is other, like the database', () {
      expect(TeamPurpose.defaultValue, TeamPurpose.other);
    });

    test('round-trips and rejects unknown values', () {
      for (final purpose in TeamPurpose.values) {
        expect(TeamPurpose.fromApi(purpose.apiValue), purpose);
        expect(TeamPurpose.tryFromApi(purpose.apiValue), purpose);
      }
      expect(() => TeamPurpose.fromApi('company'), throwsFormatException);
      expect(TeamPurpose.tryFromApi('company'), isNull);
      expect(TeamPurpose.tryFromApi(null), isNull);
    });
  });

  group('NotificationType', () {
    test('has exactly the Neon notification_type values', () {
      expect(NotificationType.values.map((t) => t.apiValue).toList(), <String>[
        'task_assigned',
        'task_reminder',
        'task_overdue',
        'task_completed',
        'member_joined',
        'weekly_summary',
      ]);
    });

    test('round-trips and rejects unknown values', () {
      for (final type in NotificationType.values) {
        expect(NotificationType.fromApi(type.apiValue), type);
        expect(NotificationType.tryFromApi(type.apiValue), type);
      }
      expect(() => NotificationType.fromApi('mention'), throwsFormatException);
      expect(NotificationType.tryFromApi('mention'), isNull);
      expect(NotificationType.tryFromApi(null), isNull);
    });
  });
}
