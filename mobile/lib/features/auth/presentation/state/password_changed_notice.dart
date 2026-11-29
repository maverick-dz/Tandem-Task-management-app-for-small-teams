import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A one-shot note for sign-in: "Your password was changed".
///
/// "Choose a new password" sets it after a successful save and goes to
/// sign-in, which shows it until the person starts typing. It carries no
/// data, so there is nothing to leak between accounts.
class PasswordChangedNotice extends Notifier<bool> {
  @override
  bool build() => false;

  void show() => state = true;

  void clear() {
    if (state) state = false;
  }
}

final passwordChangedNoticeProvider =
    NotifierProvider<PasswordChangedNotice, bool>(PasswordChangedNotice.new);
