import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_errors.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/mock/records/user_record.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/features/auth/data/auth_repository.dart';
import 'package:tandem/features/auth/data/models/reset_status.dart';

/// [AuthRepository] on the in-memory [MockStore].
///
/// No token, no secure storage, no network. Passwords live in memory for the
/// life of the process only.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({required MockStore store, required MockControls controls})
    : _store = store,
      _controls = controls;

  final MockStore _store;
  final MockControls _controls;

  /// The person the current simulated reset belongs to. Null when none was
  /// made or when the email matched no account.
  String? _resetUserId;
  @override
  Future<void> deleteAccount() async {
    await _controls.simulate();
  }

  @override
  Future<CurrentUser> signIn({
    required String email,
    required String password,
  }) async {
    await _controls.simulate();
    final user = _store.findUserByEmail(email);
    if (user == null || !user.isActive || user.password != password) {
      throw mockInvalidCredentials();
    }
    return _toCurrentUser(user);
  }

  @override
  Future<CurrentUser> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    await _controls.simulate();
    if (validateFullName(fullName) != null) {
      throw mockValidationError('full_name');
    }
    if (validateEmail(email) != null) throw mockValidationError('email');
    if (validatePassword(password) != null) {
      throw mockValidationError('password');
    }
    final user = _store.addUser(
      fullName: fullName,
      email: email,
      password: password,
    );
    return _toCurrentUser(user);
  }

  @override
  Future<void> signOut() async {
    _resetUserId = null;
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    await _controls.simulate();
    if (validateEmail(email) != null) throw mockValidationError('email');
    final user = _store.findUserByEmail(email);
    if (user != null && user.isActive) {
      _store.createPasswordReset(user.id);
      _resetUserId = user.id;
    } else {
      _resetUserId = null;
    }
  }

  @override
  Future<ResetStatus> resetStatus({String? token}) async {
    final userId = _resetUserId;
    if (userId == null) return ResetStatus.none;
    final record = _store.latestPasswordReset(userId);
    if (record == null) return ResetStatus.none;
    if (record.isUsed) return ResetStatus.used;
    if (record.isExpiredAt(_store.clock.now())) return ResetStatus.expired;
    return ResetStatus.pending;
  }

  @override
  Future<void> completePasswordReset(
    String newPassword, {
    String? token,
  }) async {
    await _controls.simulate();
    final userId = _resetUserId;
    if (userId == null || await resetStatus() != ResetStatus.pending) {
      throw mockResetLinkInvalid();
    }
    if (validatePassword(newPassword) != null) {
      throw mockValidationError('password');
    }
    final record = _store.latestPasswordReset(userId);
    if (record == null) throw mockResetLinkInvalid();
    _store.setPassword(userId, newPassword);
    _store.markPasswordResetUsed(record.id);
  }

  CurrentUser _toCurrentUser(UserRecord user) => CurrentUser(
    id: user.id,
    email: user.email,
    fullName: user.fullName,
    language: user.language,
  );

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _controls.simulate();
  }
}
