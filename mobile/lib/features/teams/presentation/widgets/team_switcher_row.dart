import 'package:flutter/material.dart';
import 'package:tandem/core/domain/models/team_with_role_model.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_text.dart';
import 'package:tandem/features/teams/presentation/widgets/team_labels.dart';

/// One team in the switcher (screen 020): its name, the person's role and the
/// number of members. The current team is marked with a check, a caption and
/// `selected` in the semantics, never by colour alone.
class TeamSwitcherRow extends StatelessWidget {
  const TeamSwitcherRow({
    required this.team,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final TeamWithRole team;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final detail = l10n.teams_switcherRowDetail(
      teamRoleLabel(l10n, team.role),
      l10n.teams_membersCount(team.memberCount),
    );
    final radius = BorderRadius.circular(AppRadius.card);
    final edge = selected ? AppColors.accent : AppColors.rule;
    final spoken = selected
        ? '${team.name}. $detail. ${l10n.teams_switcherCurrent}'
        : '${team.name}. $detail';

    return Semantics(
      button: true,
      selected: selected,
      label: spoken,
      excludeSemantics: true,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          color: selected ? AppColors.accentSoft : AppColors.light,
          border: Border.all(color: edge),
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
                          AppText(
                            team.name,
                            style: type.bodyMedium(),
                            maxLines: 2,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          AppText(detail, style: type.caption()),
                          if (selected) ...<Widget>[
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              l10n.teams_switcherCurrent,
                              style: type.caption(color: AppColors.accent),
                            ),
                          ],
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
