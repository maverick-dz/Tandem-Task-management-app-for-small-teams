import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/features/teams/presentation/screens/team_setup_screen.dart';
import 'package:tandem/features/teams/presentation/state/team_setup_controller.dart';
import 'package:tandem/l10n/app_localizations_ar.dart';

import 'teams_test_harness.dart';

TeamSetupState _setupState(WidgetTester tester) => tester
    .element(
      find.descendant(
        of: find.byType(TeamSetupScreen),
        matching: find.byType(Scaffold),
      ),
    )
    .read<TeamSetupCubit>()
    .state;

const _networkMessage = 'No connection. Check your network and try again.';
const _nameError = 'Enter a team name (1 to 80 characters).';

Finder get _nameKey => find.byKey(const ValueKey<String>('team-setup-name'));
Finder get _nameField =>
    find.descendant(of: _nameKey, matching: find.byType(TextField));

String _typed(WidgetTester tester) =>
    tester.widget<TextField>(_nameField).controller!.text;

Future<void> _create(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Create team'));
  await tester.tap(find.text('Create team'));
  await tester.pumpAndSettle();
}

void main() {
  group('screen 005', () {
    testWidgets('shows the heading, both modes, four purposes and the note', (
      tester,
    ) async {
      await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
      );

      expect(find.text('Set up your team'), findsOneWidget);
      expect(
        find.text(
          'Create a team, or join one with a code a teammate sent you.',
        ),
        findsOneWidget,
      );
      expect(find.text('Create a team'), findsOneWidget);
      expect(find.text('Join with a code'), findsOneWidget);
      expect(find.text('Team name'), findsOneWidget);
      expect(find.text('What is the team for?'), findsOneWidget);
      for (final purpose in <String>[
        'Student project',
        'Small business',
        'Volunteer group',
        'Other',
      ]) {
        expect(find.text(purpose), findsOneWidget);
      }
      expect(
        find.text(
          'You will be the Admin. Add people and set their roles next.',
        ),
        findsOneWidget,
      );
      expect(find.text('Create team'), findsOneWidget);
      // Nothing to go back to: the back button is hidden.
      expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
      // The default purpose is "other".
      expect(_setupState(tester).purpose, TeamPurpose.other);
    });

    testWidgets('tapping a purpose selects it', (tester) async {
      await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
      );

      await tester.tap(find.text('Student project'));
      await tester.pump();
      expect(_setupState(tester).purpose, TeamPurpose.studentProject);
      await tester.tap(find.text('Volunteer group'));
      await tester.pump();
      expect(_setupState(tester).purpose, TeamPurpose.volunteerGroup);
    });

    testWidgets('an empty name shows the message and creates nothing', (
      tester,
    ) async {
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
      );

      await _create(tester);

      expect(find.text(_nameError), findsOneWidget);
      expect(find.text('home-page'), findsNothing);
      expect(h.store.teamsOf(h.world.users.omar.id), isEmpty);
    });

    testWidgets('a name of 81 characters shows the message', (tester) async {
      await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
      );

      await tester.enterText(_nameKey, 'a' * 81);
      await _create(tester);

      expect(find.text(_nameError), findsOneWidget);
    });

    testWidgets('typing again removes the message', (tester) async {
      await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
      );

      await _create(tester);
      expect(find.text(_nameError), findsOneWidget);

      await tester.enterText(_nameKey, 'S');
      await tester.pump();
      expect(find.text(_nameError), findsNothing);
    });

    testWidgets('creates the team, makes it active and opens home', (
      tester,
    ) async {
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
      );

      await tester.enterText(_nameKey, '  Studio 4 Capstone ');
      await tester.tap(find.text('Student project'));
      await tester.pump();
      await _create(tester);

      expect(find.text('home-page'), findsOneWidget);
      final mine = h.store.teamsOf(h.world.users.omar.id);
      expect(mine, hasLength(1));
      expect(mine.single.team.name, 'Studio 4 Capstone');
      expect(mine.single.team.purpose, TeamPurpose.studentProject);
      expect(mine.single.membership.role, Role.admin);

      final active = h.activeTeamCubit.state;
      expect(active.status, ActiveTeamStatus.selected);
      expect(active.teamId, mine.single.team.id);
      expect(active.role, Role.admin);
    });

    testWidgets('the default purpose is saved when none is chosen', (
      tester,
    ) async {
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
      );

      await tester.enterText(_nameKey, 'Study');
      await _create(tester);

      expect(
        h.store.teamsOf(h.world.users.omar.id).single.team.purpose,
        TeamPurpose.other,
      );
    });

    testWidgets('a network failure shows a banner and keeps the form', (
      tester,
    ) async {
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
        controls: MockControls(latency: Duration.zero, failNetwork: true),
      );

      await tester.enterText(_nameKey, 'Study');
      await tester.tap(find.text('Small business'));
      await tester.pump();
      await _create(tester);

      expect(find.text(_networkMessage), findsOneWidget);
      expect(find.text('home-page'), findsNothing);
      expect(_typed(tester), 'Study');
      expect(_setupState(tester).purpose, TeamPurpose.smallBusiness);
      expect(h.store.teamsOf(h.world.users.omar.id), isEmpty);

      // The connection comes back: the same form works.
      h.controls.failNetwork = false;
      await _create(tester);
      expect(find.text('home-page'), findsOneWidget);
      expect(h.store.teamsOf(h.world.users.omar.id), hasLength(1));
    });

    // Regression for lesson 1: a banner above the field must not make the field
    // lose its state, so text typed after the banner appears is kept.
    testWidgets('the name field keeps working after the banner appears', (
      tester,
    ) async {
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
      );

      h.controls.failNext();
      await tester.enterText(_nameKey, 'Study');
      await _create(tester);
      expect(find.text(_networkMessage), findsOneWidget);

      await tester.enterText(_nameKey, 'Study group');
      await tester.pump();
      // Typing removed the banner, which sat above the field.
      expect(find.text(_networkMessage), findsNothing);
      expect(_typed(tester), 'Study group');

      await _create(tester);
      expect(find.text('home-page'), findsOneWidget);
      expect(
        h.store.teamsOf(h.world.users.omar.id).single.team.name,
        'Study group',
      );
    });

    testWidgets('while creating: loading button, disabled field, no double', (
      tester,
    ) async {
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
        controls: MockControls(latency: const Duration(milliseconds: 300)),
      );

      await tester.enterText(_nameKey, 'Study');
      await tester.tap(find.text('Create team'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(tester.widget<TextField>(_nameField).enabled, isFalse);

      // The button is disabled while loading: a second tap does nothing.
      await tester.tap(find.byType(CircularProgressIndicator));
      await tester.pump();

      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('home-page'), findsOneWidget);
      expect(h.store.teamsOf(h.world.users.omar.id), hasLength(1));
    });

    testWidgets('"Join with a code" opens the join screen', (tester) async {
      await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
      );

      await tester.tap(find.text('Join with a code'));
      await tester.pumpAndSettle();
      expect(find.text('join-page'), findsOneWidget);
    });

    testWidgets('the back button shows when opened from another screen', (
      tester,
    ) async {
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSwitcher,
        signInAs: (u) => u.amina,
      );
      expect(find.text('switcher-page'), findsOneWidget);

      h.pushTo(RouteNames.teamSetup);
      await tester.pumpAndSettle();
      expect(find.text('Set up your team'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.text('switcher-page'), findsOneWidget);
    });

    testWidgets('someone signed out is sent to sign-in', (tester) async {
      await pumpTeams(tester, initialLocation: RouteNames.teamSetup);
      expect(find.text('sign-in-page'), findsOneWidget);
    });
  });

  group('Arabic (screen 073)', () {
    final ar = AppLocalizationsAr();

    testWidgets('shows Arabic copy in right-to-left order', (tester) async {
      await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
        locale: const Locale('ar'),
      );

      expect(find.text(ar.teams_setupTitle), findsOneWidget);
      expect(find.text(ar.teams_setupSubtitle), findsOneWidget);
      expect(find.text(ar.teams_setupAdminNote), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text(ar.teams_setupTitle))),
        TextDirection.rtl,
      );
      // The first chip sits at the start, which is the right-hand side.
      final create = tester.getTopLeft(find.text(ar.teams_createModeLabel));
      final join = tester.getTopLeft(find.text(ar.teams_joinModeLabel));
      expect(create.dx, greaterThan(join.dx));
    });

    testWidgets('creates a team with an Arabic name', (tester) async {
      final h = await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
        locale: const Locale('ar'),
      );

      await tester.enterText(_nameKey, 'فريق مشروع التخرج');
      await tester.tap(find.text(ar.teams_createAction));
      await tester.pumpAndSettle();

      expect(find.text('home-page'), findsOneWidget);
      expect(
        h.store.teamsOf(h.world.users.omar.id).single.team.name,
        'فريق مشروع التخرج',
      );
    });
  });

  group('layout and accessibility', () {
    for (final scale in <double>[1, 2]) {
      testWidgets('320x568 at text scale $scale: no overflow', (tester) async {
        await pumpTeams(
          tester,
          initialLocation: RouteNames.teamSetup,
          signInAs: (u) => u.omar,
          size: const Size(320, 568),
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        // The primary action stays reachable.
        expect(find.text('Create team'), findsOneWidget);
      });

      testWidgets('Arabic, 320x568 at text scale $scale: no overflow', (
        tester,
      ) async {
        await pumpTeams(
          tester,
          initialLocation: RouteNames.teamSetup,
          signInAs: (u) => u.omar,
          size: const Size(320, 568),
          textScale: scale,
          locale: const Locale('ar'),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a wide screen keeps the content in a centred column', (
      tester,
    ) async {
      await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
        size: const Size(1000, 800),
      );
      final width = tester.getSize(_nameKey).width;
      expect(width, lessThanOrEqualTo(520));
    });

    testWidgets('meets the tap target and label guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
      );
      // Tap targets are 44 points (AppSpacing.minTap), so the iOS guideline.
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('the heading, chips and button are announced', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpTeams(
        tester,
        initialLocation: RouteNames.teamSetup,
        signInAs: (u) => u.omar,
      );

      expect(find.bySemanticsLabel('Set up your team'), findsOneWidget);
      expect(find.bySemanticsLabel('Create team'), findsOneWidget);
      expect(find.bySemanticsLabel('Join with a code'), findsOneWidget);
      for (final purpose in <String>[
        'Student project',
        'Small business',
        'Volunteer group',
        'Other',
      ]) {
        expect(find.bySemanticsLabel(purpose), findsOneWidget);
      }
      handle.dispose();
    });
  });
}
