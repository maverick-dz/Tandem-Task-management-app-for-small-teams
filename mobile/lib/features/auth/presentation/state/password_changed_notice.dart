import 'package:flutter_bloc/flutter_bloc.dart';

/// A one-shot note for sign-in: "Your password was changed".
///
/// "Choose a new password" sets it after a successful save and goes to
/// sign-in, which shows it until the person starts typing. It carries no
/// data, so there is nothing to leak between accounts.
class PasswordChangedNoticeCubit extends Cubit<bool> {
  PasswordChangedNoticeCubit() : super(false);

  void show() => emit(true);

  void clear() {
    if (state) emit(false);
  }
}
