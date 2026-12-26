import 'package:flutter/material.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/theme/app_colors.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/utils/date_text.dart';
import 'package:tandem/core/widgets/app_bottom_sheet.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_text.dart';

/// Screen 049: month calendar bottom sheet for picking a task deadline.
Future<DateTime?> showTandemDatePickerSheet({
  required BuildContext context,
  required DateTime initialDate,
}) {
  return showAppSheet<DateTime>(
    context: context,
    builder: (_) => _TandemDatePickerSheet(initialDate: initialDate),
  );
}

class _TandemDatePickerSheet extends StatefulWidget {
  const _TandemDatePickerSheet({required this.initialDate});

  final DateTime initialDate;

  @override
  State<_TandemDatePickerSheet> createState() => _TandemDatePickerSheetState();
}

class _TandemDatePickerSheetState extends State<_TandemDatePickerSheet> {
  late DateTime _selected;
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final local = widget.initialDate.toLocal();
    _selected = DateTime(local.year, local.month, local.day);
    _month = DateTime(_selected.year, _selected.month);
  }

  void _changeMonth(int offset) {
    setState(() => _month = DateTime(_month.year, _month.month + offset));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final type = context.type;
    final dates = DateText.fromArb(
      weekdaysShort: l10n.common_weekdaysShort,
      monthsShort: l10n.common_monthsShort,
    );
    final fullMonths = l10n.tasks_monthsFull.split('|');
    final monthName = '${fullMonths[_month.month - 1]} ${_month.year}';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstWeekday = DateTime(_month.year, _month.month, 1).weekday;
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;

    final cells = <Widget>[
      for (var i = 1; i < firstWeekday; i++) const SizedBox.shrink(),
      for (var day = 1; day <= daysInMonth; day++)
        _DayCell(
          day: day,
          selected: _isSameDay(
            DateTime(_month.year, _month.month, day),
            _selected,
          ),
          isToday: _isSameDay(DateTime(_month.year, _month.month, day), today),
          onTap: () => setState(
            () => _selected = DateTime(_month.year, _month.month, day),
          ),
        ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Center(
          child: Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.rule,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: <Widget>[
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  l10n.tasks_chooseDate,
                  style: type.heading(type.lg),
                ),
              ),
            ),
            _MonthArrow(
              icon: Icons.chevron_left_rounded,
              onTap: () => _changeMonth(-1),
            ),
            const SizedBox(width: AppSpacing.xs),
            _MonthArrow(
              icon: Icons.chevron_right_rounded,
              onTap: () => _changeMonth(1),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Center(child: AppText(monthName, style: type.bodyMedium())),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: <Widget>[
            for (final wd in dates.weekdays)
              Expanded(
                child: Center(
                  child: Text(
                    wd,
                    style: type.caption(),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: AppSpacing.xxs,
          mainAxisSpacing: AppSpacing.xxs,
          childAspectRatio: 1.0,
          children: cells,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppText(
          l10n.tasks_dateSelected(dates.short(_selected)),
          style: type.caption(),
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: l10n.tasks_setDate,
          onPressed: () => Navigator.of(context).pop(
            DateTime(
              _selected.year,
              _selected.month,
              _selected.day,
              widget.initialDate.hour,
              widget.initialDate.minute,
            ),
          ),
        ),
        Center(
          child: AppLinkButton(
            label: l10n.common_cancel,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _MonthArrow extends StatelessWidget {
  const _MonthArrow({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.light,
      shape: const CircleBorder(side: BorderSide(color: AppColors.rule)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: AppSpacing.minTap,
          height: AppSpacing.minTap,
          child: Icon(icon, size: 22, color: AppColors.ink),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final int day;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.input);
    return Material(
      color: selected ? AppColors.accentSoft : Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: selected
                  ? AppColors.accent
                  : isToday
                  ? AppColors.accentSoft
                  : Colors.transparent,
            ),
          ),
          child: AppText(
            '$day',
            style: selected || isToday
                ? context.type.bodyMedium()
                : context.type.body(),
          ),
        ),
      ),
    );
  }
}
