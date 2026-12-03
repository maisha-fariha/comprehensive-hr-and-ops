import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/network/iso_date_range.dart';
import '../../../../../core/time/tenant_clock.dart';

const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July',
  'August', 'September', 'October', 'November', 'December',
];

/// Web week date picker: weeks start on Monday, the chosen week is one
/// highlighted band, and holiday marks never make a row taller.
Future<DateTime?> showWeekPickerDialog(
  BuildContext context, {
  required DateTime selected,
  String? Function(DateTime date)? holidayOf,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) => _WeekPicker(selected: selected, holidayOf: holidayOf),
  );
}

class _WeekPicker extends StatefulWidget {
  final DateTime selected;
  final String? Function(DateTime date)? holidayOf;

  const _WeekPicker({required this.selected, this.holidayOf});

  @override
  State<_WeekPicker> createState() => _WeekPickerState();
}

class _WeekPickerState extends State<_WeekPicker> {
  late DateTime _month =
      DateTime(widget.selected.year, widget.selected.month, 1);
  late final DateTime _weekStart = IsoDateRange.startOfWeek(widget.selected);

  @override
  Widget build(BuildContext context) {
    final first = _month;
    final last = DateTime(first.year, first.month + 1, 0);
    // Monday-first grid.
    final gridStart = first.subtract(Duration(days: first.weekday - 1));
    final rows = ((last.difference(gridStart).inDays + 1) / 7).ceil();
    final now = TenantClock.now();
    final today = DateTime(now.year, now.month, now.day);
    const weekdays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  key: const ValueKey('week-picker-prev'),
                  onPressed: () => setState(
                    () => _month = DateTime(_month.year, _month.month - 1, 1),
                  ),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    '${_monthNames[_month.month - 1]} ${_month.year}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.textHeading,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('week-picker-next'),
                  onPressed: () => setState(
                    () => _month = DateTime(_month.year, _month.month + 1, 1),
                  ),
                  icon: const Icon(Icons.chevron_right),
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
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            for (var r = 0; r < rows; r++)
              _weekRow(gridStart.add(Duration(days: r * 7)), today),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  key: const ValueKey('week-picker-this-week'),
                  onPressed: () => Navigator.of(context).pop(today),
                  child: const Text('This week'),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _weekRow(DateTime start, DateTime today) {
    final active = start == _weekStart;
    return Container(
      // Fixed height so a holiday mark never makes a row taller.
      height: 40,
      margin: const EdgeInsets.symmetric(vertical: 1),
      decoration: BoxDecoration(
        color: active
            ? AppColors.secondaryTeal.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(child: _day(start.add(Duration(days: i)), today)),
        ],
      ),
    );
  }

  Widget _day(DateTime date, DateTime today) {
    final inMonth = date.month == _month.month;
    final isToday = date == today;
    final holiday = widget.holidayOf?.call(date);
    return InkWell(
      key: ValueKey('week-picker-${date.year}-${date.month}-${date.day}'),
      borderRadius: BorderRadius.circular(10),
      onTap: () => Navigator.of(context).pop(date),
      child: Tooltip(
        message: holiday ?? '',
        triggerMode:
            holiday == null ? TooltipTriggerMode.manual : TooltipTriggerMode.longPress,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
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
            if (holiday != null)
              const Positioned(
                bottom: 5,
                child: SizedBox(
                  width: 4,
                  height: 4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.urgentAmber,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
