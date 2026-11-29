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

const _tabs = <String>[
  RouteNames.home,
  RouteNames.tasks,
  RouteNames.progress,
  RouteNames.teamTab,
];

void main() {
  for (final tab in _tabs) {
    group('tab $tab', () {
      test('signed out goes to sign-in', () {
        expect(
          redirectFor(
            auth: const AuthState.signedOut(),
            team: const ActiveTeamState.unresolved(),
            location: tab,
          ),
          RouteNames.signIn,
        );
      });

      test('signed in, teams not loaded yet, goes to the gate', () {
        expect(
          redirectFor(
            auth: const AuthState.signedIn(_user),
            team: const ActiveTeamState.unresolved(),
            location: tab,
          ),
          RouteNames.teamGate,
        );
      });

      test('signed in with no team goes to team setup', () {
        expect(
          redirectFor(
            auth: const AuthState.signedIn(_user),
            team: const ActiveTeamState.none(),
            location: tab,
          ),
          RouteNames.teamSetup,
        );
      });

      test('signed in with a team may open it', () {
        expect(
          redirectFor(
            auth: const AuthState.signedIn(_user),
            team: const ActiveTeamState.selected(
              teamId: 'a',
              role: Role.member,
              teamName: 'Team',
            ),
            location: tab,
          ),
          isNull,
        );
      });
    });
  }

  test('the Team tab does not swallow the team setup routes', () {
    // /team is a tab, /team/setup is account-level: it needs sign-in only.
    expect(
      redirectFor(
        auth: const AuthState.signedIn(_user),
        team: const ActiveTeamState.none(),
        location: RouteNames.teamSetup,
      ),
      isNull,
    );
  });
}
