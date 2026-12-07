// ignore_for_file: unnecessary_this

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tandem/core/context/active_team.dart';
import 'package:tandem/core/context/auth_state.dart';
import 'package:tandem/core/network/connectivity.dart';
import 'package:tandem/core/network/current_user.dart';
import 'package:tandem/core/permissions/permission.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/permissions/role_permissions.dart';

/// Convenient readers/watchers over core Cubits for UI widgets.
extension AppContext on BuildContext {
  CurrentUser? watchSignedInUser() =>
      this.select<AuthCubit, CurrentUser?>((c) => c.state.user);

  CurrentUser? readSignedInUser() => this.read<AuthCubit>().state.user;

  bool watchCan(Permission permission) =>
      can(this.select<ActiveTeamCubit, Role?>((c) => c.state.role), permission);

  bool readCan(Permission permission) =>
      can(this.read<ActiveTeamCubit>().state.role, permission);

  bool watchIsOffline() =>
      this.select<ConnectivityCubit, bool>((c) => !c.state);

  bool readIsOffline() => !this.read<ConnectivityCubit>().state;
}
