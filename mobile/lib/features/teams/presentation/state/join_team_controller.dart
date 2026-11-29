import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/core/mock/mock_errors.dart';
import 'package:tandem/core/network/api_error.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/features/teams/presentation/state/my_teams_controller.dart';

/// Why a code was not accepted. Both are shown under the field that was used.
enum JoinCodeIssue {
  /// Badly formed or unknown. The two look the same, so a person cannot probe
  /// which codes exist.
  invalid,

  /// The person is already in that team.
  alreadyMember,
}

/// What the join screen shows (screen 018).
class JoinTeamState {
  const JoinTeamState({
    this.submitting = false,
    this.error,
    this.codeIssue,
    this.issueOnLink = false,
  });

  final bool submitting;

  /// A failure that is not about the code (for example no network): a banner.
  final ApiError? error;
  final JoinCodeIssue? codeIssue;

  /// True when the code came from the invite-link field, so the message goes
  /// under that field.
  final bool issueOnLink;
}

/// The code at the end of a pasted invite link, such as
/// `tandem.example/join/QX47MP` or `https://tandem.example/join/QX47MP?x=1`.
///
/// Text with no slash is returned as it is (a code pasted into the link field).
/// The result is not normalised and not checked: `normalizeInviteCode` and the
/// repository do that.
String extractInviteCodeFromLink(String link) {
  var text = link.trim();
  final cut = text.indexOf(RegExp('[?#]'));
  if (cut >= 0) text = text.substring(0, cut);
  if (!text.contains('/')) return text;
  final parts = text.split('/').where((s) => s.trim().isNotEmpty).toList();
  return parts.isEmpty ? '' : parts.last;
}

/// Joins a team with a code or a link, makes it the active team and tells the
/// screen it may move on.
class JoinTeamController extends Notifier<JoinTeamState> {
  int _epoch = 0;

  @override
  JoinTeamState build() {
    // A different account starts from a clean form.
    ref.watch(signedInUserProvider.select((u) => u?.id));
    _epoch++;
    return const JoinTeamState();
  }

  bool _stale(int epoch, String userId) =>
      !ref.mounted ||
      epoch != _epoch ||
      ref.read(signedInUserProvider)?.id != userId;

  /// Called when the person edits either field.
  void clearMessages() {
    if (state.error == null && state.codeIssue == null) return;
    state = JoinTeamState(submitting: state.submitting);
  }

  /// Returns the team when it was joined and made active, or null when nothing
  /// happened (bad code, already submitting, failure, or a stale answer).
  /// Failures are in [JoinTeamState].
  ///
  /// The code field wins when both fields have text.
  Future<TeamWithRole?> submit({
    required String code,
    required String link,
  }) async {
    if (state.submitting) return null;

    final useLink = code.trim().isEmpty && link.trim().isNotEmpty;
    final raw = useLink ? extractInviteCodeFromLink(link) : code;

    if (validateInviteCode(raw) != null) {
      state = JoinTeamState(
        codeIssue: JoinCodeIssue.invalid,
        issueOnLink: useLink,
      );
      return null;
    }
    final user = ref.read(signedInUserProvider);
    if (user == null) return null;

    final epoch = _epoch;
    state = const JoinTeamState(submitting: true);
    try {
      final joined = await ref
          .read(teamRepositoryProvider)
          .joinTeam(userId: user.id, inviteCode: raw);
      if (_stale(epoch, user.id)) return null;

      ref.read(activeTeamProvider.notifier).select(joined);
      ref.invalidate(myTeamsControllerProvider);
      state = const JoinTeamState();
      return joined;
    } on ApiError catch (error) {
      if (_stale(epoch, user.id)) return null;
      state = switch (error.code) {
        codeInvalidInviteCode => JoinTeamState(
          codeIssue: JoinCodeIssue.invalid,
          issueOnLink: useLink,
        ),
        codeAlreadyMember => JoinTeamState(
          codeIssue: JoinCodeIssue.alreadyMember,
          issueOnLink: useLink,
        ),
        _ => JoinTeamState(error: error),
      };
      return null;
    } on Object {
      if (_stale(epoch, user.id)) return null;
      state = const JoinTeamState(error: ApiError(kind: ApiErrorKind.unknown));
      return null;
    }
  }
}

final joinTeamControllerProvider =
    NotifierProvider.autoDispose<JoinTeamController, JoinTeamState>(
      JoinTeamController.new,
    );
