import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/router/route_guard.dart';
import 'package:tandem/core/router/route_names.dart';

const _user = CurrentUser(
  id: 'u1',
  email: 'amina@tandem.example',
  fullName: 'Amina',
  language: 'en',
);

const _out = AuthState.signedOut();
const _in = AuthState.signedIn(_user);

const _unresolved = ActiveTeamState.unresolved();
const _none = ActiveTeamState.none();

ActiveTeamState _selected(Role role, {String id = 'a'}) =>
    ActiveTeamState.selected(teamId: id, role: role, teamName: 'Team');

typedef _Case = ({
  String name,
  AuthState auth,
  ActiveTeamState team,
  String location,
  String? expected,
});

void main() {
  final cases = <_Case>[
    // 1. public routes
    for (final path in <String>[
      RouteNames.splash,
      RouteNames.onboarding,
      RouteNames.privacy,
      RouteNames.privacyPolicy,
      RouteNames.language,
      RouteNames.signIn,
      RouteNames.signUp,
      RouteNames.resetPassword,
      RouteNames.checkEmail,
      RouteNames.newPassword,
    ])
      (
        name: 'signed out may open $path',
        auth: _out,
        team: _unresolved,
        location: path,
        expected: null,
      ),
    for (final path in <String>[
      RouteNames.splash,
      RouteNames.onboarding,
      RouteNames.privacy,
      RouteNames.privacyPolicy,
      RouteNames.language,
    ])
      (
        name: 'signed in may still open $path',
        auth: _in,
        team: _unresolved,
        location: path,
        expected: null,
      ),
    for (final path in <String>[
      RouteNames.signIn,
      RouteNames.signUp,
      RouteNames.resetPassword,
      RouteNames.checkEmail,
      RouteNames.newPassword,
    ])
      (
        name: 'signed in is sent home from $path',
        auth: _in,
        team: _selected(Role.member),
        location: path,
        expected: RouteNames.home,
      ),

    // 2. signed out
    for (final path in <String>[
      RouteNames.home,
      RouteNames.newTask,
      RouteNames.board('a'),
      RouteNames.allowReminders,
      RouteNames.editProfile,
      RouteNames.feedback,
      RouteNames.changePassword,
      RouteNames.alerts,
      RouteNames.teamGate,
      RouteNames.teamSetup,
      RouteNames.joinTeam,
      RouteNames.joinedTeam('a'),
      RouteNames.teamSwitcher,
      RouteNames.teamMembers('a'),
      RouteNames.rolesInfo,
      RouteNames.invite('a'),
      RouteNames.teamSettings('a'),
    ])
      (
        name: 'signed out is sent to sign-in from $path',
        auth: _out,
        team: _unresolved,
        location: path,
        expected: RouteNames.signIn,
      ),

    // 3. team not loaded yet
    for (final path in <String>[
      RouteNames.home,
      RouteNames.newTask,
      RouteNames.board('a'),
      RouteNames.teamMembers('a'),
      RouteNames.rolesInfo,
      RouteNames.invite('a'),
      RouteNames.teamSettings('a'),
    ])
      (
        name: 'unresolved team: $path goes to the gate',
        auth: _in,
        team: _unresolved,
        location: path,
        expected: RouteNames.teamGate,
      ),

    // 4. no team
    for (final path in <String>[
      RouteNames.home,
      RouteNames.newTask,
      RouteNames.board('a'),
      RouteNames.teamMembers('a'),
      RouteNames.rolesInfo,
      RouteNames.invite('a'),
      RouteNames.teamSettings('a'),
    ])
      (
        name: 'no team: $path goes to team setup',
        auth: _in,
        team: _none,
        location: path,
        expected: RouteNames.teamSetup,
      ),

    // 6. account-level screens need sign-in only
    for (final team in <ActiveTeamState>[_unresolved, _none])
      for (final path in <String>[
        RouteNames.allowReminders,
        RouteNames.editProfile,
        RouteNames.feedback,
        RouteNames.changePassword,
        RouteNames.alerts,
        RouteNames.teamGate,
        RouteNames.teamSetup,
        RouteNames.joinTeam,
        RouteNames.joinedTeam('a'),
        RouteNames.teamSwitcher,
      ])
        (
          name: 'signed in, ${team.status.name}: $path is open',
          auth: _in,
          team: team,
          location: path,
          expected: null,
        ),

    // team screens with a team
    for (final role in Role.values)
      for (final path in <String>[
        RouteNames.home,
        RouteNames.newTask,
        RouteNames.board('a'),
        RouteNames.teamMembers('a'),
        RouteNames.rolesInfo,
      ])
        (
          name: '${role.apiValue} may open $path',
          auth: _in,
          team: _selected(role),
          location: path,
          expected: null,
        ),

    // 5. role-gated screens
    (
      name: 'admin may invite',
      auth: _in,
      team: _selected(Role.admin),
      location: RouteNames.invite('a'),
      expected: null,
    ),
    (
      name: 'manager may not invite',
      auth: _in,
      team: _selected(Role.manager),
      location: RouteNames.invite('a'),
      expected: RouteNames.teamMembers('a'),
    ),
    (
      name: 'member may not invite',
      auth: _in,
      team: _selected(Role.member),
      location: RouteNames.invite('a'),
      expected: RouteNames.teamMembers('a'),
    ),
    (
      name: 'admin may edit team settings',
      auth: _in,
      team: _selected(Role.admin),
      location: RouteNames.teamSettings('a'),
      expected: null,
    ),
    (
      name: 'manager may not edit team settings',
      auth: _in,
      team: _selected(Role.manager),
      location: RouteNames.teamSettings('a'),
      expected: RouteNames.teamMembers('a'),
    ),
    (
      name: 'member may not edit team settings',
      auth: _in,
      team: _selected(Role.member),
      location: RouteNames.teamSettings('a'),
      expected: RouteNames.teamMembers('a'),
    ),
    (
      name: 'admin of another team may not invite for this one',
      auth: _in,
      team: _selected(Role.admin),
      location: RouteNames.invite('b'),
      expected: RouteNames.teamMembers('b'),
    ),

    // location details
    (
      name: 'a query string does not matter',
      auth: _out,
      team: _unresolved,
      location: '${RouteNames.signIn}?from=home',
      expected: null,
    ),
    (
      name: 'a trailing slash does not matter',
      auth: _in,
      team: _none,
      location: '${RouteNames.home}/',
      expected: RouteNames.teamSetup,
    ),
    (
      name: 'an unknown screen is open to a signed-in person',
      auth: _in,
      team: _none,
      location: '/nowhere',
      expected: null,
    ),
    (
      name: 'an unknown screen needs sign-in',
      auth: _out,
      team: _unresolved,
      location: '/nowhere',
      expected: RouteNames.signIn,
    ),
  ];

  for (final c in cases) {
    test(c.name, () {
      expect(
        redirectFor(auth: c.auth, team: c.team, location: c.location),
        c.expected,
      );
    });
  }

  group('after signing in (U-09)', () {
    for (final path in <String>[
      RouteNames.signIn,
      RouteNames.signUp,
      RouteNames.resetPassword,
    ]) {
      test('$path goes to the reminders prompt when it was never shown', () {
        expect(
          redirectFor(
            auth: _in,
            team: _unresolved,
            location: path,
            reminderPromptSeen: false,
          ),
          RouteNames.allowReminders,
        );
      });

      test('$path goes home once the prompt was shown', () {
        expect(
          redirectFor(
            auth: _in,
            team: _unresolved,
            location: path,
            reminderPromptSeen: true,
          ),
          RouteNames.home,
        );
      });
    }

    test('the reminders prompt itself is let through when signed in', () {
      expect(
        redirectFor(
          auth: _in,
          team: _unresolved,
          location: RouteNames.allowReminders,
          reminderPromptSeen: false,
        ),
        isNull,
      );
    });

    test('signed out people still go to sign-in from the prompt', () {
      expect(
        redirectFor(
          auth: _out,
          team: _unresolved,
          location: RouteNames.allowReminders,
          reminderPromptSeen: false,
        ),
        RouteNames.signIn,
      );
    });
  });

  test('a redirect target is never redirected again', () {
    // Following redirects must end: no loops for any combination.
    const targets = <String>[
      RouteNames.signIn,
      RouteNames.home,
      RouteNames.teamGate,
      RouteNames.teamSetup,
    ];
    final states = <ActiveTeamState>[
      _unresolved,
      _none,
      _selected(Role.member),
    ];
    for (final auth in <AuthState>[_out, _in]) {
      for (final team in states) {
        for (final start in targets) {
          var location = start;
          for (var hops = 0; hops < 5; hops++) {
            final next = redirectFor(
              auth: auth,
              team: team,
              location: location,
            );
            if (next == null) break;
            location = next;
          }
          expect(
            redirectFor(auth: auth, team: team, location: location),
            isNull,
            reason: 'loop from $start',
          );
        }
      }
    }
  });
}
