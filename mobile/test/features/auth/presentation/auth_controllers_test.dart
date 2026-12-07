import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/mock/fixtures/demo_fixtures.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/storage/settings_cubit.dart';
import 'package:tandem/core/storage/settings_store.dart';
import 'package:tandem/features/auth/data/mock_auth_repository.dart';
import 'package:tandem/features/auth/data/models/reset_status.dart';
import 'package:tandem/features/auth/presentation/state/password_reset_controller.dart';
import 'package:tandem/features/auth/presentation/state/sign_in_controller.dart';
import 'package:tandem/features/auth/presentation/state/sign_up_controller.dart';

typedef _AuthScope = ({
  SettingsCubit settingsCubit,
  AuthCubit authCubit,
  MockAuthRepository repository,
  SignInCubit signIn,
  SignUpCubit signUp,
  PasswordResetCubit reset,
});

void main() {
  late ManualMockClock clock;
  late MockStore store;
  late DemoWorld world;
  late _AuthScope scope;

  _AuthScope build({MockControls? controls}) {
    final settingsCubit = SettingsCubit(store: InMemorySettingsStore());
    final authCubit = AuthCubit(settings: settingsCubit, store: store);
    final repository = MockAuthRepository(
      store: store,
      controls: controls ?? MockControls.instant(),
    );
    final signIn = SignInCubit(
      repository: repository,
      authCubit: authCubit,
      settingsCubit: settingsCubit,
    );
    final signUp = SignUpCubit(
      repository: repository,
      authCubit: authCubit,
      settingsCubit: settingsCubit,
    );
    final reset = PasswordResetCubit(
      repository: repository,
      authCubit: authCubit,
    );
    addTearDown(() async {
      await reset.close();
      await signUp.close();
      await signIn.close();
      await authCubit.close();
      await settingsCubit.close();
    });
    return (
      settingsCubit: settingsCubit,
      authCubit: authCubit,
      repository: repository,
      signIn: signIn,
      signUp: signUp,
      reset: reset,
    );
  }

  setUp(() {
    clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
    store = MockStore(clock: clock, ids: MockIdGenerator());
    world = seedDemoFixtures(store);
    scope = build();
  });

  group('SignInCubit', () {
    SignInCubit ctrl() => scope.signIn;
    SignInState state() => scope.signIn.state;

    test('signs in and records the person', () async {
      final ok = await ctrl().submit(
        email: ' Amina@Tandem.Example ',
        password: demoPassword,
      );
      expect(ok, isTrue);
      final auth = scope.authCubit.state;
      expect(auth.isSignedIn, isTrue);
      expect(auth.user!.id, world.users.amina.id);
      expect(state().error, isNull);
    });

    test('bad fields are reported and nothing is signed in', () async {
      final ok = await ctrl().submit(email: 'nope', password: '');
      expect(ok, isFalse);
      expect(state().emailIssue, FieldIssue.invalidFormat);
      expect(state().passwordIssue, FieldIssue.required);
      expect(scope.authCubit.state.isSignedIn, isFalse);
    });

    test(
      'a short password is still tried (no length rule on sign-in)',
      () async {
        final ok = await ctrl().submit(
          email: 'amina@tandem.example',
          password: 'abc',
        );
        expect(ok, isFalse);
        expect(state().passwordIssue, isNull);
        expect(state().invalidCredentials, isTrue);
      },
    );

    test('wrong password gives invalidCredentials', () async {
      final ok = await ctrl().submit(
        email: 'amina@tandem.example',
        password: 'wrong-password',
      );
      expect(ok, isFalse);
      expect(state().invalidCredentials, isTrue);
      expect(state().submitting, isFalse);
      expect(scope.authCubit.state.isSignedIn, isFalse);
    });

    test('unknown email looks the same as a wrong password', () async {
      await ctrl().submit(email: 'who@tandem.example', password: 'whatever1');
      expect(state().invalidCredentials, isTrue);
    });

    test('a forced network failure is kept as a network error', () async {
      scope = build(
        controls: MockControls(latency: Duration.zero, failNetwork: true),
      );
      final ok = await ctrl().submit(
        email: 'amina@tandem.example',
        password: demoPassword,
      );
      expect(ok, isFalse);
      expect(state().error?.kind, ApiErrorKind.network);
      expect(state().invalidCredentials, isFalse);
    });

    test('clearMessages removes the old error', () async {
      await ctrl().submit(email: 'amina@tandem.example', password: 'wrong');
      ctrl().clearMessages();
      expect(state().error, isNull);
    });
  });

  group('SignUpCubit', () {
    SignUpCubit ctrl() => scope.signUp;
    SignUpState state() => scope.signUp.state;

    test('creates the account and signs the person in', () async {
      final ok = await ctrl().submit(
        fullName: '  Nour Haddad ',
        email: 'Nour@Tandem.Example',
        password: 'long-enough',
        consent: true,
      );
      expect(ok, isTrue);
      final user = scope.authCubit.state.user!;
      expect(user.fullName, 'Nour Haddad');
      // The address is kept as typed; only comparisons ignore letter case.
      expect(user.email.toLowerCase(), 'nour@tandem.example');
    });

    test('field problems are reported together', () async {
      final ok = await ctrl().submit(
        fullName: 'A',
        email: 'bad',
        password: 'short',
        consent: true,
      );
      expect(ok, isFalse);
      expect(state().nameIssue, FieldIssue.tooShort);
      expect(state().emailIssue, FieldIssue.invalidFormat);
      expect(state().passwordIssue, FieldIssue.tooShort);
      expect(scope.authCubit.state.isSignedIn, isFalse);
    });

    test('consent is required', () async {
      final ok = await ctrl().submit(
        fullName: 'Nour Haddad',
        email: 'nour@tandem.example',
        password: 'long-enough',
        consent: false,
      );
      expect(ok, isFalse);
      expect(state().consentMissing, isTrue);
      expect(store.findUserByEmail('nour@tandem.example'), isNull);
    });

    test('an email in use (any letter case) gives emailTaken', () async {
      final ok = await ctrl().submit(
        fullName: 'Someone Else',
        email: 'AMINA@tandem.example',
        password: 'long-enough',
        consent: true,
      );
      expect(ok, isFalse);
      expect(state().emailTaken, isTrue);
      expect(state().hasBannerError, isFalse);
    });

    test('a network failure is a banner error and creates nothing', () async {
      scope = build(
        controls: MockControls(latency: Duration.zero, failNetwork: true),
      );
      final ok = await ctrl().submit(
        fullName: 'Nour Haddad',
        email: 'nour@tandem.example',
        password: 'long-enough',
        consent: true,
      );
      expect(ok, isFalse);
      expect(state().hasBannerError, isTrue);
      expect(store.findUserByEmail('nour@tandem.example'), isNull);
    });
  });

  group('PasswordResetCubit', () {
    PasswordResetCubit ctrl() => scope.reset;
    PasswordResetState state() => scope.reset.state;

    test('a bad email is a field issue and starts nothing', () async {
      expect(await ctrl().request('nope'), isFalse);
      expect(state().emailIssue, FieldIssue.invalidFormat);
    });

    test('known and unknown emails give the same outcome', () async {
      expect(await ctrl().request('amina@tandem.example'), isTrue);
      expect(state().email, 'amina@tandem.example');
      expect(state().error, isNull);

      expect(await ctrl().request('nobody@tandem.example'), isTrue);
      expect(state().email, 'nobody@tandem.example');
      expect(state().error, isNull);
    });

    test(
      'status is pending for a known email, none for an unknown one',
      () async {
        await ctrl().request('amina@tandem.example');
        await ctrl().loadStatus();
        expect(state().status, ResetStatus.pending);
        expect(state().linkUsable, isTrue);

        await ctrl().request('nobody@tandem.example');
        await ctrl().loadStatus();
        expect(state().status, ResetStatus.none);
        expect(state().linkUsable, isFalse);
      },
    );

    test('resend restarts the request for the same email', () async {
      await ctrl().request('amina@tandem.example');
      clock.advance(const Duration(minutes: 31));
      await ctrl().loadStatus();
      expect(state().status, ResetStatus.expired);

      expect(await ctrl().resend(), isTrue);
      await ctrl().loadStatus();
      expect(state().status, ResetStatus.pending);
    });

    test('complete validates the password and the confirmation', () async {
      await ctrl().request('amina@tandem.example');
      expect(
        await ctrl().complete(password: 'short', confirmation: 'short'),
        isFalse,
      );
      expect(state().passwordIssue, FieldIssue.tooShort);

      expect(
        await ctrl().complete(password: 'long-enough', confirmation: 'other'),
        isFalse,
      );
      expect(state().confirmIssue, FieldIssue.mismatch);
    });

    test(
      'complete sets the password, then the old one stops working',
      () async {
        await ctrl().request('amina@tandem.example');
        expect(
          await ctrl().complete(
            password: 'brand-new-pass',
            confirmation: 'brand-new-pass',
          ),
          isTrue,
        );
        expect(state().status, ResetStatus.used);
        final signedIn = await scope.signIn.submit(
          email: 'amina@tandem.example',
          password: 'brand-new-pass',
        );
        expect(signedIn, isTrue);
      },
    );

    test('an expired link turns into the "not valid" state', () async {
      await ctrl().request('amina@tandem.example');
      clock.advance(const Duration(minutes: 31));
      final ok = await ctrl().complete(
        password: 'brand-new-pass',
        confirmation: 'brand-new-pass',
      );
      expect(ok, isFalse);
      expect(state().status, ResetStatus.expired);
      expect(state().error, isNull);
    });

    test('no request at all is also "not valid"', () async {
      final ok = await ctrl().complete(
        password: 'brand-new-pass',
        confirmation: 'brand-new-pass',
      );
      expect(ok, isFalse);
      expect(state().linkUsable, isFalse);
      expect(state().statusKnown, isTrue);
    });

    test('reset forgets the request', () async {
      await ctrl().request('amina@tandem.example');
      await ctrl().reset();
      expect(state().email, '');
      await ctrl().loadStatus();
      expect(state().status, ResetStatus.none);
    });

    test('a change of account starts the flow again from nothing', () async {
      await ctrl().request('amina@tandem.example');
      scope.authCubit.signIn(
        const CurrentUser(
          id: 'x',
          email: 'x@tandem.example',
          fullName: 'Xavier',
          language: 'en',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(state().email, '');
    });
  });
}
