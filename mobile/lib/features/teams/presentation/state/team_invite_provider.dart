import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/domain/models/team_invite_model.dart';
import 'package:tandem/features/teams/data/team_repository.dart';

/// The text people share: the link form of an invite code. It is the form the
/// join screen reads back (`extractInviteCodeFromLink`). `tandem.example` is a
/// reserved example domain: the prototype has no real link.
String inviteLinkFor(String code) => 'tandem.example/join/$code';

/// "QX47MP" as "QX4 7MP", the way the design shows it. Only for display: the
/// code itself has no space.
String inviteCodeSpaced(String code) =>
    code.length == 6 ? '${code.substring(0, 3)} ${code.substring(3)}' : code;

/// The invite of one team (screen 019). Only an Admin gets it: anyone else
/// gets `forbidden`, so the code never reaches a screen that must not show it.
///
/// Follows the signed-in account. No automatic retry (Riverpod 3 retries by
/// default): the screen has its own "Try again" button.
final teamInviteProvider = FutureProvider.autoDispose
    .family<TeamInvite, String>((ref, teamId) async {
      final userId = ref.watch(signedInUserProvider.select((u) => u?.id));
      if (userId == null) {
        // Signed out: the router moves away. Nothing to load.
        return Future<TeamInvite>.error(StateError('signed out'));
      }
      return ref
          .read(teamRepositoryProvider)
          .getInvite(userId: userId, teamId: teamId);
    }, retry: (_, _) => null);
