import 'dart:async';

import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/models/team_invite_model.dart';
import 'package:tandem/core/state/load_cubit.dart';
import 'package:tandem/features/teams/data/team_repository.dart';
import 'package:tandem/core/network/api_client.dart';

/// The text people share: the link form of an invite code. It is the form the
/// join screen reads back (`extractInviteCodeFromLink`). `tandem.example` is a
/// reserved example domain: the prototype has no real link.
String inviteLinkFor(String code) =>
    '${Uri.parse(apiBaseUrl).origin}/join/$code';

/// "QX47MP" as "QX4 7MP", the way the design shows it. Only for display: the
/// code itself has no space.
String inviteCodeSpaced(String code) =>
    code.length == 6 ? '${code.substring(0, 3)} ${code.substring(3)}' : code;

/// The invite of one team (screen 019). Only an Admin gets it: anyone else
/// gets `forbidden`, so the code never reaches a screen that must not show it.
class TeamInviteCubit extends LoadCubit<TeamInvite> {
  TeamInviteCubit({
    required this.teamId,
    required TeamRepository repository,
    required AuthCubit authCubit,
  }) : _repository = repository,
       _authCubit = authCubit,
       _lastUserId = authCubit.state.user?.id {
    track(
      authCubit.stream.listen((auth) {
        final nextUserId = auth.user?.id;
        if (nextUserId == _lastUserId) return;
        _lastUserId = nextUserId;
        if (!isClosed) unawaited(restart());
      }),
    );
    unawaited(load());
  }

  final String teamId;
  final TeamRepository _repository;
  final AuthCubit _authCubit;
  String? _lastUserId;

  @override
  Future<TeamInvite> fetch() async {
    final userId = _authCubit.state.user?.id;
    if (userId == null) {
      // Signed out: the router moves away. Nothing to load.
      return Future<TeamInvite>.error(StateError('signed out'));
    }
    return _repository.getInvite(userId: userId, teamId: teamId);
  }
}
