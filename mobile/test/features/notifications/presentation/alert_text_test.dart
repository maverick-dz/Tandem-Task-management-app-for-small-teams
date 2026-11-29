import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/domain/models/alert_view_model.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/features/notifications/presentation/state/alert_target.dart';
import 'package:tandem/features/notifications/presentation/widgets/alert_text.dart';
import 'package:tandem/l10n/app_localizations.dart';

AlertView _alert(
  NotificationType type, {
  String? actor = 'Sara',
  String? team = 'Café Atlas',
  String? teamId = 'team-1',
  String? taskId,
}) => AlertView(
  id: 'a1',
  type: type,
  createdAt: DateTime.utc(2026, 11, 28, 10),
  teamId: teamId,
  teamName: team,
  taskId: taskId,
  actorName: actor,
);

void main() {
  late AppLocalizations en;
  late AppLocalizations fr;
  late AppLocalizations ar;

  setUpAll(() async {
    en = await AppLocalizations.delegate.load(const Locale('en'));
    fr = await AppLocalizations.delegate.load(const Locale('fr'));
    ar = await AppLocalizations.delegate.load(const Locale('ar'));
  });

  group('alertSentence', () {
    test('has one sentence for each of the six types (English)', () {
      expect(
        alertSentence(en, _alert(NotificationType.taskAssigned)),
        'Sara assigned you a task in Café Atlas.',
      );
      expect(
        alertSentence(en, _alert(NotificationType.taskReminder)),
        'A task in Café Atlas is due soon.',
      );
      expect(
        alertSentence(en, _alert(NotificationType.taskOverdue)),
        'A task in Café Atlas is overdue.',
      );
      expect(
        alertSentence(en, _alert(NotificationType.taskCompleted)),
        'Sara completed a task in Café Atlas.',
      );
      expect(
        alertSentence(en, _alert(NotificationType.memberJoined)),
        'Sara joined Café Atlas.',
      );
      expect(
        alertSentence(en, _alert(NotificationType.weeklySummary)),
        'Your weekly summary for Café Atlas is ready.',
      );
    });

    test(
      'every type gives a different, non-empty sentence in every language',
      () {
        for (final l10n in <AppLocalizations>[en, fr, ar]) {
          final sentences = <String>{
            for (final type in NotificationType.values)
              alertSentence(l10n, _alert(type)),
          };
          expect(sentences, hasLength(NotificationType.values.length));
          expect(sentences.every((s) => s.trim().isNotEmpty), isTrue);
        }
      },
    );

    test('never contains a task title and uses the actor and team names', () {
      final text = alertSentence(
        en,
        _alert(NotificationType.taskAssigned, taskId: 'task-9'),
      );
      expect(text, contains('Sara'));
      expect(text, contains('Café Atlas'));
      expect(text, isNot(contains('task-9')));
    });

    test('a missing actor reads "Someone"', () {
      expect(
        alertSentence(en, _alert(NotificationType.taskAssigned, actor: null)),
        'Someone assigned you a task in Café Atlas.',
      );
      expect(
        alertSentence(en, _alert(NotificationType.memberJoined, actor: '  ')),
        'Someone joined Café Atlas.',
      );
      expect(
        alertSentence(ar, _alert(NotificationType.taskCompleted, actor: null)),
        ar.notifications_alertsTaskCompleted(
          ar.notifications_alertsSomeone,
          'Café Atlas',
        ),
      );
    });

    test('a missing team reads "your team"', () {
      expect(
        alertSentence(en, _alert(NotificationType.taskOverdue, team: null)),
        'A task in your team is overdue.',
      );
      expect(
        alertSentence(
          fr,
          _alert(NotificationType.weeklySummary, team: '', teamId: null),
        ),
        fr.notifications_alertsWeeklySummary(
          fr.notifications_alertsUnknownTeam,
        ),
      );
    });

    test('a weekly summary with no actor and no task still reads well', () {
      final text = alertSentence(
        en,
        _alert(NotificationType.weeklySummary, actor: null),
      );
      expect(text, 'Your weekly summary for Café Atlas is ready.');
    });
  });

  group('relativeTime', () {
    final now = DateTime.utc(2026, 11, 28, 12);
    String at(Duration ago, [AppLocalizations? l10n]) =>
        relativeTime(l10n ?? en, now.subtract(ago), now);

    test('under a minute, and the future, is "Just now"', () {
      expect(at(Duration.zero), 'Just now');
      expect(at(const Duration(seconds: 59)), 'Just now');
      expect(at(const Duration(minutes: -5)), 'Just now');
    });

    test('minutes, hours and days use the plural keys', () {
      expect(at(const Duration(minutes: 1)), '1 minute ago');
      expect(at(const Duration(minutes: 5)), '5 minutes ago');
      expect(at(const Duration(minutes: 59)), '59 minutes ago');
      expect(at(const Duration(hours: 1)), '1 hour ago');
      expect(at(const Duration(hours: 5)), '5 hours ago');
      expect(at(const Duration(hours: 23, minutes: 59)), '23 hours ago');
      expect(at(const Duration(days: 1)), '1 day ago');
      expect(at(const Duration(days: 10)), '10 days ago');
    });

    test('French and Arabic use their own plural forms', () {
      expect(at(const Duration(minutes: 1), fr), 'il y a 1 minute');
      expect(at(const Duration(minutes: 5), fr), 'il y a 5 minutes');
      expect(at(const Duration(days: 1), ar), 'قبل يوم');
      expect(at(const Duration(days: 2), ar), 'قبل يومين');
      expect(at(const Duration(days: 3), ar), 'قبل 3 أيام');
      expect(at(const Duration(days: 11), ar), 'قبل 11 يومًا');
      expect(at(const Duration(days: 100), ar), 'قبل 100 يوم');
      expect(at(const Duration(hours: 1), ar), 'قبل ساعة');
      expect(at(const Duration(minutes: 2), ar), 'قبل دقيقتين');
    });
  });

  group('alertInitial', () {
    test('takes the first letter, in any script', () {
      expect(alertInitial('sara'), 'S');
      expect(alertInitial('  Lina'), 'L');
      expect(alertInitial('نذير بوزيد'), 'ن');
      expect(alertInitial('😀 Party'), '😀');
      expect(alertInitial('   '), '?');
    });
  });

  group('alertTarget', () {
    const mine = <String>{'team-1'};

    test('member_joined opens Team and roles of that team', () {
      expect(
        alertTarget(_alert(NotificationType.memberJoined), mine),
        RouteNames.teamMembers('team-1'),
      );
    });

    test('member_joined stays put when the person left that team', () {
      expect(
        alertTarget(_alert(NotificationType.memberJoined), const <String>{}),
        isNull,
      );
      expect(
        alertTarget(_alert(NotificationType.memberJoined), const <String>{
          'other',
        }),
        isNull,
      );
    });

    test('member_joined with no team does not navigate', () {
      expect(
        alertTarget(_alert(NotificationType.memberJoined, teamId: null), mine),
        isNull,
      );
    });

    test('task and summary alerts do not navigate until N has routes', () {
      for (final type in <NotificationType>[
        NotificationType.taskAssigned,
        NotificationType.taskReminder,
        NotificationType.taskOverdue,
        NotificationType.taskCompleted,
        NotificationType.weeklySummary,
      ]) {
        expect(alertTarget(_alert(type, taskId: 'task-1'), mine), isNull);
        expect(alertTarget(_alert(type), mine), isNull);
      }
    });
  });
}
