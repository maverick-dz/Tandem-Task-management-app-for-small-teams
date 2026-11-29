import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/features/auth/presentation/screens/check_email_screen.dart';
import 'package:tandem/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:tandem/features/auth/presentation/state/password_reset_controller.dart';

import 'auth_test_harness.dart';

Finder get _emailField => find.byType(TextField);

String _emailText(WidgetTester tester) =>
    tester.widget<TextField>(_emailField).controller!.text;

final Map<String, WidgetBuilder> _screens = <String, WidgetBuilder>{
  RouteNames.resetPassword: (_) => const ResetPasswordScreen(),
  RouteNames.checkEmail: (_) => const CheckEmailScreen(),
};

Future<AuthHarness> _pump(
  WidgetTester tester, {
  String location = RouteNames.resetPassword,
  MockControls? controls,
  Locale? locale,
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpAuth(
  tester,
  initialLocation: location,
  screens: _screens,
  controls: controls,
  locale: locale,
  size: size,
  textScale: textScale,
);

Future<void> _send(WidgetTester tester, String email) async {
  await tester.enterText(_emailField, email);
  await tester.tap(find.byType(AppButton));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the heading, subtitle, field and action', (tester) async {
    await _pump(tester);

    expect(find.text('Reset your password'), findsOneWidget);
    expect(
      find.text(
        'Enter your email and we will send you a link to choose a new password.',
      ),
      findsOneWidget,
    );
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Send reset link'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
  });

  testWidgets('an invalid address shows a message and stays', (tester) async {
    await _pump(tester);

    await _send(tester, 'not-an-email');

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Reset your password'), findsOneWidget);
    expect(find.text('Check your email'), findsNothing);
  });

  testWidgets('an empty field shows the same message', (tester) async {
    await _pump(tester);

    await tester.tap(find.byType(AppButton));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
  });

  testWidgets('a known address leads to "Check your email"', (tester) async {
    final h = await _pump(tester);

    await _send(tester, 'amina@tandem.example');

    expect(find.text('Check your email'), findsOneWidget);
    expect(find.text('amina@tandem.example'), findsOneWidget);
    expect(
      h.container.read(passwordResetControllerProvider).email,
      'amina@tandem.example',
    );
  });

  testWidgets('an unknown address looks exactly the same', (tester) async {
    await _pump(tester);

    await _send(tester, 'nobody@tandem.example');

    expect(find.text('Check your email'), findsOneWidget);
    expect(find.text('nobody@tandem.example'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsNothing);
  });

  testWidgets('spaces around the address are trimmed', (tester) async {
    final h = await _pump(tester);

    await _send(tester, '  amina@tandem.example  ');

    expect(find.text('Check your email'), findsOneWidget);
    expect(
      h.container.read(passwordResetControllerProvider).email,
      'amina@tandem.example',
    );
  });

  testWidgets('a network failure shows a banner, keeps the address, and '
      'a second try works', (tester) async {
    final controls = MockControls.instant()..failNext();
    await _pump(tester, controls: controls);

    await _send(tester, 'amina@tandem.example');

    expect(
      find.text('No connection. Check your network and try again.'),
      findsOneWidget,
    );
    expect(_emailText(tester), 'amina@tandem.example');
    expect(find.text('Check your email'), findsNothing);

    await tester.tap(find.byType(AppButton));
    await tester.pumpAndSettle();
    expect(find.text('Check your email'), findsOneWidget);
  });

  testWidgets('typing again removes the message', (tester) async {
    await _pump(tester);

    await _send(tester, 'oops');
    expect(find.text('Enter a valid email address.'), findsOneWidget);

    await tester.enterText(_emailField, 'oops@');
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsNothing);
  });

  testWidgets('back returns to sign-in when it was opened from there', (
    tester,
  ) async {
    await _pump(tester, location: RouteNames.signIn);

    await tester.tap(find.text('Forgot your password?'));
    await tester.pumpAndSettle();
    expect(find.text('Reset your password'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('back goes to sign-in when there is nothing to go back to', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('the system back from "Check your email" lands on sign-in', (
    tester,
  ) async {
    final h = await _pump(tester, location: RouteNames.signIn);

    await tester.tap(find.text('Forgot your password?'));
    await tester.pumpAndSettle();
    await _send(tester, 'amina@tandem.example');
    expect(find.text('Check your email'), findsOneWidget);

    // The reset form was replaced, so back skips it.
    h.router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('coming back shows the address typed before', (tester) async {
    final h = await _pump(tester);

    await _send(tester, 'amina@tandem.example');
    expect(find.text('Check your email'), findsOneWidget);

    h.router.go(RouteNames.resetPassword);
    await tester.pumpAndSettle();
    expect(_emailText(tester), 'amina@tandem.example');
  });

  group('layout', () {
    for (final scale in <double>[1, 2]) {
      testWidgets('320x568 at text scale $scale: no overflow', (tester) async {
        await _pump(tester, size: const Size(320, 568), textScale: scale);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Arabic, 320x568 at text scale $scale: no overflow', (
        tester,
      ) async {
        await _pump(
          tester,
          size: const Size(320, 568),
          textScale: scale,
          locale: const Locale('ar'),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('meets the tap target and label guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });
}
