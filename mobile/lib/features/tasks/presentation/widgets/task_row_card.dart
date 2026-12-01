import 'package:flutter/material.dart';
import 'package:tandem/core/domain/models/task_view_model.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/utils/date_text.dart';
import 'package:tandem/core/utils/task_labels.dart';
import 'package:tandem/core/widgets/app_text.dart';
import 'package:tandem/core/widgets/avatar_initial.dart';
import 'package:tandem/core/widgets/date_stamp.dart';

/// One task card in the Tasks list (screens 007, 022, 029, 057).
class TaskRowCard extends StatelessWidget {
  const TaskRowCard({
    required this.task,
    required this.canToggle,
    required this.onTap,
    required this.onToggleDone,
    super.key,
  });

  final TaskView task;
  final bool canToggle;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggleDone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final dates = DateText.fromArb(
      weekdaysShort: l10n.common_weekdaysShort,
      monthsShort: l10n.common_monthsShort,
    );
    final isDone = task.isDone;
    final subtitle = taskOwnerLine(l10n, task);
    final radius = BorderRadius.circular(AppRadius.card);
    final localDeadline = task.deadline.toLocal();
    final completedAt = (task.completedAt ?? task.deadline).toLocal();
    final initial = task.assigneeName.trim().isEmpty
        ? '?'
        : String.fromCharCode(task.assigneeName.trim().runes.first);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: task.isOverdue ? AppColors.late : AppColors.light,
        borderRadius: radius,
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
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: AppSpacing.minTap,
                    height: AppSpacing.minTap,
                    child: Checkbox(
                      value: isDone,
                      onChanged: canToggle
                          ? (value) => onToggleDone(value ?? false)
                          : null,
                      activeColor: AppColors.accentSoft,
                      checkColor: AppColors.accentDeep,
                      side: BorderSide(
                        color: canToggle ? AppColors.muted : AppColors.rule,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  AvatarInitial(
                    initial: initial,
                    tint: avatarTintForId(task.assigneeId),
                    size: 32,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        AppText(
                          task.title,
                          maxLines: 2,
                          style: type.bodyMedium().copyWith(
                            decoration: isDone
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        AppText(
                          subtitle,
                          maxLines: 1,
                          style: type.caption(
                            color: task.isOverdue
                                ? AppColors.lateInk
                                : AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 32,
                    margin: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    color: AppColors.rule,
                  ),
                  if (isDone)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 88),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: DateStamp(
                          lines: <String>[
                            l10n.tasks_doneLabel,
                            '${dates.weekday(completedAt)} ${dates.time(completedAt)}',
                          ],
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        maxWidth: 88,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: AppText(
                          dates.stub(localDeadline),
                          textAlign: TextAlign.center,
                          style: type.mono(
                            size: type.xs,
                            color: task.isOverdue
                                ? AppColors.lateInk
                                : AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
