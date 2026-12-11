import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/di/app_dependencies.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_errors.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/features/auth/data/cached_auth_repository.dart';
import 'package:tandem/features/auth/data/mock_auth_repository.dart';
import 'package:tandem/features/auth/data/models/reset_status.dart';

Matcher _apiError(ApiErrorKind kind, {String? code}) => isA<ApiError>()
    .having((e) => e.kind, 'kind', kind)
    .having((e) => e.code, 'code', code == null ? anything : equals(code));

void main() {
  late ManualMockClock clock;
  late MockControls controls;
  late MockStore store;
  late DemoWorld world;
  late MockAuthRepository repo;

  setUp(() {
    clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
    controls = MockControls.instant();
    store = MockStore(clock: clock, ids: MockIdGenerator());
    world = seedDemoFixtures(store);
    repo = MockAuthRepository(store: store, controls: controls);
  });

  group('signIn', () {
    test('returns the person for the right email and password', () async {
      final user = await repo.signIn(
        email: 'amina@tandem.example',
        password: demoPassword,
      );
      expect(user.id, world.users.amina.id);
      expect(user.email, 'amina@tandem.example');
      expect(user.fullName, 'Amina');
      expect(user.language, 'device');
      expect(user.consentVersion, isNull);
    });

    test('ignores letter case and spaces around the email', () async {
      final user = await repo.signIn(
        email: '  AMINA@Tandem.Example ',
        password: demoPassword,
      );
      expect(user.id, world.users.amina.id);
    });

    test('the password is case-sensitive', () async {
      await expectLater(
        repo.signIn(
          email: 'amina@tandem.example',
          password: demoPassword.toUpperCase(),
        ),
        throwsA(_apiError(ApiErrorKind.invalidCredentials)),
      );
    });

    test('wrong password and unknown email give the same error', () async {
      ApiError? wrongPassword;
      ApiError? unknownEmail;
      try {
        await repo.signIn(email: 'amina@tandem.example', password: 'nope');
      } on ApiError catch (e) {
        wrongPassword = e;
      }
      try {
        await repo.signIn(email: 'nobody@tandem.example', password: 'nope');
      } on ApiError catch (e) {
        unknownEmail = e;
      }
      expect(wrongPassword, isNotNull);
      expect(unknownEmail, isNotNull);
      expect(wrongPassword!.kind, ApiErrorKind.invalidCredentials);
      expect(unknownEmail!.kind, wrongPassword.kind);
      expect(unknownEmail.code, wrongPassword.code);
      expect(unknownEmail.statusCode, wrongPassword.statusCode);
    });

    test('empty input is invalid credentials, not a crash', () async {
      await expectLater(
        repo.signIn(email: '', password: ''),
        throwsA(_apiError(ApiErrorKind.invalidCredentials)),
      );
    });

    test('a soft-deleted account cannot sign in', () async {
      store.deleteUser(world.users.amina.id);
      await expectLater(
        repo.signIn(email: 'amina@tandem.example', password: demoPassword),
        throwsA(_apiError(ApiErrorKind.invalidCredentials)),
      );
    });

    test('a network failure is a network error, not bad credentials', () async {
      controls.failNext();
      await expectLater(
        repo.signIn(email: 'amina@tandem.example', password: demoPassword),
        throwsA(_apiError(ApiErrorKind.network)),
      );
      final user = await repo.signIn(
        email: 'amina@tandem.example',
        password: demoPassword,
      );
      expect(user.id, world.users.amina.id);
    });
  });

  group('signUp', () {
    test('creates an account that can then sign in', () async {
      final created = await repo.signUp(
        fullName: '  Lina Two ',
        email: 'new@tandem.example',
        password: 'password-1',
      );
      expect(created.fullName, 'Lina Two');
      expect(created.email, 'new@tandem.example');
      expect(created.id, isNotEmpty);
      final again = await repo.signIn(
        email: 'NEW@tandem.example',
        password: 'password-1',
      );
      expect(again.id, created.id);
    });

    test('a new account has no teams and no alerts', () async {
      final created = await repo.signUp(
        fullName: 'Newcomer',
        email: 'new@tandem.example',
        password: 'password-1',
      );
      expect(store.teamsOf(created.id), isEmpty);
      expect(store.notificationsOf(created.id), isEmpty);
    });

    test('an existing email is taken, in any letter case', () async {
      await expectLater(
        repo.signUp(
          fullName: 'Other Amina',
          email: 'AMINA@tandem.example',
          password: 'password-1',
        ),
        throwsA(_apiError(ApiErrorKind.emailTaken, code: codeEmailTaken)),
      );
    });

    test('a bad name, email or password is a validation error', () async {
      await expectLater(
        repo.signUp(
          fullName: 'A',
          email: 'new@tandem.example',
          password: 'password-1',
        ),
        throwsA(_apiError(ApiErrorKind.validation)),
      );
      await expectLater(
        repo.signUp(
          fullName: 'Newcomer',
          email: 'not-an-email',
          password: 'password-1',
        ),
        throwsA(_apiError(ApiErrorKind.validation)),
      );
      await expectLater(
        repo.signUp(
          fullName: 'Newcomer',
          email: 'new@tandem.example',
          password: 'short',
        ),
        throwsA(_apiError(ApiErrorKind.validation)),
      );
      expect(store.findUserByEmail('new@tandem.example'), isNull);
    });

    test('a failed call creates no account', () async {
      controls.failNext();
      await expectLater(
        repo.signUp(
          fullName: 'Newcomer',
          email: 'new@tandem.example',
          password: 'password-1',
        ),
        throwsA(_apiError(ApiErrorKind.network)),
      );
      expect(store.findUserByEmail('new@tandem.example'), isNull);
    });

    test('accepts an Arabic name', () async {
      final created = await repo.signUp(
        fullName: 'أمينة بن علي',
        email: 'arabic@tandem.example',
        password: 'password-1',
      );
      expect(created.fullName, 'أمينة بن علي');
      expect(created.initial, 'أ');
    });
  });

  group('password reset', () {
    test('starts with no request', () async {
      expect(await repo.resetStatus(), ResetStatus.none);
    });

    test('a known email makes a pending request', () async {
      await repo.requestPasswordReset('amina@tandem.example');
      expect(await repo.resetStatus(), ResetStatus.pending);
    });

    test('the email is matched ignoring case and spaces', () async {
      await repo.requestPasswordReset(' AMINA@tandem.example ');
      expect(await repo.resetStatus(), ResetStatus.pending);
    });

    test('an unknown email succeeds the same way but stays none', () async {
      await repo.requestPasswordReset('nobody@tandem.example');
      expect(await repo.resetStatus(), ResetStatus.none);
      await expectLater(
        repo.completePasswordReset('new-password-1'),
        throwsA(_apiError(ApiErrorKind.validation, code: codeResetLinkInvalid)),
      );
    });

    test('a badly formed email is a validation error', () async {
      await expectLater(
        repo.requestPasswordReset('not-an-email'),
        throwsA(_apiError(ApiErrorKind.validation)),
      );
      expect(await repo.resetStatus(), ResetStatus.none);
    });

    test('completing sets the new password and uses the request', () async {
      await repo.requestPasswordReset('amina@tandem.example');
      await repo.completePasswordReset('new-password-1');
      expect(await repo.resetStatus(), ResetStatus.used);
      final user = await repo.signIn(
        email: 'amina@tandem.example',
        password: 'new-password-1',
      );
      expect(user.id, world.users.amina.id);
      await expectLater(
        repo.signIn(email: 'amina@tandem.example', password: demoPassword),
        throwsA(_apiError(ApiErrorKind.invalidCredentials)),
      );
    });

    test('a request can only be used once', () async {
      await repo.requestPasswordReset('amina@tandem.example');
      await repo.completePasswordReset('new-password-1');
      await expectLater(
        repo.completePasswordReset('new-password-2'),
        throwsA(_apiError(ApiErrorKind.validation, code: codeResetLinkInvalid)),
      );
      final user = await repo.signIn(
        email: 'amina@tandem.example',
        password: 'new-password-1',
      );
      expect(user.id, world.users.amina.id);
    });

    test('a request expires after 30 minutes', () async {
      await repo.requestPasswordReset('amina@tandem.example');
      clock.advance(const Duration(minutes: 29));
      expect(await repo.resetStatus(), ResetStatus.pending);
      clock.advance(const Duration(minutes: 1));
      expect(await repo.resetStatus(), ResetStatus.expired);
      await expectLater(
        repo.completePasswordReset('new-password-1'),
        throwsA(_apiError(ApiErrorKind.validation, code: codeResetLinkInvalid)),
      );
      final user = await repo.signIn(
        email: 'amina@tandem.example',
        password: demoPassword,
      );
      expect(user.id, world.users.amina.id);
    });

    test('asking again restarts the 30 minutes', () async {
      await repo.requestPasswordReset('amina@tandem.example');
      clock.advance(const Duration(minutes: 20));
      await repo.requestPasswordReset('amina@tandem.example');
      clock.advance(const Duration(minutes: 20));
      expect(await repo.resetStatus(), ResetStatus.pending);
      await repo.completePasswordReset('new-password-1');
      expect(await repo.resetStatus(), ResetStatus.used);
    });

    test('completing without a request is invalid', () async {
      await expectLater(
        repo.completePasswordReset('new-password-1'),
        throwsA(_apiError(ApiErrorKind.validation, code: codeResetLinkInvalid)),
      );
    });

    test('a short password is rejected and keeps the request usable', () async {
      await repo.requestPasswordReset('amina@tandem.example');
      await expectLater(
        repo.completePasswordReset('short'),
        throwsA(_apiError(ApiErrorKind.validation, code: codeValidation)),
      );
      expect(await repo.resetStatus(), ResetStatus.pending);
      await repo.completePasswordReset('new-password-1');
      expect(await repo.resetStatus(), ResetStatus.used);
    });

    test('a failed request call makes no request', () async {
      controls.failNext();
      await expectLater(
        repo.requestPasswordReset('amina@tandem.example'),
        throwsA(_apiError(ApiErrorKind.network)),
      );
      expect(await repo.resetStatus(), ResetStatus.none);
    });

    test('a failed complete call keeps the request pending', () async {
      await repo.requestPasswordReset('amina@tandem.example');
      controls.failNext();
      await expectLater(
        repo.completePasswordReset('new-password-1'),
        throwsA(_apiError(ApiErrorKind.network)),
      );
      expect(await repo.resetStatus(), ResetStatus.pending);
      await repo.completePasswordReset('new-password-1');
    });

    test('an account created by sign-up can reset its password', () async {
      await repo.signUp(
        fullName: 'Newcomer',
        email: 'new@tandem.example',
        password: 'password-1',
      );
      await repo.requestPasswordReset('new@tandem.example');
      await repo.completePasswordReset('password-2');
      final user = await repo.signIn(
        email: 'new@tandem.example',
        password: 'password-2',
      );
      expect(user.email, 'new@tandem.example');
    });
  });

  group('signOut', () {
    test('forgets a pending reset', () async {
      await repo.requestPasswordReset('amina@tandem.example');
      await repo.signOut();
      expect(await repo.resetStatus(), ResetStatus.none);
    });

    test('never fails, even when the network is down', () async {
      controls.failNetwork = true;
      await repo.signOut();
    });
  });

  group('dependencies', () {
    test(
      'the default repository is AuthCachedRepo and mockControls selects mock',
      () async {
        final defaultDeps = AppDependencies();
        addTearDown(defaultDeps.dispose);
        expect(defaultDeps.authRepository, isA<AuthCachedRepo>());

        final deps = AppDependencies(mockControls: MockControls.instant());
        addTearDown(deps.dispose);
        final repository = deps.authRepository;
        expect(repository, isA<MockAuthRepository>());
        final user = await repository.signIn(
          email: 'amina@tandem.example',
          password: demoPassword,
        );
        expect(user.fullName, 'Amina');
      },
    );
  });
}
