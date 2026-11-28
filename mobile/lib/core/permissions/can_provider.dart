import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/permissions/permission.dart';
import 'package:tandem/core/permissions/role_permissions.dart';

/// Whether the person may do [permission] in the active team. False when no
/// team is active. Hiding things with this is UX only; the backend decides.
final canProvider = Provider.family<bool, Permission>(
  (ref, permission) => can(ref.watch(activeRoleProvider), permission),
);
