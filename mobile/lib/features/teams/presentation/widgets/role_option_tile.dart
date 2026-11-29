import 'package:flutter/material.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/features/teams/presentation/widgets/team_labels.dart';

/// One role in the change-role sheet (screen 014): its name and what it can
/// do. The chosen one has a check and `selected` in the semantics, not only a
/// tint. The role name and its description are read together.
///
/// Feature-private until M builds a shared selectable option row (contract
/// request M-3). Then this file is replaced.
class RoleOptionTile extends StatelessWidget {
  const RoleOptionTile({
    required this.role,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final Role role;
  final bool selected;

  /// Null disables the tile (while saving).
  final VoidCallback? onTap;

  static String descriptionOf(BuildContext context, Role role) {
    final l10n = context.l10n;
    return switch (role) {
      Role.admin => l10n.teams_roleAdminDescription,
      Role.manager => l10n.teams_roleManagerDescription,
      Role.member => l10n.teams_roleMemberDescription,
    };
  }

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final name = teamRoleLabel(context.l10n, role);
    final description = descriptionOf(context, role);
    final radius = BorderRadius.circular(AppRadius.card);

    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: '$name. $description',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          color: selected ? AppColors.accentSoft : AppColors.light,
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.rule,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpacing.minTap),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(name, style: type.bodyMedium()),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(description, style: type.caption()),
                        ],
                      ),
                    ),
                    if (selected) ...<Widget>[
                      const SizedBox(width: AppSpacing.sm),
                      const Icon(
                        Icons.check_rounded,
                        size: 22,
                        color: AppColors.accent,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
