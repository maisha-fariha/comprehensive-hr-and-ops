import 'package:gems_core/gems_core.dart';
import 'package:gems_data_layer/gems_data_layer.dart';
import 'package:get/get.dart';

import '../../../../../core/errors/app_snackbar.dart';
import '../../../../../core/roles/app_permissions.dart';
import '../../../../../core/roles/user_session.dart';
import '../../domain/entities/attendance_record.dart';
import '../../domain/entities/attendance_week.dart';
import '../../domain/entities/manual_entry_options.dart';
import '../../domain/entities/time_off_request.dart';
import '../../domain/repositories/attendance_repository.dart';

/// Web `/dashboard/attendance`: week, residence and status filters, KPI
/// cards, the paginated records table and its row actions.
class AttendanceController extends BaseController<AttendanceRecordPage> {
  final AttendanceRepository _repository;
  final UserSession _session;

  AttendanceController({
    required AttendanceRepository repository,
    required UserSession session,
  })  : _repository = repository,
        _session = session;

  static const int defaultLimit = 20;
  static const List<int> limitOptions = [10, 25, 50];

  final Rx<AttendanceWeek> week =
      AttendanceWeek.containing(DateTime.now()).obs;

  /// True once a week was picked; a pending-approval filter otherwise
  /// ignores dates so every open claim shows.
  final RxBool weekChosen = false.obs;
  final RxnString residenceId = RxnString();
  final Rxn<AttendanceStatusFilter> status = Rxn<AttendanceStatusFilter>();
  final RxInt page = 1.obs;
  final RxInt limit = defaultLimit.obs;

  final Rxn<AttendanceSummary> summary = Rxn<AttendanceSummary>();
  final RxList<ManualEntryResidenceOption> residences =
      <ManualEntryResidenceOption>[].obs;
  final Rxn<OpenAttendance> myOpenAttendance = Rxn<OpenAttendance>();
  final RxnString busyId = RxnString();
  final RxBool breakBusy = false.obs;

  /// Web Attendance | Time-Off Requests segment.
  final Rx<AttendanceMainTab> mainTab = AttendanceMainTab.records.obs;
  final Rx<TimeOffStatusTab> timeOffTab = TimeOffStatusTab.pending.obs;
  final RxList<TimeOffRequest> timeOffRequests = <TimeOffRequest>[].obs;
  final RxBool timeOffLoading = false.obs;
  final RxnString timeOffError = RxnString();

  int _requestSerial = 0;

  bool get canManage => _session.can('attendance:manage');
  bool get canWrite => _session.can('attendance:write');

  AttendanceRepository get repository => _repository;

  bool get appliesWeek =>
      status.value != AttendanceStatusFilter.pendingApproval ||
      weekChosen.value;

  @override
  void onInit() {
    super.onInit();
    _loadResidences();
    refresh();
  }

  @override
  Future<void> refresh() async {
    // Profile refresh is owned by AppRefreshIndicator — avoid double /mobile/me.
    await _loadResidences();
    if (mainTab.value == AttendanceMainTab.timeOff) {
      await loadTimeOffRequests();
      return;
    }
    await Future.wait([
      loadRecords(),
      loadSummary(),
      if (canWrite) loadMyOpenAttendance(),
    ]);
  }

  void setMainTab(AttendanceMainTab tab) {
    if (mainTab.value == tab) return;
    mainTab.value = tab;
    if (tab == AttendanceMainTab.timeOff) {
      loadTimeOffRequests();
    } else {
      refresh();
    }
  }

  void setTimeOffTab(TimeOffStatusTab tab) {
    if (timeOffTab.value == tab) return;
    timeOffTab.value = tab;
    loadTimeOffRequests();
  }

  Future<void> loadTimeOffRequests() async {
    timeOffLoading.value = true;
    timeOffError.value = null;
    final status = switch (timeOffTab.value) {
      TimeOffStatusTab.pending => 'pending',
      TimeOffStatusTab.approved => 'approved',
      TimeOffStatusTab.rejected => 'rejected',
      TimeOffStatusTab.all => null,
    };
    // Web lists every request for the status tab. A week filter hid pending
    // leave from earlier weeks, so Approve and Reject never appeared.
    final result = await _repository.getTimeOffRequests(
      status: status,
      residenceId: residenceId.value,
      mine: !canManage,
    );
    result.when(
      success: (rows) {
        timeOffRequests.assignAll(rows);
        timeOffError.value = null;
      },
      failure: (error) {
        timeOffError.value = error.message;
        timeOffRequests.clear();
      },
    );
    timeOffLoading.value = false;
  }

  Future<bool> submitTimeOffRequest({
    required TimeOffType type,
    required String startDate,
    required String endDate,
    String? staffId,
    String? reason,
  }) async {
    final result = await _repository.createTimeOffRequest(
      type: type,
      startDate: startDate,
      endDate: endDate,
      staffId: staffId,
      reason: reason,
    );
    var ok = false;
    result.when(
      success: (_) {
        ok = true;
        AppSnackbar.show('Time off', 'Request submitted.');
      },
      failure: (error) => AppSnackbar.show('Time off', error.message),
    );
    if (ok) await loadTimeOffRequests();
    return ok;
  }

  /// True when this pending row is the signed-in staff member's own request
  /// (web shows Withdraw instead of Approve / Reject).
  bool isOwnTimeOff(TimeOffRequest request) {
    final mine = _session.staffId?.trim();
    if (mine == null || mine.isEmpty) return false;
    return request.staffId == mine;
  }

  /// Web `PATCH …/review` — toast success or the API validation message
  /// (e.g. when leave overlaps an existing shift assignment).
  Future<bool> reviewTimeOffRequest({
    required TimeOffRequest request,
    required TimeOffStatus status,
  }) async {
    if (!canManage || isOwnTimeOff(request)) return false;
    final result = await _repository.reviewTimeOffRequest(
      id: request.id,
      status: status,
    );
    var ok = false;
    result.when(
      success: (_) {
        ok = true;
        AppSnackbar.show(
          'Time off',
          status == TimeOffStatus.approved
              ? 'Time off approved'
              : 'Time off rejected',
        );
      },
      failure: (error) => AppSnackbar.show('Time off', error.message),
    );
    if (ok) await loadTimeOffRequests();
    return ok;
  }

  /// Web `POST …/cancel` ("Withdraw") for the signed-in staff member's own pending leave.
  Future<bool> cancelTimeOffRequest(TimeOffRequest request) async {
    if (!isOwnTimeOff(request) || request.status != TimeOffStatus.pending) {
      return false;
    }
    final result = await _repository.cancelTimeOffRequest(request.id);
    var ok = false;
    result.when(
      success: (_) {
        ok = true;
        AppSnackbar.show('Time off', 'Request withdrawn.');
      },
      failure: (error) => AppSnackbar.show('Time off', error.message),
    );
    if (ok) await loadTimeOffRequests();
    return ok;
  }

  Future<void> loadRecords() async {
    final serial = ++_requestSerial;
    setLoading(true);
    final result = await _repository.getRecords(
      page: page.value,
      limit: limit.value,
      residenceId: residenceId.value,
      status: status.value?.value,
      from: appliesWeek ? week.value.from : null,
      to: appliesWeek ? week.value.to : null,
      mine: !canManage,
    );
    if (serial != _requestSerial) return;
    result.when(
      success: setSuccess,
      failure: (error) {
        final msg = error.message.toLowerCase();
        if (error is PermissionError ||
            msg.contains('missing permission') ||
            msg.contains('access denied') ||
            msg.contains('not allowed')) {
          _session.noteForbiddenPath('/attendance');
        }
        setError(error.message);
      },
    );
    setLoading(false);
  }

  Future<void> loadSummary() async {
    if (!canManage) return;
    final result = await _repository.getSummary(
      residenceId: residenceId.value,
      from: week.value.from,
      to: week.value.to,
    );
    result.when(
      success: (value) => summary.value = value,
      failure: (_) {},
    );
  }

  Future<void> loadMyOpenAttendance() async {
    final result = await _repository.getMyOpenAttendance();
    result.when(
      success: (value) => myOpenAttendance.value = value,
      failure: (_) {},
    );
  }

  /// Web header Start break / End break for the signed-in user's open punch.
  Future<void> toggleBreak() async {
    final open = myOpenAttendance.value;
    if (!canWrite || open == null || breakBusy.value) return;
    breakBusy.value = true;
    try {
      final result = open.isOnBreak
          ? await _repository.endBreak(residenceId: open.residenceId)
          : await _repository.startBreak(residenceId: open.residenceId);
      var ok = false;
      result.when(
        success: (_) {
          ok = true;
          AppSnackbar.show(
            'Attendance',
            open.isOnBreak ? 'Break ended.' : 'Break started.',
          );
        },
        failure: (error) => AppSnackbar.show('Attendance', error.message),
      );
      if (ok) {
        await Future.wait([
          loadMyOpenAttendance(),
          loadRecords(),
          loadSummary(),
        ]);
      }
    } finally {
      breakBusy.value = false;
    }
  }

  Future<void> _loadResidences() async {
    final result = await _repository.getResidences();
    final loaded = <ManualEntryResidenceOption>[];
    result.when(
      success: loaded.addAll,
      failure: (_) {},
    );
    // Without residences:read the list is empty — still offer the session
    // home so filters / clock-in match the web.
    residences.assignAll(
      mergeResidencePickerOptions<ManualEntryResidenceOption>(
        loaded: loaded,
        idOf: (r) => r.id,
        nameOf: (r) => r.name,
        create: (id, name) => ManualEntryResidenceOption(id: id, name: name),
        sessionId: _session.residenceId,
        sessionName: _session.residenceName,
      ),
    );
  }

  void selectWeek(DateTime day) {
    week.value = AttendanceWeek.containing(day, mode: week.value.mode);
    weekChosen.value = true;
    _reload();
  }

  /// Web Day / Week / Month switch: stays on today when today is in the
  /// window shown, otherwise on the window's first day.
  void setPeriodMode(AttendancePeriodMode mode) {
    if (week.value.mode == mode) return;
    final now = DateTime.now();
    final anchor = week.value.contains(now) ? now : week.value.start;
    week.value = AttendanceWeek.containing(anchor, mode: mode);
    weekChosen.value = true;
    _reload();
  }

  /// Web "Go to today" / "This week" / "This month".
  void goToCurrentPeriod() => selectWeek(DateTime.now());

  /// Web `K`: a status, a residence, or a window other than this week.
  bool get hasActiveFilters =>
      status.value != null ||
      residenceId.value != null ||
      (weekChosen.value &&
          (week.value.mode != AttendancePeriodMode.week ||
              week.value != AttendanceWeek.containing(DateTime.now())));

  /// Web "Clear filters": status, residence and the window reset.
  void clearFilters() {
    status.value = null;
    residenceId.value = null;
    week.value = AttendanceWeek.containing(DateTime.now());
    weekChosen.value = false;
    _reload();
  }

  void previousWeek() => selectWeek(week.value.previous.start);

  void nextWeek() => selectWeek(week.value.next.start);

  void setResidence(String? id) {
    residenceId.value = (id == null || id.isEmpty) ? null : id;
    _reload();
  }

  void setStatus(AttendanceStatusFilter? value) {
    status.value = value;
    page.value = 1;
    loadRecords();
  }

  /// KPI card tap toggles its status; the pending card also drops the week
  /// so claims typed at any time show.
  void toggleKpi(AttendanceStatusFilter value) {
    if (status.value == value) {
      setStatus(null);
      return;
    }
    if (value == AttendanceStatusFilter.pendingApproval && weekChosen.value) {
      weekChosen.value = false;
      week.value = AttendanceWeek.containing(DateTime.now());
      status.value = value;
      _reload();
      return;
    }
    setStatus(value);
  }

  void setPage(int value) {
    if (value < 1 || value == page.value) return;
    page.value = value;
    loadRecords();
  }

  void setLimit(int value) {
    if (value == limit.value) return;
    limit.value = value;
    page.value = 1;
    loadRecords();
  }

  void _reload() {
    page.value = 1;
    if (mainTab.value == AttendanceMainTab.timeOff) {
      loadTimeOffRequests();
      return;
    }
    loadRecords();
    loadSummary();
  }

  Future<void> approve(AttendanceRecord record) => _decide(
        record,
        () => _repository.approveAttendance(record.id),
        'Attendance approved',
      );

  Future<void> reject(AttendanceRecord record) => _decide(
        record,
        () => _repository.rejectAttendance(record.id),
        'Attendance rejected',
      );

  Future<bool> delete(AttendanceRecord record) => _decide(
        record,
        () => _repository.deleteAttendance(record.id),
        'Attendance record deleted',
      );

  Future<bool> _decide(
    AttendanceRecord record,
    Future<Result<void>> Function() action,
    String successMessage,
  ) async {
    if (busyId.value != null) return false;
    busyId.value = record.id;
    try {
      final result = await action();
      var ok = false;
      result.when(
        success: (_) {
          ok = true;
          AppSnackbar.show('Attendance', successMessage);
        },
        failure: (error) => AppSnackbar.show('Attendance', error.message),
      );
      if (ok) await Future.wait([loadRecords(), loadSummary()]);
      return ok;
    } finally {
      busyId.value = null;
    }
  }
}
