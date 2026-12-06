import 'package:flutter/material.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/router/navigation.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/features/teams/presentation/widgets/role_badge.dart';
import 'package:tandem/features/teams/presentation/widgets/team_labels.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_page.dart';

/// Screen 021 (Arabic: 101): what each role can do. Static: it needs no data,
/// so it has no loading or error state.
class RolesInfoScreen extends StatelessWidget {
  const RolesInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TeamsPage(
      title: l10n.teams_rolesInfoTitle,
      subtitle: l10n.teams_rolesInfoIntro,
      onBack: () {
        if (context.canGoBack()) {
          context.goBack<void>();
        } else {
          context.goTo<void>(RouteNames.home);
        }
      },
      actions: const <Widget>[],
      children: <Widget>[
        _RoleCard(role: Role.admin, text: l10n.teams_rolesInfoAdminCan),
        const SizedBox(height: AppSpacing.sm),
        _RoleCard(role: Role.manager, text: l10n.teams_rolesInfoManagerCan),
        const SizedBox(height: AppSpacing.sm),
        _RoleCard(role: Role.member, text: l10n.teams_rolesInfoMemberCan),
      ],
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({required this.role, required this.text});

  final Role role;
  final String text;

  @override
  Widget build(BuildContext context) {
    final name = teamRoleLabel(context.l10n, role);
    return Semantics(
      container: true,
      label: '$name. $text',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.light,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.rule),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: RoleBadge(role: role),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(text, style: context.type.caption()),
            ],
          ),
        ),
      ),
    );
  }
}
