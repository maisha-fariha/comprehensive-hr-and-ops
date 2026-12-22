import 'package:flutter/material.dart';
import 'package:gems_responsive/gems_responsive.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/widgets/searchable_option_list.dart';
import '../../domain/entities/attendance_week.dart';
import 'package:comprehensive_hr_and_ops/core/widgets/app_bottom_sheet.dart';

TextStyle _outfit(
  BuildContext context,
  double size, {
  FontWeight weight = FontWeight.w500,
  Color color = AppColors.textHeading,
}) =>
    TextStyle(
      fontFamily: 'Outfit',
      fontWeight: weight,
      fontSize: ResponsiveHelper.getResponsiveFontSize(context, size),
      color: color,
    );

/// Bordered 40-high control shared by the week button and the selects.
class _FilterShell extends StatelessWidget {
  final Widget leading;
  final String label;
  final VoidCallback? onTap;

  const _FilterShell({
    super.key,
    required this.leading,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceWhite,
      borderRadius:
          BorderRadius.circular(ResponsiveHelper.getResponsiveRadius(context, 9)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(
          ResponsiveHelper.getResponsiveRadius(context, 9),
        ),
        child: Container(
          height: ResponsiveHelper.getResponsiveHeight(context, 40),
          padding: ResponsiveHelper.getResponsivePadding(context, horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.searchBorder),
            borderRadius: BorderRadius.circular(
              ResponsiveHelper.getResponsiveRadius(context, 9),
            ),
          ),
          child: Row(
            children: [
              leading,
              SizedBox(width: ResponsiveHelper.getResponsiveWidth(context, 8)),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _outfit(context, 13.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AttendanceWeekButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const AttendanceWeekButton({super.key, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return _FilterShell(
      key: const ValueKey('attendance-week'),
      leading: Icon(
        Icons.calendar_today_outlined,
        size: ResponsiveHelper.getResponsiveSize(context, 16),
        color: AppColors.textSecondary,
      ),
      label: label,
      onTap: onTap,
    );
  }
}

/// A select that opens a bottom-sheet list, like the web `<Select>`.
class AttendanceSelectField<T> extends StatelessWidget {
  final String title;
  final T value;
  final List<T> options;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  const AttendanceSelectField({
    super.key,
    required this.title,
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return _FilterShell(
      leading: Icon(
        Icons.unfold_more_rounded,
        size: ResponsiveHelper.getResponsiveSize(context, 16),
        color: AppColors.textSecondary,
      ),
      label: labelOf(value),
      onTap: () async {
        final picked = await showAttendanceOptionSheet<T>(
          context,
          title: title,
          options: options,
          labelOf: labelOf,
          selected: value,
        );
        if (picked != null && picked.value != value) onChanged(picked.value);
      },
    );
  }
}

/// Wraps a picked value so `null` options stay distinguishable from dismiss.
class PickedOption<T> {
  final T value;
  const PickedOption(this.value);
}

Future<PickedOption<T>?> showAttendanceOptionSheet<T>(
  BuildContext context, {
  required String title,
  required List<T> options,
  required String Function(T) labelOf,
  T? selected,
}) {
  return showAppBottomSheet<PickedOption<T>>(
    context: context,
    backgroundColor: AppColors.surfaceWhite,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (sheetContext) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetContext).size.height * 0.7,
        ),
        child: SearchableOptionList<T>(
          title: title,
          options: options,
          labelOf: labelOf,
          isSelected: selected == null ? null : (option) => option == selected,
          searchHint: 'Search $title',
          onSelected: (option) =>
              Navigator.of(sheetContext).pop(PickedOption(option)),
        ),
      ),
    ),
  );
}

/// The web week popover: previous/next week arrows around the month label,
/// and a calendar where picking any day selects its Monday–Sunday week.
Future<DateTime?> showAttendanceWeekPicker(
  BuildContext context, {
  required AttendanceWeek week,
}) {
  return showAppBottomSheet<DateTime>(
    context: context,
    backgroundColor: AppColors.surfaceWhite,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  key: const ValueKey('attendance-week-prev'),
                  tooltip: 'Previous week',
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () =>
                      Navigator.of(sheetContext).pop(week.previous.start),
                ),
                Expanded(
                  child: Text(
                    '${_monthNames[week.start.month - 1]} ${week.start.year}',
                    textAlign: TextAlign.center,
                    style: _outfit(sheetContext, 15, weight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  key: const ValueKey('attendance-week-next'),
                  tooltip: 'Next week',
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () =>
                      Navigator.of(sheetContext).pop(week.next.start),
                ),
              ],
            ),
            CalendarDatePicker(
              initialDate: week.start,
              firstDate: DateTime(week.start.year - 5),
              lastDate: DateTime(week.start.year + 5),
              onDateChanged: (day) => Navigator.of(sheetContext).pop(day),
            ),
          ],
        ),
      ),
    ),
  );
}

const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Web Day / Week / Month switch.
class AttendancePeriodModeSwitch extends StatelessWidget {
  final AttendancePeriodMode value;
  final ValueChanged<AttendancePeriodMode> onChanged;

  const AttendancePeriodModeSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const modes = [
      (AttendancePeriodMode.day, 'Day'),
      (AttendancePeriodMode.week, 'Week'),
      (AttendancePeriodMode.month, 'Month'),
    ];
    return Container(
      height: ResponsiveHelper.getResponsiveHeight(context, 40),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.dividerLight,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          for (final (mode, label) in modes)
            Expanded(
              child: InkWell(
                key: ValueKey('attendance-mode-${mode.name}'),
                borderRadius: BorderRadius.circular(7),
                onTap: () => onChanged(mode),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: value == mode
                        ? AppColors.surfaceWhite
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    label,
                    style: _outfit(
                      context,
                      12.5,
                      weight: FontWeight.w600,
                      color: value == mode
                          ? AppColors.textHeading
                          : AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Web range control: previous / next arrows around the date button.
class AttendancePeriodStepper extends StatelessWidget {
  final AttendanceWeek period;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPick;

  const AttendancePeriodStepper({
    super.key,
    required this.period,
    required this.onPrevious,
    required this.onNext,
    required this.onPick,
  });

  String get _unit => period.mode.name;

  @override
  Widget build(BuildContext context) {
    Widget arrow(String key, IconData icon, String tip, VoidCallback onTap) =>
        SizedBox(
          width: ResponsiveHelper.getResponsiveHeight(context, 40),
          height: ResponsiveHelper.getResponsiveHeight(context, 40),
          child: OutlinedButton(
            key: ValueKey(key),
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              side: const BorderSide(color: AppColors.searchBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            child: Tooltip(
              message: tip,
              child: Icon(icon, size: 18, color: AppColors.textSecondary),
            ),
          ),
        );
    return Row(
      children: [
        arrow('attendance-period-prev', Icons.chevron_left_rounded,
            'Previous $_unit', onPrevious),
        const SizedBox(width: 6),
        Expanded(
          child: AttendanceWeekButton(label: period.label, onTap: onPick),
        ),
        const SizedBox(width: 6),
        arrow('attendance-period-next', Icons.chevron_right_rounded,
            'Next $_unit', onNext),
      ],
    );
  }
}

/// Web range popover: a Monday-first month where the shown week or month is
/// one band (a single day for Day), plus "Go to today" / "This week" /
/// "This month". Returns the picked day.
Future<DateTime?> showAttendancePeriodPicker(
  BuildContext context, {
  required AttendanceWeek period,
}) {
  return showAppBottomSheet<DateTime>(
    context: context,
    backgroundColor: AppColors.surfaceWhite,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => SafeArea(child: _PeriodPicker(period: period)),
  );
}

class _PeriodPicker extends StatefulWidget {
  final AttendanceWeek period;

  const _PeriodPicker({required this.period});

  @override
  State<_PeriodPicker> createState() => _PeriodPickerState();
}

class _PeriodPickerState extends State<_PeriodPicker> {
  late DateTime _month =
      DateTime(widget.period.start.year, widget.period.start.month, 1);

  @override
  Widget build(BuildContext context) {
    final p = widget.period;
    final last = DateTime(_month.year, _month.month + 1, 0);
    final gridStart = _month.subtract(Duration(days: _month.weekday - 1));
    final rows = ((last.difference(gridStart).inDays + 1) / 7).ceil();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    const weekdays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
    final todayLabel = switch (p.mode) {
      AttendancePeriodMode.day => 'Go to today',
      AttendancePeriodMode.week => 'This week',
      AttendancePeriodMode.month => 'This month',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                key: const ValueKey('attendance-week-prev'),
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => setState(
                  () => _month = DateTime(_month.year, _month.month - 1, 1),
                ),
              ),
              Expanded(
                child: Text(
                  '${_monthNames[_month.month - 1]} ${_month.year}',
                  textAlign: TextAlign.center,
                  style: _outfit(context, 15, weight: FontWeight.w700),
                ),
              ),
              IconButton(
                key: const ValueKey('attendance-week-next'),
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () => setState(
                  () => _month = DateTime(_month.year, _month.month + 1, 1),
                ),
              ),
            ],
          ),
          Row(
            children: [
              for (final d in weekdays)
                Expanded(
                  child: Text(
                    d,
                    textAlign: TextAlign.center,
                    style: _outfit(context, 11,
                        weight: FontWeight.w600, color: AppColors.textMuted),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var r = 0; r < rows; r++)
            SizedBox(
              height: 40,
              child: Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: _day(
                        gridStart.add(Duration(days: r * 7 + i)),
                        today,
                        i,
                      ),
                    ),
                ],
              ),
            ),
          const Divider(height: 16),
          TextButton(
            key: const ValueKey('attendance-period-current'),
            onPressed: () => Navigator.of(context).pop(today),
            child: Text(todayLabel),
          ),
        ],
      ),
    );
  }

  Widget _day(DateTime date, DateTime today, int column) {
    final p = widget.period;
    final inRange = p.contains(date);
    final isStart = date == p.start || column == 0;
    final isEnd = date == p.end || column == 6;
    final inMonth = date.month == _month.month;
    final isToday = date == today;
    const radius = Radius.circular(10);
    return InkWell(
      key: ValueKey(
        'attendance-period-day-${date.year}-${date.month}-${date.day}',
      ),
      onTap: () => Navigator.of(context).pop(date),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: inRange
              ? AppColors.secondaryTeal.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: !inRange
              ? null
              : BorderRadius.horizontal(
                  left: isStart ? radius : Radius.zero,
                  right: isEnd ? radius : Radius.zero,
                ),
        ),
        child: Text(
          '${date.day}',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 13,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
            color: isToday
                ? AppColors.secondaryTeal
                : inMonth
                    ? AppColors.textHeading
                    : AppColors.textMuted.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }
}
