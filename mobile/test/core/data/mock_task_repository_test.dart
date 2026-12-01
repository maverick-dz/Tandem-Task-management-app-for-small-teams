import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/data/task_repository.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/api_error.dart';

void main() {
  late ManualMockClock clock;
  late MockStore store;
  late DemoWorld world;
  late MockTaskRepository repo;

  setUp(() {
    clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
    store = MockStore(clock: clock, ids: MockIdGenerator());
    world = seedDemoFixtures(store);
    repo = MockTaskRepository(store: store, controls: MockControls.instant());
  });

  group('demo fixtures', () {
    test('Final-year project matches the MVP design counts', () async {
      final tasks = await repo.listTasks(
        userId: world.users.amina.id,
        teamId: world.teams.finalYearProject.id,
      );
      expect(tasks, hasLength(20));
      expect(tasks.where((t) => t.status == TaskStatus.done), hasLength(12));
      expect(
        tasks.where((t) => t.status == TaskStatus.inProgress),
        hasLength(3),
      );
      expect(tasks.where((t) => t.status == TaskStatus.todo), hasLength(5));
      expect(tasks.where((t) => t.isOverdue), hasLength(1));
      expect(tasks.where((t) => t.dueTomorrow), hasLength(1));
    });

    test(
      'Volunteers Oran starts empty for the new-team dashboard state',
      () async {
        final tasks = await repo.listTasks(
          userId: world.users.lina.id,
          teamId: world.teams.volunteersOran.id,
        );
        expect(tasks, isEmpty);
      },
    );
  });

  group('permissions and CRUD', () {
    test('Admin and Manager can create, update, and delete tasks', () async {
      final created = await repo.createTask(
        userId: world.users.sara.id,
        teamId: world.teams.finalYearProject.id,
        title: 'Write executive summary',
        notes: 'Keep it under 1 page',
        assigneeId: world.users.yacine.id,
        deadline: clock.now().add(const Duration(days: 2)),
        reminderOffset: ReminderOffset.oneHourBefore,
      );
      expect(created.title, 'Write executive summary');
      expect(created.assigneeName, 'Yacine');
      expect(created.reminderOffset, ReminderOffset.oneHourBefore);

      final updated = await repo.updateTask(
        userId: world.users.amina.id,
        taskId: created.id,
        title: 'Write final summary',
        notes: '',
        assigneeId: world.users.karim.id,
        deadline: clock.now().add(const Duration(days: 3)),
        reminderOffset: ReminderOffset.onTheDay,
      );
      expect(updated.title, 'Write final summary');
      expect(updated.assigneeName, 'Karim');
      expect(updated.version, 2);

      await repo.deleteTask(userId: world.users.sara.id, taskId: created.id);
      await expectLater(
        repo.getTask(userId: world.users.amina.id, taskId: created.id),
        throwsA(
          isA<ApiError>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.taskNotFound,
          ),
        ),
      );
    });

    test('Member cannot create, edit, or delete tasks', () async {
      final cleanupTasks = await repo.listTasks(
        userId: world.users.nadir.id,
        teamId: world.teams.neighbourhoodCleanup.id,
      );
      final target = cleanupTasks.first;

      await expectLater(
        repo.createTask(
          userId: world.users.nadir.id,
          teamId: world.teams.neighbourhoodCleanup.id,
          title: 'Unauthorized',
          assigneeId: world.users.nadir.id,
          deadline: clock.now().add(const Duration(days: 1)),
        ),
        throwsA(
          isA<ApiError>().having((e) => e.kind, 'kind', ApiErrorKind.forbidden),
        ),
      );

      await expectLater(
        repo.updateTask(
          userId: world.users.nadir.id,
          taskId: target.id,
          title: 'Edited',
          notes: '',
          assigneeId: target.assigneeId,
          deadline: target.deadline,
          reminderOffset: target.reminderOffset,
        ),
        throwsA(
          isA<ApiError>().having((e) => e.kind, 'kind', ApiErrorKind.forbidden),
        ),
      );

      await expectLater(
        repo.deleteTask(userId: world.users.nadir.id, taskId: target.id),
        throwsA(
          isA<ApiError>().having((e) => e.kind, 'kind', ApiErrorKind.forbidden),
        ),
      );
    });

    test(
      'Member can change status of own task, but not someone else’s',
      () async {
        final cleanupTasks = await repo.listTasks(
          userId: world.users.nadir.id,
          teamId: world.teams.neighbourhoodCleanup.id,
        );
        final own = cleanupTasks.firstWhere(
          (t) => t.assigneeId == world.users.nadir.id,
        );
        final others = cleanupTasks.firstWhere(
          (t) => t.assigneeId != world.users.nadir.id,
        );

        final done = await repo.setStatus(
          userId: world.users.nadir.id,
          taskId: own.id,
          status: TaskStatus.done,
        );
        expect(done.status, TaskStatus.done);
        expect(done.completedAt, clock.now());

        await expectLater(
          repo.setStatus(
            userId: world.users.nadir.id,
            taskId: others.id,
            status: TaskStatus.done,
          ),
          throwsA(
            isA<ApiError>().having(
              (e) => e.kind,
              'kind',
              ApiErrorKind.notAssignee,
            ),
          ),
        );
      },
    );

    test('rejects blank title', () async {
      await expectLater(
        repo.createTask(
          userId: world.users.amina.id,
          teamId: world.teams.finalYearProject.id,
          title: '   ',
          assigneeId: world.users.sara.id,
          deadline: clock.now().add(const Duration(days: 1)),
        ),
        throwsA(
          isA<ApiError>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.validation,
          ),
        ),
      );
    });
  });
}
