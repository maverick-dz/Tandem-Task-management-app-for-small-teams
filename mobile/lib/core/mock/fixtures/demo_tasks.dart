import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/mock/fixtures/demo_teams.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_store.dart';

/// Seeds demo tasks across the sample teams.
void seedDemoTasks(MockStore store, DemoUsers u, DemoTeams t) {
  final taskIds = MockIdGenerator(seed: 20261129);
  final now = store.clock.now().toLocal();
  DateTime day(int offset, {int hour = 17, int minute = 0}) =>
      DateTime(now.year, now.month, now.day + offset, hour, minute).toUtc();

  void add({
    required String teamId,
    required String title,
    required String assigneeId,
    required String createdById,
    required DateTime deadline,
    TaskStatus status = TaskStatus.todo,
    ReminderOffset reminder = ReminderOffset.oneDayBefore,
    String notes = '',
    int createdDaysAgo = 5,
    DateTime? completedAt,
  }) {
    store.addTask(
      id: taskIds.next(),
      teamId: teamId,
      title: title,
      notes: notes,
      assigneeId: assigneeId,
      createdById: createdById,
      deadline: deadline,
      reminderOffset: reminder,
      status: status,
      createdAt: day(-createdDaysAgo, hour: 10),
      completedAt: completedAt,
    );
  }

  final fyp = t.finalYearProject.id;

  add(
    teamId: fyp,
    title: 'Send consent forms',
    assigneeId: u.amina.id,
    createdById: u.sara.id,
    deadline: day(-2),
    status: TaskStatus.todo,
  );
  add(
    teamId: fyp,
    title: 'Book the presentation room',
    assigneeId: u.sara.id,
    createdById: u.amina.id,
    deadline: day(1),
    status: TaskStatus.todo,
  );
  add(
    teamId: fyp,
    title: 'Literature review summary',
    assigneeId: u.karim.id,
    createdById: u.sara.id,
    deadline: day(3),
    status: TaskStatus.todo,
  );
  add(
    teamId: fyp,
    title: 'Budget sheet',
    assigneeId: u.yacine.id,
    createdById: u.amina.id,
    deadline: day(4),
    status: TaskStatus.todo,
  );
  add(
    teamId: fyp,
    title: 'Print the poster',
    assigneeId: u.yacine.id,
    createdById: u.sara.id,
    deadline: day(6),
    status: TaskStatus.todo,
  );
  add(
    teamId: fyp,
    title: 'Draft survey questions',
    notes: 'Prepare the first version of the shared survey.',
    assigneeId: u.amina.id,
    createdById: u.sara.id,
    deadline: day(5),
    status: TaskStatus.inProgress,
    createdDaysAgo: 8,
  );
  add(
    teamId: fyp,
    title: 'Interview schedule',
    assigneeId: u.amina.id,
    createdById: u.sara.id,
    deadline: day(4),
    status: TaskStatus.inProgress,
  );
  add(
    teamId: fyp,
    title: 'Slide deck outline',
    assigneeId: u.sara.id,
    createdById: u.amina.id,
    deadline: day(5),
    status: TaskStatus.inProgress,
  );

  add(
    teamId: fyp,
    title: 'Find five sources',
    assigneeId: u.amina.id,
    createdById: u.sara.id,
    deadline: day(-1),
    status: TaskStatus.done,
    completedAt: day(-1, hour: 14, minute: 20),
  );
  add(
    teamId: fyp,
    title: 'Prepare survey introduction',
    assigneeId: u.amina.id,
    createdById: u.sara.id,
    deadline: day(-3),
    status: TaskStatus.done,
    completedAt: day(-3, hour: 11, minute: 15),
  );
  add(
    teamId: fyp,
    title: 'Review ethics checklist',
    assigneeId: u.amina.id,
    createdById: u.amina.id,
    deadline: day(-4),
    status: TaskStatus.done,
    completedAt: day(-4, hour: 16, minute: 5),
  );
  add(
    teamId: fyp,
    title: 'Prepare project brief',
    assigneeId: u.sara.id,
    createdById: u.amina.id,
    deadline: day(-2),
    status: TaskStatus.done,
    completedAt: day(-2, hour: 15, minute: 30),
  );
  add(
    teamId: fyp,
    title: 'Confirm room equipment',
    assigneeId: u.sara.id,
    createdById: u.amina.id,
    deadline: day(-3),
    status: TaskStatus.done,
    completedAt: day(-3, hour: 10, minute: 40),
  );
  add(
    teamId: fyp,
    title: 'Review presentation outline',
    assigneeId: u.sara.id,
    createdById: u.sara.id,
    deadline: day(-5),
    status: TaskStatus.done,
    completedAt: day(-5, hour: 17, minute: 10),
  );
  add(
    teamId: fyp,
    title: 'Collect team availability',
    assigneeId: u.sara.id,
    createdById: u.amina.id,
    deadline: day(-6),
    status: TaskStatus.done,
    completedAt: day(-6, hour: 9, minute: 50),
  );
  add(
    teamId: fyp,
    title: 'Pick the topic',
    assigneeId: u.karim.id,
    createdById: u.amina.id,
    deadline: day(-2),
    status: TaskStatus.done,
    completedAt: day(-2, hour: 17, minute: 40),
  );
  add(
    teamId: fyp,
    title: 'Check source citations',
    assigneeId: u.karim.id,
    createdById: u.sara.id,
    deadline: day(-4),
    status: TaskStatus.done,
    completedAt: day(-4, hour: 13, minute: 25),
  );
  add(
    teamId: fyp,
    title: 'Format the bibliography',
    assigneeId: u.karim.id,
    createdById: u.sara.id,
    deadline: day(-5),
    status: TaskStatus.done,
    completedAt: day(-5, hour: 18, minute: 0),
  );
  add(
    teamId: fyp,
    title: 'Draft budget estimates',
    assigneeId: u.yacine.id,
    createdById: u.amina.id,
    deadline: day(-2),
    status: TaskStatus.done,
    completedAt: day(-2, hour: 12, minute: 10),
  );
  add(
    teamId: fyp,
    title: 'Compare printing prices',
    assigneeId: u.yacine.id,
    createdById: u.sara.id,
    deadline: day(-4),
    status: TaskStatus.done,
    completedAt: day(-4, hour: 15, minute: 45),
  );

  final cafe = t.cafeAtlas.id;
  add(
    teamId: cafe,
    title: 'Order espresso beans',
    assigneeId: u.amina.id,
    createdById: u.sara.id,
    deadline: day(1),
    status: TaskStatus.inProgress,
  );
  add(
    teamId: cafe,
    title: 'Clean grinder calibration',
    assigneeId: u.karim.id,
    createdById: u.amina.id,
    deadline: day(2),
    status: TaskStatus.todo,
  );
  add(
    teamId: cafe,
    title: 'Update weekend menu board',
    assigneeId: u.lina.id,
    createdById: u.sara.id,
    deadline: day(-1),
    status: TaskStatus.done,
    completedAt: day(-1, hour: 16, minute: 0),
  );

  final cleanup = t.neighbourhoodCleanup.id;
  add(
    teamId: cleanup,
    title: 'Bring gloves and waste bags',
    assigneeId: u.nadir.id,
    createdById: u.lina.id,
    deadline: day(1),
    status: TaskStatus.inProgress,
  );
  add(
    teamId: cleanup,
    title: 'Coordinate pickup truck',
    assigneeId: u.amina.id,
    createdById: u.karim.id,
    deadline: day(2),
    status: TaskStatus.todo,
  );
  add(
    teamId: cleanup,
    title: 'Share street map with volunteers',
    assigneeId: u.lina.id,
    createdById: u.karim.id,
    deadline: day(-1),
    status: TaskStatus.done,
    completedAt: day(-1, hour: 11, minute: 30),
  );
}
