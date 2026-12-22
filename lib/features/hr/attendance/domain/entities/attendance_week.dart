/// Web Attendance range modes (Day / Week / Month).
enum AttendancePeriodMode { day, week, month }

/// The attendance window shown on the list and stat cards: one day, a
/// Monday–Sunday week, or a calendar month (web `W`).
class AttendanceWeek {
  final DateTime start;
  final AttendancePeriodMode mode;

  AttendanceWeek._(this.start, [this.mode = AttendancePeriodMode.week]);

  factory AttendanceWeek.containing(
    DateTime date, {
    AttendancePeriodMode mode = AttendancePeriodMode.week,
  }) {
    final day = DateTime(date.year, date.month, date.day);
    return switch (mode) {
      AttendancePeriodMode.day => AttendanceWeek._(day, mode),
      AttendancePeriodMode.week =>
        AttendanceWeek._(day.subtract(Duration(days: day.weekday - 1)), mode),
      AttendancePeriodMode.month =>
        AttendanceWeek._(DateTime(day.year, day.month, 1), mode),
    };
  }

  DateTime get end => switch (mode) {
        AttendancePeriodMode.day => start,
        AttendancePeriodMode.week =>
          DateTime(start.year, start.month, start.day + 6),
        AttendancePeriodMode.month => DateTime(start.year, start.month + 1, 0),
      };

  AttendanceWeek get previous => _shift(-1);

  AttendanceWeek get next => _shift(1);

  AttendanceWeek _shift(int by) => switch (mode) {
        AttendancePeriodMode.day => AttendanceWeek._(
            DateTime(start.year, start.month, start.day + by),
            mode,
          ),
        AttendancePeriodMode.week => AttendanceWeek._(
            DateTime(start.year, start.month, start.day + 7 * by),
            mode,
          ),
        AttendancePeriodMode.month => AttendanceWeek._(
            DateTime(start.year, start.month + by, 1),
            mode,
          ),
      };

  String get from => _isoDate(start);

  String get to => _isoDate(end);

  /// e.g. "28 Sep – 4 Oct 2026", "25 Nov 2026" or "November 2026".
  String get label => switch (mode) {
        AttendancePeriodMode.day =>
          '${start.day} ${_months[start.month - 1]} ${start.year}',
        AttendancePeriodMode.week => '${start.day} ${_months[start.month - 1]} – '
            '${end.day} ${_months[end.month - 1]} ${end.year}',
        AttendancePeriodMode.month =>
          '${_monthNames[start.month - 1]} ${start.year}',
      };

  bool contains(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  @override
  bool operator ==(Object other) =>
      other is AttendanceWeek && other.start == start && other.mode == mode;

  @override
  int get hashCode => Object.hash(start, mode);

  static String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December',
  ];
}
