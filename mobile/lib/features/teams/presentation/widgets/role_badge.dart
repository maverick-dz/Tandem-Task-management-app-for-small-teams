import 'package:flutter/material.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/features/teams/presentation/widgets/team_labels.dart';

/// A small pill with the name of a role. The role is always written out: the
/// tint only helps, it never carries the meaning.
class RoleBadge extends StatelessWidget {
  const RoleBadge({required this.role, super.key});

  final Role role;

  @override
  Widget build(BuildContext context) {
    final label = teamRoleLabel(context.l10n, role);
    final isAdmin = role == Role.admin;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 112),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isAdmin ? AppColors.accentSoft : AppColors.light,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: isAdmin ? AppColors.accent : AppColors.rule,
          ),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xxs,
          ),
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: context.type.caption(color: AppColors.ink),
          ),
        ),
      ),
    );
  }
}
