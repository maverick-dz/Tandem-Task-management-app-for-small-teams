import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/router/route_names.dart';

import 'auth_test_harness.dart';

Finder get _nameField => find.byType(TextField).at(0);
Finder get _emailField => find.byType(TextField).at(1);
Finder get _passwordField => find.byType(TextField).at(2);

Future<void> _fill(
  WidgetTester tester, {
  String name = 'Nour Haddad',
  String email = 'nour@tandem.example',
  String password = 'long-enough',
}) async {
  await tester.enterText(_nameField, name);
  await tester.enterText(_emailField, email);
  await tester.enterText(_passwordField, password);
}

Future<void> _submit(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Create account'));
  await tester.tap(find.text('Create account'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the heading, fields, consent and links', (tester) async {
    await pumpAuth(tester, initialLocation: RouteNames.signUp);

    expect(find.text('Create your account'), findsOneWidget);
    expect(
      find.text('Use your real name so teammates know who you are.'),
      findsOneWidget,
    );
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Privacy'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Already have an account? Sign in'), findsOneWidget);
  });

  testWidgets('the consent box starts empty when nothing was agreed', (
    tester,
  ) async {
    await pumpAuth(tester, initialLocation: RouteNames.signUp);
    expect(find.byIcon(Icons.check_rounded), findsNothing);
  });

  testWidgets('the consent box starts ticked after the privacy screen', (
    tester,
  ) async {
    await pumpAuth(
      tester,
      initialLocation: RouteNames.signUp,
      privacyConsent: true,
    );
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('without consent no account is made and a message appears', (
    tester,
  ) async {
    final h = await pumpAuth(tester, initialLocation: RouteNames.signUp);

    await _fill(tester);
    await _submit(tester);

    expect(
      find.text('Agree to the processing of your data to continue.'),
      findsOneWidget,
    );
    expect(h.store.findUserByEmail('nour@tandem.example'), isNull);
    expect(h.container.read(authStateProvider).isSignedIn, isFalse);
  });

  testWidgets('ticking the box removes the message', (tester) async {
    await pumpAuth(tester, initialLocation: RouteNames.signUp);

    await _fill(tester);
    await _submit(tester);
    expect(find.textContaining('Agree to the processing'), findsOneWidget);

    await tester.tap(
      find.text('I agree to the processing of my personal data'),
    );
    await tester.pump();
    expect(find.textContaining('Agree to the processing'), findsNothing);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('bad fields each show their message', (tester) async {
    await pumpAuth(
      tester,
      initialLocation: RouteNames.signUp,
      privacyConsent: true,
    );

    await _fill(tester, name: 'A', email: 'nope', password: 'short');
    await _submit(tester);

    expect(
      find.text('Enter your full name (at least 2 characters).'),
      findsOneWidget,
    );
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
  });

  testWidgets('an email already in use shows on the email field', (
    tester,
  ) async {
    final h = await pumpAuth(
      tester,
      initialLocation: RouteNames.signUp,
      privacyConsent: true,
    );

    await _fill(tester, email: 'AMINA@tandem.example');
    await _submit(tester);

    expect(find.text('This email is already used.'), findsOneWidget);
    // The form keeps what was typed.
    expect(
      tester.widget<TextField>(_nameField).controller!.text,
      'Nour Haddad',
    );
    expect(h.container.read(authStateProvider).isSignedIn, isFalse);
  });

  testWidgets('a network failure shows a banner and creates nothing', (
    tester,
  ) async {
    final h = await pumpAuth(
      tester,
      initialLocation: RouteNames.signUp,
      privacyConsent: true,
      controls: MockControls(latency: Duration.zero, failNetwork: true),
    );

    await _fill(tester);
    await _submit(tester);

    expect(
      find.text('No connection. Check your network and try again.'),
      findsOneWidget,
    );
    expect(h.store.findUserByEmail('nour@tandem.example'), isNull);
  });

  testWidgets('a new account is signed in and sent to the reminders prompt', (
    tester,
  ) async {
    final h = await pumpAuth(
      tester,
      initialLocation: RouteNames.signUp,
      privacyConsent: true,
    );

    await _fill(tester);
    await _submit(tester);

    final auth = h.container.read(authStateProvider);
    expect(auth.isSignedIn, isTrue);
    expect(auth.user!.fullName, 'Nour Haddad');
    expect(find.text('reminders-page'), findsOneWidget);
  });

  testWidgets('"Privacy" opens the policy', (tester) async {
    await pumpAuth(tester, initialLocation: RouteNames.signUp);

    await tester.tap(find.text('Privacy'));
    await tester.pumpAndSettle();
    expect(find.text('policy-page'), findsOneWidget);
  });

  testWidgets('"Sign in" link opens sign-in', (tester) async {
    await pumpAuth(tester, initialLocation: RouteNames.signUp);

    await tester.ensureVisible(find.text('Already have an account? Sign in'));
    await tester.tap(find.text('Already have an account? Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  group('layout', () {
    for (final scale in <double>[1, 2]) {
      testWidgets('320x568 at text scale $scale: no overflow', (tester) async {
        await pumpAuth(
          tester,
          initialLocation: RouteNames.signUp,
          size: const Size(320, 568),
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('Arabic, 320x568 at text scale $scale: no overflow', (
        tester,
      ) async {
        await pumpAuth(
          tester,
          initialLocation: RouteNames.signUp,
          size: const Size(320, 568),
          textScale: scale,
          locale: const Locale('ar'),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('meets the tap target and label guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpAuth(tester, initialLocation: RouteNames.signUp);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });
}
