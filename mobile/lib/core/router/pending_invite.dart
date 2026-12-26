/// An invite code from a link, kept until the join screen can show it.
class PendingInvite {
  static String? code;

  static String? take() {
    final value = code;
    code = null;
    return value;
  }
}
