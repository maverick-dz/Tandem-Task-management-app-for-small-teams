import 'package:flutter/material.dart';
import 'package:tandem/core/domain/models/alert_view_model.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_text.dart';
import 'package:tandem/core/widgets/avatar_initial.dart';
import 'package:tandem/features/notifications/presentation/widgets/alert_text.dart';

const List<Color> _tints = <Color>[
  AppColors.tintRose,
  AppColors.tintSand,
  AppColors.tintSky,
  AppColors.tintLilac,
];

/// One alert in the list (screen 012, Arabic 096).
///
/// Unread is never shown by colour alone: the sentence is bold, there is a dot
/// with the word "New", and the spoken label says "Unread". A read alert is
/// plain text on the page colour and its spoken label says "Read".
class AlertRow extends StatelessWidget {
  const AlertRow({
    required this.alert,
    required this.now,
    required this.showTeamChip,
    required this.onTap,
    super.key,
  });

  final AlertView alert;

  /// The time that "5 minutes ago" is counted from.
  final DateTime now;

  /// Show the team name as a chip (the person is in two or more teams).
  final bool showTeamChip;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final sentence = alertSentence(l10n, alert);
    final time = relativeTime(l10n, alert.createdAt, now);
    final state = alert.isRead
        ? l10n.notifications_alertsRead
        : l10n.notifications_alertsUnread;
    final teamName = alert.teamName;
    final radius = BorderRadius.circular(AppRadius.card);

    return Semantics(
      button: true,
      label: '$sentence $time. $state',
      excludeSemantics: true,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          color: alert.isRead ? AppColors.paper : AppColors.light,
          border: Border.all(color: AppColors.rule),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _Avatar(name: alert.actorName),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          AppText(
                            sentence,
                            maxLines: 5,
                            style: alert.isRead
                                ? type.body(color: AppColors.ink2)
                                : type.bodyMedium().copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontVariations: const <FontVariation>[
                                      FontVariation('wght', 700),
                                    ],
                                  ),
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xxs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              if (!alert.isRead)
                                _NewBadge(
                                  key: ValueKey<String>(
                                    'alert-unread-${alert.id}',
                                  ),
                                ),
                              AppText(time, style: type.caption()),
                              if (showTeamChip &&
                                  teamName != null &&
                                  teamName.trim().isNotEmpty)
                                _TeamChip(
                                  key: ValueKey<String>(
                                    'alert-team-${alert.id}',
                                  ),
                                  name: teamName,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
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

/// The person who did it, or a bell when nobody did (reminders, summaries).
class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final who = name;
    if (who == null || who.trim().isEmpty) {
      return ExcludeSemantics(
        child: Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.paper3,
          ),
          child: const Icon(
            Icons.notifications_none_rounded,
            size: 18,
            color: AppColors.accentDeep,
          ),
        ),
      );
    }
    return AvatarInitial(
      initial: alertInitial(who),
      tint: _tints[who.runes.fold<int>(0, (a, b) => a + b) % _tints.length],
    );
  }
}

/// A dot and the word "New": text and a shape, not just a colour.
class _NewBadge extends StatelessWidget {
  const _NewBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const SizedBox(
          width: 8,
          height: 8,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.accent,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xxs),
        Text(
          context.l10n.notifications_alertsNew,
          style: context.type.label(color: AppColors.accentDeep),
        ),
      ],
    );
  }
}

class _TeamChip extends StatelessWidget {
  const _TeamChip({required this.name, super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 180),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.rule),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.xs,
            vertical: 2,
          ),
          child: AppText(name, maxLines: 1, style: context.type.caption()),
        ),
      ),
    );
  }
}
