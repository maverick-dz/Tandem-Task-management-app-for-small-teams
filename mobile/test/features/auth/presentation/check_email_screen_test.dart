import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/features/auth/presentation/screens/check_email_screen.dart';
import 'package:tandem/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:tandem/features/auth/presentation/state/password_reset_controller.dart';

import 'auth_test_harness.dart';

const String _email = 'amina@tandem.example';

final Map<String, WidgetBuilder> _screens = <String, WidgetBuilder>{
  RouteNames.resetPassword: (_) => const ResetPasswordScreen(),
  RouteNames.checkEmail: (_) => const CheckEmailScreen(),
};

/// Opens "Check your email" the way a person does: through the reset form.
Future<AuthHarness> _openCheckEmail(
  WidgetTester tester, {
  MockControls? controls,
  Locale? locale,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  final h = await pumpAuth(
    tester,
    initialLocation: RouteNames.resetPassword,
    screens: _screens,
    controls: controls,
    locale: locale,
    size: size,
    textScale: textScale,
  );
  await tester.enterText(find.byType(TextField), _email);
  await tester.tap(find.byType(AppButton));
  await tester.pumpAndSettle();
  return h;
}

/// For layout tests on tiny screens at large text: the form may scroll, so
/// the request is made through the controller and the screen is opened by
/// route.
Future<AuthHarness> _openCheckEmailDirect(
  WidgetTester tester, {
  required Size size,
  required double textScale,
  Locale? locale,
}) async {
  final h = await pumpAuth(
    tester,
    initialLocation: RouteNames.resetPassword,
    screens: _screens,
    locale: locale,
    size: size,
    textScale: textScale,
  );
  await tester.runAsync(
    () => h.container
        .read(passwordResetControllerProvider.notifier)
        .request(_email),
  );
  h.router.go(RouteNames.checkEmail);
  await tester.pumpAndSettle();
  return h;
}

void main() {
  testWidgets('shows the heading, address, notice and all three actions', (
    tester,
  ) async {
    await _openCheckEmail(tester);

    expect(find.text('Check your email'), findsOneWidget);
    expect(
      find.text(
        'If an account exists for this email, a reset link is on its way.',
      ),
      findsOneWidget,
    );
    expect(find.text(_email), findsOneWidget);
    expect(find.text('This is a prototype. No email is sent.'), findsOneWidget);
    expect(find.text('Continue with the simulated link'), findsOneWidget);
    expect(find.text('Back to sign in'), findsOneWidget);
    expect(find.text('Send again'), findsOneWidget);
    // The request is already sent, so there is no back arrow (screen 017).
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
  });

  testWidgets('the address is always read left to right', (tester) async {
    await _openCheckEmail(tester, locale: const Locale('ar'));

    // Even in Arabic, where the page itself runs right to left.
    expect(
      Directionality.of(tester.element(find.text(_email))),
      TextDirection.ltr,
    );
  });

  testWidgets('"Continue with the simulated link" opens the new-password '
      'screen', (tester) async {
    await _openCheckEmail(tester);

    await tester.tap(find.text('Continue with the simulated link'));
    await tester.pumpAndSettle();

    expect(find.text('new-password-page'), findsOneWidget);
  });

  testWidgets('"Back to sign in" goes to sign-in and forgets the request', (
    tester,
  ) async {
    final h = await _openCheckEmail(tester);

    await tester.tap(find.text('Back to sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(h.container.read(passwordResetControllerProvider).email, isEmpty);
  });

  testWidgets('"Send again" confirms that the link was requested again', (
    tester,
  ) async {
    await _openCheckEmail(tester);
    expect(find.text('We sent the link again.'), findsNothing);

    await tester.tap(find.text('Send again'));
    await tester.pumpAndSettle();

    expect(find.text('We sent the link again.'), findsOneWidget);
    // Still on the same screen, with the same address.
    expect(find.text('Check your email'), findsOneWidget);
    expect(find.text(_email), findsOneWidget);
  });

  testWidgets('"Send again" restarts the simulated request', (tester) async {
    final h = await _openCheckEmail(tester);
    final userId = h.store.findUserByEmail(_email)!.id;
    final firstRequest = h.store.latestPasswordReset(userId)!.id;

    await tester.tap(find.text('Send again'));
    await tester.pumpAndSettle();

    // A new simulated request replaced the first one.
    expect(h.store.latestPasswordReset(userId)!.id, isNot(firstRequest));
  });

  testWidgets('a failed resend shows the network message, not the '
      'confirmation', (tester) async {
    final controls = MockControls.instant();
    await _openCheckEmail(tester, controls: controls);

    controls.failNext();
    await tester.tap(find.text('Send again'));
    await tester.pumpAndSettle();

    expect(
      find.text('No connection. Check your network and try again.'),
      findsOneWidget,
    );
    expect(find.text('We sent the link again.'), findsNothing);
    // The address stays, so the person can try again.
    expect(find.text(_email), findsOneWidget);

    await tester.tap(find.text('Send again'));
    await tester.pumpAndSettle();
    expect(find.text('We sent the link again.'), findsOneWidget);
    expect(find.textContaining('No connection'), findsNothing);
  });

  testWidgets('opening it without a request starts from the form', (
    tester,
  ) async {
    await pumpAuth(
      tester,
      initialLocation: RouteNames.checkEmail,
      screens: _screens,
    );

    expect(find.text('Reset your password'), findsOneWidget);
    expect(find.text('Check your email'), findsNothing);
  });

  group('layout', () {
    for (final scale in <double>[1, 2]) {
      testWidgets('320x568 at text scale $scale: no overflow', (tester) async {
        await _openCheckEmailDirect(
          tester,
          size: const Size(320, 568),
          textScale: scale,
        );
        expect(find.text('Check your email'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Arabic, 320x568 at text scale $scale: no overflow', (
        tester,
      ) async {
        await _openCheckEmailDirect(
          tester,
          size: const Size(320, 568),
          textScale: scale,
          locale: const Locale('ar'),
        );
        expect(find.text(_email), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('meets the tap target and label guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await _openCheckEmail(tester);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });
}
