import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/features/auth/presentation/screens/check_email_screen.dart';
import 'package:tandem/features/auth/presentation/screens/new_password_screen.dart';
import 'package:tandem/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:tandem/features/auth/presentation/state/password_reset_controller.dart';

import 'auth_test_harness.dart';

const String _email = 'amina@tandem.example';
const String _newPassword = 'brand-new-pass';
const String _doneNote = 'Your password was changed. Sign in with the new one.';

Finder get _newField => find.byType(TextField).at(0);
Finder get _confirmField => find.byType(TextField).at(1);

String? _errorOf(WidgetTester tester, Finder field) =>
    tester.widget<TextField>(field).decoration?.errorText;

final Map<String, WidgetBuilder> _screens = <String, WidgetBuilder>{
  RouteNames.resetPassword: (_) => const ResetPasswordScreen(),
  RouteNames.checkEmail: (_) => const CheckEmailScreen(),
  RouteNames.newPassword: (_) => const NewPasswordScreen(),
};

/// Opens "Choose a new password" the way a person does: reset form, check
/// your email, then the simulated link.
Future<AuthHarness> _open(
  WidgetTester tester, {
  String email = _email,
  MockControls? controls,
  Duration waitBeforeLink = Duration.zero,
  Locale? locale,
}) async {
  final h = await pumpAuth(
    tester,
    initialLocation: RouteNames.resetPassword,
    screens: _screens,
    controls: controls,
    locale: locale,
  );
  await tester.enterText(find.byType(TextField), email);
  await tester.tap(find.byType(AppButton));
  await tester.pumpAndSettle();
  h.clock.advance(waitBeforeLink);
  await tester.tap(find.text('Continue with the simulated link'));
  await tester.pumpAndSettle();
  return h;
}

/// For tiny screens at large text, where the form scrolls: the request is made
/// through the controller and the screen is opened by route.
Future<AuthHarness> _openDirect(
  WidgetTester tester, {
  required double textScale,
  Locale? locale,
}) async {
  final h = await pumpAuth(
    tester,
    initialLocation: RouteNames.resetPassword,
    screens: _screens,
    locale: locale,
    size: const Size(320, 568),
    textScale: textScale,
  );
  await tester.runAsync(
    () => h.container
        .read(passwordResetControllerProvider.notifier)
        .request(_email),
  );
  h.router.go(RouteNames.newPassword);
  await tester.pumpAndSettle();
  return h;
}

Future<void> _fill(
  WidgetTester tester, {
  String password = _newPassword,
  String? confirmation,
}) async {
  await tester.enterText(_newField, password);
  await tester.enterText(_confirmField, confirmation ?? password);
}

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.text('Save new password'));
  await tester.pumpAndSettle();
}

void main() {
  group('form', () {
    testWidgets('shows the heading, subtitle, two fields and the action', (
      tester,
    ) async {
      await _open(tester);

      expect(find.text('Choose a new password'), findsOneWidget);
      expect(find.text('Use at least 8 characters.'), findsOneWidget);
      expect(find.text('New password'), findsOneWidget);
      expect(find.text('Confirm password'), findsOneWidget);
      expect(find.text('Save new password'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    });

    testWidgets('empty fields ask for a password', (tester) async {
      await _open(tester);

      await _save(tester);

      expect(_errorOf(tester, _newField), 'Enter your password.');
      expect(find.text('Choose a new password'), findsOneWidget);
    });

    testWidgets('a short password is refused', (tester) async {
      await _open(tester);

      await _fill(tester, password: 'short');
      await _save(tester);

      expect(_errorOf(tester, _newField), 'Use at least 8 characters.');
    });

    testWidgets('a different confirmation is refused', (tester) async {
      await _open(tester);

      await _fill(tester, confirmation: 'something-else');
      await _save(tester);

      expect(_errorOf(tester, _confirmField), 'The passwords do not match.');
      expect(_errorOf(tester, _newField), isNull);
    });

    testWidgets('typing again removes the message', (tester) async {
      await _open(tester);

      await _fill(tester, confirmation: 'something-else');
      await _save(tester);
      expect(_errorOf(tester, _confirmField), isNotNull);

      await tester.enterText(_confirmField, 'brand-new-pas');
      await tester.pump();
      expect(_errorOf(tester, _confirmField), isNull);
    });

    testWidgets('the keyboard done key saves', (tester) async {
      await _open(tester);

      await _fill(tester);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('a network failure keeps the fields and the next try works', (
      tester,
    ) async {
      final controls = MockControls.instant();
      await _open(tester, controls: controls);

      await _fill(tester);
      controls.failNext();
      await _save(tester);

      expect(
        find.text('No connection. Check your network and try again.'),
        findsOneWidget,
      );
      expect(
        tester.widget<TextField>(_newField).controller!.text,
        _newPassword,
      );
      expect(find.text('Choose a new password'), findsOneWidget);

      await _save(tester);
      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('back returns to "Check your email"', (tester) async {
      await _open(tester);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Check your email'), findsOneWidget);
    });
  });

  group('success', () {
    testWidgets('goes to sign-in with a note and signs nobody in', (
      tester,
    ) async {
      final h = await _open(tester);

      await _fill(tester);
      await _save(tester);

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text(_doneNote), findsOneWidget);
      expect(h.container.read(authStateProvider).isSignedIn, isFalse);
    });

    testWidgets('the new password works and the old one does not', (
      tester,
    ) async {
      final h = await _open(tester);
      await _fill(tester);
      await _save(tester);

      // Old password first.
      await tester.enterText(find.byType(TextField).at(0), _email);
      await tester.enterText(find.byType(TextField).at(1), demoPassword);
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.textContaining('not right'), findsOneWidget);
      expect(h.container.read(authStateProvider).isSignedIn, isFalse);

      // Then the new one.
      await tester.enterText(find.byType(TextField).at(1), _newPassword);
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(h.container.read(authStateProvider).isSignedIn, isTrue);
    });

    testWidgets('the note goes away when the person starts typing', (
      tester,
    ) async {
      await _open(tester);
      await _fill(tester);
      await _save(tester);
      expect(find.text(_doneNote), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), 'a');
      await tester.pump();
      expect(find.text(_doneNote), findsNothing);
    });

    testWidgets('typing in the email field keeps its focus', (tester) async {
      await _open(tester);
      await _fill(tester);
      await _save(tester);
      expect(find.text(_doneNote), findsOneWidget);

      // The note above the fields goes away on the first keystroke. That must
      // not rebuild the field the person is typing in.
      await tester.enterText(find.byType(TextField).at(0), 'a');
      await tester.pump();

      final email = tester.state<EditableTextState>(
        find.byType(EditableText).at(0),
      );
      expect(email.widget.focusNode.hasFocus, isTrue);
      expect(email.widget.controller.text, 'a');
    });

    testWidgets('the used link no longer works', (tester) async {
      final h = await _open(tester);
      await _fill(tester);
      await _save(tester);

      h.router.go(RouteNames.newPassword);
      await tester.pumpAndSettle();

      expect(find.text('Link not valid'), findsOneWidget);
    });
  });

  group('link not valid', () {
    testWidgets('an expired link says so and offers a new one', (tester) async {
      await _open(tester, waitBeforeLink: const Duration(minutes: 31));

      expect(find.text('Link not valid'), findsOneWidget);
      expect(
        find.text('This link is invalid or has expired. Request a new one.'),
        findsOneWidget,
      );
      expect(find.text('Request a new link'), findsOneWidget);
      expect(find.text('Back to sign in'), findsOneWidget);
      expect(find.text('Choose a new password'), findsNothing);
    });

    testWidgets('a link still inside its 30 minutes works', (tester) async {
      await _open(tester, waitBeforeLink: const Duration(minutes: 29));

      expect(find.text('Choose a new password'), findsOneWidget);
    });

    testWidgets('an unknown address ends here, looking like any other', (
      tester,
    ) async {
      await _open(tester, email: 'nobody@tandem.example');

      expect(find.text('Link not valid'), findsOneWidget);
    });

    testWidgets('opening the screen without any request', (tester) async {
      await pumpAuth(
        tester,
        initialLocation: RouteNames.newPassword,
        screens: _screens,
      );

      expect(find.text('Link not valid'), findsOneWidget);
    });

    testWidgets('"Request a new link" opens the reset form', (tester) async {
      await _open(tester, waitBeforeLink: const Duration(minutes: 31));

      await tester.tap(find.text('Request a new link'));
      await tester.pumpAndSettle();

      expect(find.text('Reset your password'), findsOneWidget);
    });

    testWidgets('"Back to sign in" opens sign-in', (tester) async {
      await _open(tester, waitBeforeLink: const Duration(minutes: 31));

      await tester.tap(find.text('Back to sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('meets the tap target and label guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, waitBeforeLink: const Duration(minutes: 31));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });

  group('layout', () {
    for (final scale in <double>[1, 2]) {
      testWidgets('320x568 at text scale $scale: no overflow', (tester) async {
        await _openDirect(tester, textScale: scale);
        expect(find.text('Choose a new password'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Arabic, 320x568 at text scale $scale: no overflow', (
        tester,
      ) async {
        await _openDirect(tester, textScale: scale, locale: const Locale('ar'));
        expect(find.byType(NewPasswordScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the form meets the tap target and label guidelines', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });
}
