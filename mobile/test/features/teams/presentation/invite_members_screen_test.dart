import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/l10n/app_localizations_ar.dart';

import 'invite_test_support.dart';

const _networkMessage = 'No connection. Check your network and try again.';

Future<void> _openInvite(WidgetTester tester, {bool admin = true}) =>
    pumpTeamScreen(
      tester,
      who: (u) => u.amina,
      team: (t) => admin ? t.finalYearProject : t.cafeAtlas,
      route: RouteNames.invite,
    );

void main() {
  group('screen 019: invite members', () {
    testWidgets('shows the link, the spaced code, the note and the button', (
      tester,
    ) async {
      await _openInvite(tester);

      expect(find.text('Invite members'), findsOneWidget);
      expect(find.text('Share link'), findsOneWidget);
      expect(find.text('tandem.example/join/QX47MP'), findsOneWidget);
      expect(find.text('Six-character code'), findsOneWidget);
      expect(find.text('QX4 7MP'), findsOneWidget);
      expect(
        find.text(
          'People who join start as Members. An Admin can change their role later.',
        ),
        findsOneWidget,
      );
      expect(find.text('Share the link'), findsOneWidget);
    });

    testWidgets('the copy buttons copy the link and the code without a space', (
      tester,
    ) async {
      await _openInvite(tester);
      final copied = captureClipboard(tester);

      await tapKey(tester, 'invite-copy-link');
      expect(copied, <String>['tandem.example/join/QX47MP']);
      expect(find.text('Link copied'), findsOneWidget);

      await tapKey(tester, 'invite-copy-code');
      expect(copied.last, 'QX47MP');
      expect(find.text('Code copied'), findsOneWidget);
    });

    testWidgets('"Share the link" copies the link', (tester) async {
      await _openInvite(tester);
      final copied = captureClipboard(tester);

      await tapKey(tester, 'invite-share');

      expect(copied, <String>['tandem.example/join/QX47MP']);
      expect(find.text('Link copied'), findsOneWidget);
    });

    testWidgets('a Manager is sent to Team and roles and never sees the code', (
      tester,
    ) async {
      await _openInvite(tester, admin: false);

      expect(find.text('members-page'), findsOneWidget);
      expect(find.textContaining('tandem.example/join'), findsNothing);
    });

    testWidgets('a failed load shows the error and Try again recovers', (
      tester,
    ) async {
      final h = await pumpTeamScreen(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
        route: RouteNames.invite,
        open: false,
      );
      failNextCall(h.controls);
      h.router.go(RouteNames.invite(h.world.teams.finalYearProject.id));
      await tester.pumpAndSettle();

      expect(find.text(_networkMessage), findsOneWidget);
      expect(find.text('Share the link'), findsNothing);
      expect(find.textContaining('QX4'), findsNothing);

      await tapKey(tester, 'teams-load-retry');

      expect(find.text(_networkMessage), findsNothing);
      expect(find.text('QX4 7MP'), findsOneWidget);
    });

    testWidgets('tap targets and labels', (tester) async {
      await _openInvite(tester);
      final handle = tester.ensureSemantics();
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    for (final locale in <Locale>[const Locale('en'), const Locale('ar')]) {
      testWidgets(
        '${locale.languageCode}, 320x568 at text scale 2: no overflow',
        (tester) async {
          await pumpTeamScreen(
            tester,
            who: (u) => u.amina,
            team: (t) => t.finalYearProject,
            route: RouteNames.invite,
            locale: locale,
            size: const Size(320, 568),
            textScale: 2,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('Arabic copy, and the code stays left to right', (
      tester,
    ) async {
      final ar = AppLocalizationsAr();
      await pumpTeamScreen(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
        route: RouteNames.invite,
        locale: const Locale('ar'),
      );

      expect(find.text(ar.teams_inviteTitle), findsOneWidget);
      expect(find.text(ar.teams_inviteShareLink), findsOneWidget);
      final code = find.text('QX4 7MP');
      expect(code, findsOneWidget);
      expect(Directionality.of(tester.element(code)), TextDirection.ltr);
    });
  });
}
