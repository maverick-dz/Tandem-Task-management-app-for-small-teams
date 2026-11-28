/// Where the current simulated password-reset request stands.
///
/// There is no token string in the prototype: the screens read this instead.
enum ResetStatus {
  /// No usable request: none was made, the email is unknown (which looks the
  /// same as a real request) or the person signed out.
  none,

  /// A request exists and can still be completed.
  pending,

  /// The request is older than 30 minutes.
  expired,

  /// The request already set a new password.
  used,
}
