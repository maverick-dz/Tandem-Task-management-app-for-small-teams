import 'package:tandem/core/mock/fixtures/demo_alerts.dart';
import 'package:tandem/core/mock/fixtures/demo_tasks.dart';
import 'package:tandem/core/mock/fixtures/demo_teams.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_store.dart';

/// The people and teams of the demo, so tests and the demo can refer to them.
class DemoWorld {
  const DemoWorld({required this.users, required this.teams});

  final DemoUsers users;
  final DemoTeams teams;
}

/// Fills an empty [store] with the demo accounts, teams, alerts and tasks.
/// Call it once per store.
DemoWorld seedDemoFixtures(MockStore store) {
  final users = seedDemoUsers(store);
  final teams = seedDemoTeams(store, users);
  seedDemoAlerts(store, users, teams);
  seedDemoTasks(store, users, teams);
  return DemoWorld(users: users, teams: teams);
}
