import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/router/route_names.dart';

import 'auth_test_harness.dart';

Finder get _emailField => find.byType(TextField).at(0);
Finder get _passwordField => find.byType(TextField).at(1);

String _passwordText(WidgetTester tester) =>
    tester.widget<TextField>(_passwordField).controller!.text;

void main() {
  testWidgets('shows the heading, subtitle and both fields', (tester) async {
    await pumpAuth(tester, initialLocation: RouteNames.signIn);

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in to see what is due next.'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Forgot your password?'), findsOneWidget);
    expect(find.text('No account yet? Create one'), findsOneWidget);
    // Nothing to go back to: the back button is hidden.
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
  });

  testWidgets('empty fields show a message on each and sign nobody in', (
    tester,
  ) async {
    final h = await pumpAuth(tester, initialLocation: RouteNames.signIn);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(h.container.read(authStateProvider).isSignedIn, isFalse);
  });

  testWidgets('wrong password: banner, email kept, password cleared', (
    tester,
  ) async {
    final h = await pumpAuth(tester, initialLocation: RouteNames.signIn);

    await tester.enterText(_emailField, 'amina@tandem.example');
    await tester.enterText(_passwordField, 'not-the-password');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'The email or password is not right. Try again, or reset your password.',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(_emailField).controller!.text,
      'amina@tandem.example',
    );
    expect(_passwordText(tester), isEmpty);
    expect(h.container.read(authStateProvider).isSignedIn, isFalse);
  });

  testWidgets('typing again removes the banner', (tester) async {
    await pumpAuth(tester, initialLocation: RouteNames.signIn);

    await tester.enterText(_emailField, 'amina@tandem.example');
    await tester.enterText(_passwordField, 'wrong');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.textContaining('not right'), findsOneWidget);

    await tester.enterText(_passwordField, 'wrong again');
    await tester.pump();
    expect(find.textContaining('not right'), findsNothing);
  });

  testWidgets('a forced network failure shows the network message', (
    tester,
  ) async {
    await pumpAuth(
      tester,
      initialLocation: RouteNames.signIn,
      controls: MockControls(latency: Duration.zero, failNetwork: true),
    );

    await tester.enterText(_emailField, 'amina@tandem.example');
    await tester.enterText(_passwordField, demoPassword);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(
      find.text('No connection. Check your network and try again.'),
      findsOneWidget,
    );
    // The form keeps what was typed.
    expect(_passwordText(tester), demoPassword);
  });

  testWidgets('signing in goes to the reminders prompt the first time', (
    tester,
  ) async {
    final h = await pumpAuth(tester, initialLocation: RouteNames.signIn);

    await tester.enterText(_emailField, 'amina@tandem.example');
    await tester.enterText(_passwordField, demoPassword);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(h.container.read(authStateProvider).isSignedIn, isTrue);
    expect(find.text('reminders-page'), findsOneWidget);
  });

  testWidgets('signing in goes to the team gate once reminders were seen', (
    tester,
  ) async {
    await pumpAuth(
      tester,
      initialLocation: RouteNames.signIn,
      reminderPromptSeen: true,
    );

    await tester.enterText(_emailField, 'amina@tandem.example');
    await tester.enterText(_passwordField, demoPassword);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    // Home needs a team, which is not known yet, so the guard sends the person
    // through the gate.
    expect(find.text('gate-page'), findsOneWidget);
  });

  testWidgets('the keyboard done key submits', (tester) async {
    final h = await pumpAuth(
      tester,
      initialLocation: RouteNames.signIn,
      reminderPromptSeen: true,
    );

    await tester.enterText(_emailField, 'amina@tandem.example');
    await tester.enterText(_passwordField, demoPassword);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(h.container.read(authStateProvider).isSignedIn, isTrue);
  });

  testWidgets('the show/hide toggle reveals the password', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpAuth(tester, initialLocation: RouteNames.signIn);

    expect(tester.widget<TextField>(_passwordField).obscureText, isTrue);
    await tester.tap(find.bySemanticsLabel('Show password'));
    await tester.pump();
    expect(tester.widget<TextField>(_passwordField).obscureText, isFalse);
    expect(find.bySemanticsLabel('Hide password'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('forgot password opens the reset screen', (tester) async {
    await pumpAuth(tester, initialLocation: RouteNames.signIn);

    await tester.tap(find.text('Forgot your password?'));
    await tester.pumpAndSettle();
    expect(find.text('reset-page'), findsOneWidget);
  });

  testWidgets('"create one" opens sign-up', (tester) async {
    await pumpAuth(tester, initialLocation: RouteNames.signIn);

    await tester.tap(find.text('No account yet? Create one'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
  });

  group('layout', () {
    for (final scale in <double>[1, 2]) {
      testWidgets('320x568 at text scale $scale: no overflow', (tester) async {
        await pumpAuth(
          tester,
          initialLocation: RouteNames.signIn,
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
          initialLocation: RouteNames.signIn,
          size: const Size(320, 568),
          textScale: scale,
          locale: const Locale('ar'),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('meets the tap target and label guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpAuth(tester, initialLocation: RouteNames.signIn);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });
}
