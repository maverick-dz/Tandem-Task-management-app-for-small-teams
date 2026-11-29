import 'package:flutter/material.dart';
import 'package:tandem/core/domain/models/team_member_view_model.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_text.dart';
import 'package:tandem/core/widgets/avatar_initial.dart';
import 'package:tandem/features/teams/presentation/widgets/role_badge.dart';
import 'package:tandem/features/teams/presentation/widgets/team_labels.dart';

/// One person on the members screen (013): avatar, name, a "You" mark, the
/// role, and "Only Admin" for the one Admin of a team.
///
/// [onTap] is null for people who may not change roles: the row is then plain
/// text, not a button. Names can mix Arabic and Latin letters and be long, so
/// the name wraps instead of pushing the role off the row.
class TeamMemberRow extends StatelessWidget {
  const TeamMemberRow({required this.member, required this.onTap, super.key});

  final TeamMemberView member;
  final VoidCallback? onTap;

  static const List<Color> _tints = <Color>[
    AppColors.tintRose,
    AppColors.tintSand,
    AppColors.tintSky,
    AppColors.tintLilac,
  ];

  Color get _tint {
    final sum = member.userId.codeUnits.fold<int>(0, (a, b) => a + b);
    return _tints[sum % _tints.length];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final roleName = teamRoleLabel(l10n, member.role);
    final spoken = <String>[
      member.fullName,
      if (member.isCurrentUser) l10n.teams_youBadge,
      roleName,
      if (member.isLastAdmin) l10n.teams_lastAdminCaption,
    ].join('. ');
    final radius = BorderRadius.circular(AppRadius.card);

    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.minTap),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: <Widget>[
            AvatarInitial(initial: member.initial, tint: _tint, size: 40),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  AppText(
                    member.fullName,
                    style: type.bodyMedium(),
                    maxLines: 2,
                  ),
                  if (member.isCurrentUser || member.isLastAdmin) ...<Widget>[
                    const SizedBox(height: AppSpacing.xxs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      children: <Widget>[
                        if (member.isCurrentUser)
                          Text(l10n.teams_youBadge, style: type.caption()),
                        if (member.isLastAdmin)
                          Text(
                            l10n.teams_lastAdminCaption,
                            style: type.caption(color: AppColors.accent),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            RoleBadge(role: member.role),
            if (onTap != null) ...<Widget>[
              const SizedBox(width: AppSpacing.xs),
              const ExcludeSemantics(
                child: Icon(Icons.chevron_right_rounded, size: 22),
              ),
            ],
          ],
        ),
      ),
    );

    return Semantics(
      button: onTap != null,
      container: true,
      label: spoken,
      excludeSemantics: true,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          color: AppColors.light,
          border: Border.all(color: AppColors.rule),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: onTap == null
              ? content
              : InkWell(onTap: onTap, borderRadius: radius, child: content),
        ),
      ),
    );
  }
}
