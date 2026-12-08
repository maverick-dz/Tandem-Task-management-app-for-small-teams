import 'package:tandem/core/domain/constraints/neon_constraints.dart';
import 'package:tandem/core/domain/enums/notification_type.dart';
import 'package:tandem/core/domain/enums/reminder_offset.dart';
import 'package:tandem/core/domain/enums/task_status.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_errors.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/records/membership_record.dart';
import 'package:tandem/core/mock/records/notification_record.dart';
import 'package:tandem/core/mock/records/password_reset_record.dart';
import 'package:tandem/core/mock/records/task_record.dart';
import 'package:tandem/core/mock/records/team_record.dart';
import 'package:tandem/core/mock/records/user_record.dart';
import 'package:tandem/core/permissions/role.dart';

/// The in-memory database of the prototype. It holds rows shaped like the Neon
/// tables and enforces the data rules: unique emails and invite codes, one
/// membership per (team, user), the last-Admin rule and soft-delete filtering.
///
/// It does not know who is signed in and does not check permissions: the
/// repositories do that. Nothing here is saved, so a cold start forgets it.
/// Failures throw `ApiError` values from `mock_errors.dart`.
class MockStore {
  MockStore({required this.clock, required this.ids});

  static MockStore? _shared;

  /// Returns the shared demo [MockStore] singleton.
  static MockStore shared() {
    final existing = _shared;
    if (existing != null) return existing;
    final created = MockStore(
      clock: const SystemMockClock(),
      ids: MockIdGenerator(),
    );
    seedDemoFixtures(created);
    _shared = created;
    return created;
  }

  /// Replaces the shared [MockStore] (for composition or tests).
  static void setShared(MockStore store) {
    _shared = store;
  }

  final MockClock clock;
  final MockIdGenerator ids;

  /// How long a simulated reset request stays valid.
  static const Duration passwordResetLifetime = Duration(minutes: 30);

  /// The values of the Neon enum `language_pref`.
  static const Set<String> _languages = <String>{'device', 'en', 'ar', 'fr'};

  final Map<String, UserRecord> _users = <String, UserRecord>{};
  final Map<String, TeamRecord> _teams = <String, TeamRecord>{};
  final List<MembershipRecord> _memberships = <MembershipRecord>[];
  final List<NotificationRecord> _notifications = <NotificationRecord>[];
  final List<PasswordResetRecord> _resets = <PasswordResetRecord>[];
  final List<TaskRecord> _tasks = <TaskRecord>[];

  // ---------------------------------------------------------------- users

  /// Adds a user. Throws a validation error for a bad name, email or language
  /// and `emailTaken` when the email exists, in any letter case, also for a
  /// soft-deleted user (Neon's unique index is not partial).
  UserRecord addUser({
    required String fullName,
    required String email,
    required String password,
    String language = 'device',
    DateTime? createdAt,
    DateTime? emailVerifiedAt,
  }) {
    if (validateFullName(fullName) != null) {
      throw mockValidationError('full_name');
    }
    if (validateEmail(email) != null) throw mockValidationError('email');
    if (!_languages.contains(language)) throw mockValidationError('language');
    if (findUserByEmail(email) != null) throw mockEmailTaken();
    final user = UserRecord(
      id: ids.next(),
      fullName: fullName.trim(),
      email: email.trim(),
      password: password,
      language: language,
      createdAt: createdAt ?? clock.now(),
      emailVerifiedAt: emailVerifiedAt,
    );
    _users[user.id] = user;
    return user;
  }

  UserRecord? findUser(String id) => _users[id];

  /// Case-insensitive, like the `citext` column. Includes soft-deleted users.
  UserRecord? findUserByEmail(String email) {
    final wanted = normalizeEmail(email);
    for (final user in _users.values) {
      if (normalizeEmail(user.email) == wanted) return user;
    }
    return null;
  }

  void setPassword(String userId, String password) {
    final user = _users[userId];
    if (user == null) throw mockNotFound();
    user.password = password;
  }

  /// Soft-deletes a user (no screen does this; for tests and fixtures).
  void deleteUser(String userId) {
    final user = _users[userId];
    if (user == null) throw mockNotFound();
    user.deletedAt = clock.now();
  }

  // ---------------------------------------------------------------- teams

  /// Creates a team and makes [createdBy] its Admin. The invite code is made
  /// to be unique across all teams. Pass [inviteCode] only for fixtures.
  TeamRecord createTeam({
    required String name,
    required String createdBy,
    TeamPurpose purpose = TeamPurpose.defaultValue,
    String? inviteCode,
    DateTime? createdAt,
  }) {
    if (validateTeamName(name) != null) throw mockValidationError('name');
    final creator = _users[createdBy];
    if (creator == null || !creator.isActive) throw mockNotFound();
    if (inviteCode != null) {
      if (!inviteCodePattern.hasMatch(inviteCode) ||
          _inviteCodeTaken(inviteCode)) {
        throw mockValidationError('invite_code');
      }
    }
    final now = createdAt ?? clock.now();
    final team = TeamRecord(
      id: ids.next(),
      name: name.trim(),
      purpose: purpose,
      inviteCode: inviteCode ?? ids.inviteCode(isTaken: _inviteCodeTaken),
      createdBy: createdBy,
      createdAt: now,
      updatedAt: now,
    );
    _teams[team.id] = team;
    _memberships.add(
      MembershipRecord(
        teamId: team.id,
        userId: createdBy,
        role: Role.admin,
        joinedAt: now,
      ),
    );
    return team;
  }

  bool _inviteCodeTaken(String code) =>
      _teams.values.any((team) => team.inviteCode == code);

  /// A team people can reach, or null when it is missing, deleted or archived.
  TeamRecord? findTeam(String id) {
    final team = _teams[id];
    return team != null && team.isLive ? team : null;
  }

  /// Finds a reachable team by invite code. The code is normalized first
  /// (spaces and hyphens removed, letters upper-cased).
  TeamRecord? findTeamByInviteCode(String code) {
    final wanted = normalizeInviteCode(code);
    for (final team in _teams.values) {
      if (team.isLive && team.inviteCode == wanted) return team;
    }
    return null;
  }

  /// Renames or re-purposes a team and sets `updated_at`.
  TeamRecord updateTeam(
    String teamId, {
    required String name,
    required TeamPurpose purpose,
  }) {
    final team = findTeam(teamId);
    if (team == null) throw mockNotFound();
    if (validateTeamName(name) != null) throw mockValidationError('name');
    team
      ..name = name.trim()
      ..purpose = purpose
      ..updatedAt = clock.now();
    return team;
  }

  /// Archives a team (no screen does this; for tests and fixtures).
  void archiveTeam(String teamId) {
    final team = _teams[teamId];
    if (team == null) throw mockNotFound();
    team.archivedAt = clock.now();
  }

  /// Soft-deletes a team (no screen does this; for tests and fixtures).
  void deleteTeam(String teamId) {
    final team = _teams[teamId];
    if (team == null) throw mockNotFound();
    team.deletedAt = clock.now();
  }

  // ---------------------------------------------------------- memberships

  MembershipRecord? findMembership(String teamId, String userId) {
    for (final membership in _memberships) {
      if (membership.teamId == teamId && membership.userId == userId) {
        return membership;
      }
    }
    return null;
  }

  /// The reachable teams of a person with their membership, oldest membership
  /// first (ties broken by team id).
  List<({TeamRecord team, MembershipRecord membership})> teamsOf(
    String userId,
  ) {
    final result = <({TeamRecord team, MembershipRecord membership})>[];
    for (final membership in _memberships) {
      if (membership.userId != userId) continue;
      final team = _teams[membership.teamId];
      if (team == null || !team.isLive) continue;
      result.add((team: team, membership: membership));
    }
    result.sort((a, b) {
      final byDate = a.membership.joinedAt.compareTo(b.membership.joinedAt);
      return byDate != 0 ? byDate : a.team.id.compareTo(b.team.id);
    });
    return result;
  }

  /// The members of a team, without soft-deleted users. Unsorted.
  List<MembershipRecord> membersOf(String teamId) => <MembershipRecord>[
    for (final membership in _memberships)
      if (membership.teamId == teamId &&
          (_users[membership.userId]?.isActive ?? false))
        membership,
  ];

  int memberCount(String teamId) => membersOf(teamId).length;

  /// How many Admins the team has. Soft-deleted users do not count.
  int adminCount(String teamId) =>
      membersOf(teamId).where((m) => m.role == Role.admin).length;

  /// Adds a member. Throws `ALREADY_MEMBER` when the person is in the team and
  /// not found for a missing or hidden team or an inactive user.
  MembershipRecord addMember(
    String teamId,
    String userId, {
    Role role = Role.member,
    DateTime? joinedAt,
  }) {
    if (findTeam(teamId) == null) throw mockNotFound();
    final user = _users[userId];
    if (user == null || !user.isActive) throw mockNotFound();
    if (findMembership(teamId, userId) != null) throw mockAlreadyMember();
    final membership = MembershipRecord(
      teamId: teamId,
      userId: userId,
      role: role,
      joinedAt: joinedAt ?? clock.now(),
    );
    _memberships.add(membership);
    return membership;
  }

  MembershipRecord _requireActiveMembership(String teamId, String userId) {
    if (findTeam(teamId) == null) throw mockNotFound();
    final membership = findMembership(teamId, userId);
    final user = _users[userId];
    if (membership == null || user == null || !user.isActive) {
      throw mockNotFound();
    }
    return membership;
  }

  /// Changes a role. The same role is a no-op. Demoting the only Admin throws
  /// `LAST_ADMIN`, checked here at commit time.
  MembershipRecord changeRole(String teamId, String userId, Role role) {
    final membership = _requireActiveMembership(teamId, userId);
    if (membership.role == role) return membership;
    if (membership.role == Role.admin && adminCount(teamId) <= 1) {
      throw mockLastAdmin(teamId);
    }
    membership.role = role;
    return membership;
  }

  /// Removes the membership row and nothing else. Tasks, assignees and
  /// notifications are untouched. Removing the only Admin throws `LAST_ADMIN`.
  void removeMember(String teamId, String userId) {
    final membership = _requireActiveMembership(teamId, userId);
    if (membership.role == Role.admin && adminCount(teamId) <= 1) {
      throw mockLastAdmin(teamId);
    }
    _memberships.remove(membership);
  }

  // -------------------------------------------------------- notifications

  NotificationRecord addNotification({
    required String userId,
    required NotificationType type,
    String? teamId,
    String? taskId,
    String? actorId,
    DateTime? createdAt,
    DateTime? readAt,
  }) {
    if (_users[userId] == null) throw mockNotFound();
    final record = NotificationRecord(
      id: ids.next(),
      userId: userId,
      type: type,
      teamId: teamId,
      taskId: taskId,
      actorId: actorId,
      createdAt: createdAt ?? clock.now(),
      readAt: readAt,
    );
    _notifications.add(record);
    return record;
  }

  /// The alerts of one person, newest first, ties broken by id (descending).
  List<NotificationRecord> notificationsOf(String userId) {
    final list = _notifications.where((n) => n.userId == userId).toList()
      ..sort((a, b) {
        final byDate = b.createdAt.compareTo(a.createdAt);
        return byDate != 0 ? byDate : b.id.compareTo(a.id);
      });
    return list;
  }

  /// Sets `read_at` once. Reading again changes nothing. An alert of another
  /// person is not found.
  void markRead(String userId, String notificationId) {
    for (final record in _notifications) {
      if (record.id == notificationId && record.userId == userId) {
        record.readAt ??= clock.now();
        return;
      }
    }
    throw mockNotFound();
  }

  void markAllRead(String userId) {
    final now = clock.now();
    for (final record in _notifications) {
      if (record.userId == userId) record.readAt ??= now;
    }
  }

  /// Tells every Admin of the team, except [joinerId], that someone joined.
  /// (Recipients are an app assumption: the DDL does not say.)
  List<NotificationRecord> recordMemberJoined(String teamId, String joinerId) {
    return <NotificationRecord>[
      for (final membership in membersOf(teamId))
        if (membership.role == Role.admin && membership.userId != joinerId)
          addNotification(
            userId: membership.userId,
            type: NotificationType.memberJoined,
            teamId: teamId,
            actorId: joinerId,
          ),
    ];
  }

  // ------------------------------------------------------ password resets

  /// Starts a simulated reset for [userId], valid for [passwordResetLifetime].
  PasswordResetRecord createPasswordReset(String userId) {
    if (_users[userId] == null) throw mockNotFound();
    final now = clock.now();
    final record = PasswordResetRecord(
      id: ids.next(),
      userId: userId,
      createdAt: now,
      expiresAt: now.add(passwordResetLifetime),
    );
    _resets.add(record);
    return record;
  }

  /// The newest simulated reset of a person, or null.
  PasswordResetRecord? latestPasswordReset(String userId) {
    for (var i = _resets.length - 1; i >= 0; i--) {
      if (_resets[i].userId == userId) return _resets[i];
    }
    return null;
  }

  void markPasswordResetUsed(String resetId) {
    for (final record in _resets) {
      if (record.id == resetId) {
        record.usedAt ??= clock.now();
        return;
      }
    }
    throw mockNotFound();
  }

  // ------------------------------------------------------------------ tasks

  /// Live (non-deleted) tasks of [teamId].
  List<TaskRecord> tasksOfTeam(String teamId) {
    if (findTeam(teamId) == null) return const <TaskRecord>[];
    return <TaskRecord>[
      for (final task in _tasks)
        if (task.teamId == teamId && task.isLive) task,
    ];
  }

  /// A live task by id, or null when missing or soft-deleted.
  TaskRecord? findTask(String taskId) {
    for (final task in _tasks) {
      if (task.id == taskId && task.isLive) return task;
    }
    return null;
  }

  /// Creates a task in [teamId]. Requires a non-empty title and an active
  /// assignee in that team.
  TaskRecord addTask({
    required String teamId,
    required String title,
    required String assigneeId,
    required String createdById,
    required DateTime deadline,
    String? id,
    String notes = '',
    ReminderOffset reminderOffset = ReminderOffset.defaultValue,
    TaskStatus status = TaskStatus.todo,
    DateTime? createdAt,
    DateTime? completedAt,
  }) {
    final trimmed = title.trim();
    if (trimmed.isEmpty || trimmed.runes.length > 200) {
      throw mockValidationError('title');
    }
    _requireActiveMembership(teamId, assigneeId);
    final creator = _users[createdById];
    if (creator == null || !creator.isActive) throw mockNotFound();
    final now = createdAt ?? clock.now();
    final task = TaskRecord(
      id: id ?? ids.next(),
      teamId: teamId,
      title: trimmed,
      notes: notes.trim(),
      assigneeId: assigneeId,
      createdById: createdById,
      deadline: deadline,
      reminderOffset: reminderOffset,
      status: status,
      createdAt: now,
      updatedAt: now,
      completedAt: status == TaskStatus.done ? (completedAt ?? now) : null,
    );
    _tasks.add(task);
    return task;
  }

  TaskRecord updateTask(
    String taskId, {
    required String title,
    required String notes,
    required String assigneeId,
    required DateTime deadline,
    required ReminderOffset reminderOffset,
    TaskStatus? status,
  }) {
    final task = findTask(taskId);
    if (task == null) throw mockTaskNotFound();
    final trimmed = title.trim();
    if (trimmed.isEmpty || trimmed.runes.length > 200) {
      throw mockValidationError('title');
    }
    _requireActiveMembership(task.teamId, assigneeId);
    final now = clock.now();
    task
      ..title = trimmed
      ..notes = notes.trim()
      ..assigneeId = assigneeId
      ..deadline = deadline
      ..reminderOffset = reminderOffset
      ..updatedAt = now
      ..version = task.version + 1;
    if (status != null) {
      task.status = status;
      task.completedAt = status == TaskStatus.done
          ? (task.completedAt ?? now)
          : null;
    }
    return task;
  }

  TaskRecord setTaskStatus(String taskId, TaskStatus status) {
    final task = findTask(taskId);
    if (task == null) throw mockTaskNotFound();
    final now = clock.now();
    task
      ..status = status
      ..completedAt = status == TaskStatus.done ? now : null
      ..updatedAt = now
      ..version = task.version + 1;
    return task;
  }

  void deleteTask(String taskId) {
    final task = findTask(taskId);
    if (task == null) throw mockTaskNotFound();
    task
      ..deletedAt = clock.now()
      ..updatedAt = clock.now();
  }
}
