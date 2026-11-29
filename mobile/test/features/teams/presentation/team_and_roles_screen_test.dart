import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/mock/fixtures/demo_teams.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/records/team_record.dart';
import 'package:tandem/core/mock/records/user_record.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/l10n/app_localizations_ar.dart';

import 'teams_test_harness.dart';

const _networkMessage = 'No connection. Check your network and try again.';

/// Opens Team and roles for [team], as [who], with that team active.
Future<TeamsHarness> _pumpMembers(
  WidgetTester tester, {
  required UserRecord Function(DemoUsers users) who,
  required TeamRecord Function(DemoTeams teams) team,
  Locale? locale,
  Size size = const Size(390, 844),
  double textScale = 1,
  MockControls? controls,
  bool open = true,
}) async {
  final h = await pumpTeams(
    tester,
    initialLocation: RouteNames.teamSwitcher,
    signInAs: who,
    locale: locale,
    size: size,
    textScale: textScale,
    controls: controls,
    realMembers: true,
  );
  final record = team(h.world.teams);
  final mine = await h.container
      .read(teamRepositoryProvider)
      .getTeam(userId: who(h.world.users).id, teamId: record.id);
  h.container.read(activeTeamProvider.notifier).select(mine);
  if (open) {
    h.router.go(RouteNames.teamMembers(record.id));
    await tester.pumpAndSettle();
  }
  return h;
}

Finder _row(String userId) =>
    find.byKey(ValueKey<String>('member-row-$userId'));

Finder _in(Finder row, String text) =>
    find.descendant(of: row, matching: find.text(text));

Future<void> _tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(ValueKey<String>(key)));
  await tester.pumpAndSettle();
}

Future<void> _openRole(WidgetTester tester, String userId) async {
  // At a large text size the row can be below the fold of the list.
  await tester.ensureVisible(_row(userId));
  await tester.pumpAndSettle();
  await tester.tap(_row(userId));
  await tester.pumpAndSettle();
}

bool _enabled(WidgetTester tester, String key) =>
    tester.widget<AppButton>(find.byKey(ValueKey<String>(key))).onPressed !=
    null;

void main() {
  group('screen 013: who is in the team', () {
    testWidgets('lists Admins first, then Managers, then Members', (
      tester,
    ) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
      );
      final u = h.world.users;

      expect(find.text('Team and roles'), findsOneWidget);
      expect(find.text('4 members'), findsOneWidget);
      final tops = <double>[
        for (final id in <String>[
          u.amina.id,
          u.sara.id,
          u.karim.id,
          u.yacine.id,
        ])
          tester.getTopLeft(_row(id)).dy,
      ];
      expect(tops, orderedEquals(<double>[...tops]..sort()));
      expect(_in(_row(u.amina.id), 'Admin'), findsOneWidget);
      expect(_in(_row(u.sara.id), 'Manager'), findsOneWidget);
      expect(_in(_row(u.yacine.id), 'Member'), findsOneWidget);
    });

    testWidgets('marks you, and marks the only Admin without colour', (
      tester,
    ) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
      );
      final u = h.world.users;

      expect(_in(_row(u.amina.id), 'You'), findsOneWidget);
      expect(_in(_row(u.amina.id), 'Only Admin'), findsOneWidget);
      expect(_in(_row(u.sara.id), 'You'), findsNothing);
      expect(_in(_row(u.sara.id), 'Only Admin'), findsNothing);
    });

    testWidgets('a team with two Admins has no "Only Admin"', (tester) async {
      await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.studyGroup,
      );
      expect(find.text('Only Admin'), findsNothing);
    });

    testWidgets('an Admin sees Invite members and can open a row', (
      tester,
    ) async {
      await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
      );
      expect(
        find.byKey(const ValueKey<String>('team-invite-link')),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.chevron_right_rounded), findsWidgets);
    });

    testWidgets('a Manager sees the list but no actions', (tester) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.cafeAtlas,
      );

      expect(
        find.byKey(const ValueKey<String>('team-invite-link')),
        findsNothing,
      );
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
      await tester.tap(_row(h.world.users.karim.id));
      await tester.pumpAndSettle();
      expect(find.text('Role for Karim'), findsNothing);
    });

    testWidgets('a Member sees the list but no actions', (tester) async {
      await _pumpMembers(
        tester,
        who: (u) => u.nadir,
        team: (t) => t.neighbourhoodCleanup,
      );
      expect(
        find.byKey(const ValueKey<String>('team-invite-link')),
        findsNothing,
      );
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
    });

    testWidgets('Invite members opens the invite screen', (tester) async {
      await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
      );
      await _tapKey(tester, 'team-invite-link');
      expect(find.text('invite-page'), findsOneWidget);
    });

    testWidgets('the roles link opens "What each role can do"', (tester) async {
      await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('team-roles-info-link')),
      );
      await _tapKey(tester, 'team-roles-info-link');
      expect(find.text('What each role can do'), findsOneWidget);
    });

    testWidgets('a team the person is not in shows a way out', (tester) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
        open: false,
      );
      h.router.go(RouteNames.teamMembers(h.world.teams.volunteersOran.id));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('teams-load-error')),
        findsOneWidget,
      );
      expect(find.text('Amina'), findsNothing);
      await tester.tap(find.text('Your teams'));
      await tester.pumpAndSettle();
      expect(find.text('switcher-page'), findsOneWidget);
    });

    testWidgets('a network failure can be retried', (tester) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
        open: false,
      );
      h.controls.failNetwork = true;
      h.router.go(RouteNames.teamMembers(h.world.teams.finalYearProject.id));
      await tester.pumpAndSettle();
      expect(find.text(_networkMessage), findsOneWidget);

      h.controls.failNetwork = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(_row(h.world.users.sara.id), findsOneWidget);
    });
  });

  group('screen 014: change a role', () {
    testWidgets('the sheet shows three roles and Save is off until a change', (
      tester,
    ) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
      );
      await _openRole(tester, h.world.users.yacine.id);

      expect(find.text('Role for Yacine'), findsOneWidget);
      for (final role in Role.values) {
        expect(
          find.byKey(ValueKey<String>('role-option-${role.apiValue}')),
          findsOneWidget,
        );
      }
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(_enabled(tester, 'change-role-save'), isFalse);

      await _tapKey(tester, 'role-option-manager');
      expect(_enabled(tester, 'change-role-save'), isTrue);
    });

    testWidgets('saving changes the role and says so', (tester) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
      );
      final u = h.world.users;
      await _openRole(tester, u.yacine.id);
      await _tapKey(tester, 'role-option-manager');
      await _tapKey(tester, 'change-role-save');

      expect(find.text('Role for Yacine'), findsNothing);
      expect(find.text('Role updated'), findsOneWidget);
      expect(_in(_row(u.yacine.id), 'Manager'), findsOneWidget);
      expect(
        h.store
            .findMembership(h.world.teams.finalYearProject.id, u.yacine.id)!
            .role,
        Role.manager,
      );
    });

    testWidgets('your own row has no "Remove from team"', (tester) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.studyGroup,
      );
      await _openRole(tester, h.world.users.amina.id);

      expect(find.text('Role for Amina'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('change-role-remove')),
        findsNothing,
      );
    });

    testWidgets('demoting yourself warns, then drops what you may do', (
      tester,
    ) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.studyGroup,
      );
      await _openRole(tester, h.world.users.amina.id);
      expect(
        find.byKey(const ValueKey<String>('change-role-self-note')),
        findsNothing,
      );

      await _tapKey(tester, 'role-option-manager');
      expect(
        find.byKey(const ValueKey<String>('change-role-self-note')),
        findsOneWidget,
      );

      await _tapKey(tester, 'change-role-save');

      expect(h.container.read(activeRoleProvider), Role.manager);
      expect(
        find.byKey(const ValueKey<String>('team-invite-link')),
        findsNothing,
      );
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
    });

    testWidgets('while saving: loading button, no way to save twice', (
      tester,
    ) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
        controls: MockControls(latency: Duration.zero),
      );
      await _openRole(tester, h.world.users.yacine.id);
      await _tapKey(tester, 'role-option-manager');
      h.controls.latency = const Duration(milliseconds: 300);

      await tester.tap(find.byKey(const ValueKey<String>('change-role-save')));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(_enabled(tester, 'change-role-save'), isFalse);

      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Role updated'), findsOneWidget);
    });

    testWidgets('a network failure stays in the sheet and can be retried', (
      tester,
    ) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
      );
      await _openRole(tester, h.world.users.yacine.id);
      await _tapKey(tester, 'role-option-manager');

      h.controls.failNext();
      await _tapKey(tester, 'change-role-save');
      expect(find.text('Role for Yacine'), findsOneWidget);
      expect(find.text(_networkMessage), findsOneWidget);

      await _tapKey(tester, 'change-role-save');
      expect(find.text('Role for Yacine'), findsNothing);
      expect(find.text('Role updated'), findsOneWidget);
    });

    testWidgets('someone else removed them first: refreshes and says so', (
      tester,
    ) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
      );
      final u = h.world.users;
      await _openRole(tester, u.yacine.id);
      await _tapKey(tester, 'role-option-manager');

      h.store.removeMember(h.world.teams.finalYearProject.id, u.yacine.id);
      await _tapKey(tester, 'change-role-save');

      expect(
        find.text(
          'That person is no longer in the team. The list was refreshed.',
        ),
        findsOneWidget,
      );
      expect(_row(u.yacine.id), findsNothing);
    });

    testWidgets(
      'your own role changed meanwhile: not allowed, list refreshed',
      (tester) async {
        final h = await _pumpMembers(
          tester,
          who: (u) => u.amina,
          team: (t) => t.studyGroup,
        );
        final u = h.world.users;
        await _openRole(tester, u.yacine.id);
        await _tapKey(tester, 'role-option-manager');

        h.store.changeRole(
          h.world.teams.studyGroup.id,
          u.amina.id,
          Role.manager,
        );
        await _tapKey(tester, 'change-role-save');

        expect(find.text('You are not allowed to do this.'), findsOneWidget);
        expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
      },
    );

    testWidgets('the repository still stops the last Admin: guard opens', (
      tester,
    ) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.studyGroup,
      );
      final u = h.world.users;
      await _openRole(tester, u.amina.id);
      await _tapKey(tester, 'role-option-manager');

      // The other Admin steps down behind the screen's back.
      h.store.changeRole(h.world.teams.studyGroup.id, u.ines.id, Role.member);
      await _tapKey(tester, 'change-role-save');

      expect(find.text('A team needs at least one Admin'), findsOneWidget);
      expect(_in(_row(u.amina.id), 'Admin'), findsOneWidget);
    });
  });

  group('screen 047: the only Admin', () {
    testWidgets('their row opens the guard, not the role sheet', (
      tester,
    ) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
      );
      await _openRole(tester, h.world.users.amina.id);

      expect(find.text('A team needs at least one Admin'), findsOneWidget);
      expect(
        find.text('Make another member an Admin first, then try again.'),
        findsOneWidget,
      );
      expect(find.text('Role for Amina'), findsNothing);
    });

    testWidgets('"Make someone else an Admin" shows a hint to pick a member', (
      tester,
    ) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
      );
      await _openRole(tester, h.world.users.amina.id);
      await _tapKey(tester, 'last-admin-choose');

      expect(find.text('A team needs at least one Admin'), findsNothing);
      expect(find.text('Tap a member to make them an Admin.'), findsOneWidget);

      // The hint leads somewhere: the same list, a Member, an Admin.
      await _openRole(tester, h.world.users.sara.id);
      await _tapKey(tester, 'role-option-admin');
      await _tapKey(tester, 'change-role-save');
      expect(_in(_row(h.world.users.sara.id), 'Admin'), findsOneWidget);
      expect(find.text('Only Admin'), findsNothing);
    });

    testWidgets('"Got it" closes the guard with no hint', (tester) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
      );
      await _openRole(tester, h.world.users.amina.id);
      await _tapKey(tester, 'last-admin-dismiss');

      expect(find.text('A team needs at least one Admin'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('choose-new-admin-hint')),
        findsNothing,
      );
    });
  });

  group('screen 051: remove a member', () {
    Future<TeamsHarness> openRemove(WidgetTester tester) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
      );
      await _openRole(tester, h.world.users.yacine.id);
      await _tapKey(tester, 'change-role-remove');
      return h;
    }

    testWidgets('asks first and says that tasks are kept', (tester) async {
      await openRemove(tester);

      expect(find.text('Remove Yacine from the team?'), findsOneWidget);
      expect(
        find.text('Yacine will lose access to this team.'),
        findsOneWidget,
      );
      expect(
        find.text('Tasks they own or are assigned to are not changed.'),
        findsOneWidget,
      );
      expect(find.text('Role for Yacine'), findsNothing);
    });

    testWidgets('the safe answer is the primary button', (tester) async {
      await openRemove(tester);

      final keep = tester.widget<AppButton>(
        find.byKey(const ValueKey<String>('remove-member-keep')),
      );
      final remove = tester.widget<AppButton>(
        find.byKey(const ValueKey<String>('remove-member-confirm')),
      );
      expect(keep.variant, AppButtonVariant.primary);
      expect(remove.variant, AppButtonVariant.secondary);
    });

    testWidgets('"Keep in team" changes nothing', (tester) async {
      final h = await openRemove(tester);
      await _tapKey(tester, 'remove-member-keep');

      expect(find.text('Remove Yacine from the team?'), findsNothing);
      expect(_row(h.world.users.yacine.id), findsOneWidget);
      expect(find.text('4 members'), findsOneWidget);
    });

    testWidgets('removing takes only the membership and says so', (
      tester,
    ) async {
      final h = await openRemove(tester);
      final u = h.world.users;
      await _tapKey(tester, 'remove-member-confirm');

      expect(find.text('Member removed'), findsOneWidget);
      expect(_row(u.yacine.id), findsNothing);
      expect(find.text('3 members'), findsOneWidget);
      expect(
        h.store.findMembership(h.world.teams.finalYearProject.id, u.yacine.id),
        isNull,
      );
      expect(
        h.store.findMembership(h.world.teams.studyGroup.id, u.yacine.id),
        isNotNull,
      );
    });

    testWidgets('a network failure stays in the sheet and can be retried', (
      tester,
    ) async {
      final h = await openRemove(tester);

      h.controls.failNext();
      await _tapKey(tester, 'remove-member-confirm');
      expect(find.text('Remove Yacine from the team?'), findsOneWidget);
      expect(find.text(_networkMessage), findsOneWidget);
      expect(_row(h.world.users.yacine.id), findsOneWidget);

      await _tapKey(tester, 'remove-member-confirm');
      expect(find.text('Member removed'), findsOneWidget);
      expect(_row(h.world.users.yacine.id), findsNothing);
    });

    testWidgets('already gone: refreshes and says so', (tester) async {
      final h = await openRemove(tester);
      h.store.removeMember(
        h.world.teams.finalYearProject.id,
        h.world.users.yacine.id,
      );
      await _tapKey(tester, 'remove-member-confirm');

      expect(
        find.text(
          'That person is no longer in the team. The list was refreshed.',
        ),
        findsOneWidget,
      );
      expect(_row(h.world.users.yacine.id), findsNothing);
    });
  });

  group('Arabic (screens 099, 100, 104)', () {
    final ar = AppLocalizationsAr();

    testWidgets('shows Arabic copy in right-to-left order', (tester) async {
      await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.studyGroup,
        locale: const Locale('ar'),
      );

      expect(find.text(ar.teams_membersTitle), findsOneWidget);
      expect(find.text(ar.teams_membersHeading), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text(ar.teams_membersTitle))),
        TextDirection.rtl,
      );
    });

    testWidgets('mixed Arabic and Latin names do not break the row', (
      tester,
    ) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.studyGroup,
        locale: const Locale('ar'),
        size: const Size(320, 568),
        textScale: 2,
      );

      expect(find.text('إيناس Hamdi'), findsOneWidget);
      expect(_row(h.world.users.ines.id), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the role sheet and the remove sheet fit at text scale 2', (
      tester,
    ) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
        locale: const Locale('ar'),
        size: const Size(320, 568),
        textScale: 2,
      );
      await _openRole(tester, h.world.users.yacine.id);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('change-role-remove')),
      );
      await _tapKey(tester, 'change-role-remove');
      expect(find.text(ar.teams_removeFromTeam), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  group('layout and accessibility', () {
    for (final locale in <Locale>[const Locale('en'), const Locale('ar')]) {
      for (final scale in <double>[1, 2]) {
        testWidgets(
          '${locale.languageCode}, 320x568 at text scale $scale: no overflow',
          (tester) async {
            await _pumpMembers(
              tester,
              who: (u) => u.amina,
              team: (t) => t.finalYearProject,
              size: const Size(320, 568),
              textScale: scale,
              locale: locale,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('tap targets and labels on the list and the sheet', (
      tester,
    ) async {
      final h = await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
      );
      final handle = tester.ensureSemantics();
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      await _openRole(tester, h.world.users.yacine.id);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('a row is read as name, you, role, only Admin', (tester) async {
      await _pumpMembers(
        tester,
        who: (u) => u.amina,
        team: (t) => t.finalYearProject,
      );
      final handle = tester.ensureSemantics();

      expect(
        find.bySemanticsLabel('Amina. You. Admin. Only Admin'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Yacine. Member'), findsOneWidget);
      handle.dispose();
    });
  });
}
