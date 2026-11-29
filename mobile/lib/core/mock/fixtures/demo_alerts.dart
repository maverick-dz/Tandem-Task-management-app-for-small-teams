import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/mock/fixtures/demo_teams.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_store.dart';

/// Eight alerts for Amina across her teams, mixed read and unread, covering
/// all six notification types, with a null actor, a null task, a weekly
/// summary with neither, and one older than a week. Sara and Nadir get a few
/// so switching accounts shows different data. Omar gets none.
///
/// Task ids are generated and point at no task, because the mock has no tasks.
/// The alerts screen must cope with a task that cannot be found.
void seedDemoAlerts(MockStore store, DemoUsers u, DemoTeams t) {
  final now = store.clock.now();
  DateTime ago({int days = 0, int hours = 0, int minutes = 0}) =>
      now.subtract(Duration(days: days, hours: hours, minutes: minutes));

  void alert({
    required String userId,
    required NotificationType type,
    required DateTime createdAt,
    String? teamId,
    String? taskId,
    String? actorId,
    bool read = false,
  }) {
    store.addNotification(
      userId: userId,
      type: type,
      teamId: teamId,
      taskId: taskId,
      actorId: actorId,
      createdAt: createdAt,
      readAt: read ? createdAt.add(const Duration(minutes: 20)) : null,
    );
  }

  // Amina.
  alert(
    userId: u.amina.id,
    type: NotificationType.taskAssigned,
    createdAt: ago(hours: 2),
    teamId: t.cafeAtlas.id,
    taskId: store.ids.next(),
    actorId: u.sara.id,
  );
  alert(
    userId: u.amina.id,
    type: NotificationType.taskReminder,
    createdAt: ago(hours: 5),
    teamId: t.finalYearProject.id,
    taskId: store.ids.next(),
  );
  alert(
    userId: u.amina.id,
    type: NotificationType.taskOverdue,
    createdAt: ago(days: 1),
    teamId: t.finalYearProject.id,
    taskId: store.ids.next(),
  );
  alert(
    userId: u.amina.id,
    type: NotificationType.taskCompleted,
    createdAt: ago(days: 2),
    teamId: t.finalYearProject.id,
    taskId: store.ids.next(),
    actorId: u.yacine.id,
    read: true,
  );
  alert(
    userId: u.amina.id,
    type: NotificationType.memberJoined,
    createdAt: ago(days: 3),
    teamId: t.studyGroup.id,
    actorId: u.nadir.id,
  );
  alert(
    userId: u.amina.id,
    type: NotificationType.weeklySummary,
    createdAt: ago(days: 5),
    teamId: t.finalYearProject.id,
    read: true,
  );
  alert(
    userId: u.amina.id,
    type: NotificationType.taskAssigned,
    createdAt: ago(days: 6),
    teamId: t.neighbourhoodCleanup.id,
    actorId: u.lina.id,
    read: true,
  );
  alert(
    userId: u.amina.id,
    type: NotificationType.taskCompleted,
    createdAt: ago(days: 10),
    teamId: t.cafeAtlas.id,
    taskId: store.ids.next(),
    actorId: u.karim.id,
    read: true,
  );

  // Sara.
  alert(
    userId: u.sara.id,
    type: NotificationType.taskCompleted,
    createdAt: ago(hours: 3),
    teamId: t.cafeAtlas.id,
    taskId: store.ids.next(),
    actorId: u.amina.id,
  );
  alert(
    userId: u.sara.id,
    type: NotificationType.memberJoined,
    createdAt: ago(days: 1, hours: 4),
    teamId: t.cafeAtlas.id,
    actorId: u.lina.id,
    read: true,
  );

  // Nadir, the member-only account.
  alert(
    userId: u.nadir.id,
    type: NotificationType.taskAssigned,
    createdAt: ago(hours: 4),
    teamId: t.neighbourhoodCleanup.id,
    taskId: store.ids.next(),
    actorId: u.karim.id,
  );
}
