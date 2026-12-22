import 'package:gems_core/gems_core.dart';
import 'package:get/get.dart';

import '../../../../../core/network/api_endpoints.dart';
import '../../../../../core/network/api_page_fetcher.dart';
import '../../../../../core/network/app_api_client.dart';
import '../../../../../core/network/iso_date_range.dart';
import '../../../../../core/network/json_codec.dart';
import '../../../../../core/roles/user_session.dart';
import '../../../../../core/time/tenant_clock.dart';
import '../../domain/entities/create_shift_draft.dart';
import '../../domain/entities/scheduling_enums.dart';
import '../../domain/entities/scheduling_overview.dart';
import '../../domain/entities/shift_residence_option.dart';
import '../../domain/entities/shift_staff_conflict.dart';
import '../../domain/entities/shift_staff_option.dart';
import '../../domain/repositories/scheduling_repository.dart';
import '../mappers/scheduling_mapper.dart';

class SchedulingRepositoryImpl implements SchedulingRepository {
  static const _pageSize = ApiPageFetcher.defaultPageSize;

  final AppApiClient _api;

  SchedulingRepositoryImpl({
    required AppApiClient api,
  }) : _api = api;

  @override
  Future<Result<SchedulingOverview>> getOverview({
    DateTime? weekOf,
    DateTime? selectedDay,
    String? residenceId,
    ShiftStatusFilter? status,
    bool mine = false,
    ScheduleSpan span = ScheduleSpan.week,
    DateTime? monthOf,
  }) async {
    // Always refresh org timezone so Settings → General changes match the web.
    // Reuse cached org timezone unless unset (force only wastes /settings/general).
    await TenantClock.syncFromApi(_api);
    // Web schedule is tenant-wide until a residence filter is chosen.
    // Do not fall back to session.residenceId (role/home-house scoping gap).
    final scopedResidenceId = residenceId?.trim().isNotEmpty == true
        ? residenceId!.trim()
        : null;
    final anchor = weekOf ?? TenantClock.now();
    final weekStart = IsoDateRange.startOfWeek(anchor);
    final weekEnd = IsoDateRange.endOfWeek(anchor);
    final from = TenantClock.at(weekStart, 0).toUtc().toIso8601String();
    final to = TenantClock.at(weekEnd, 0).toUtc().toIso8601String();
    final month = monthOf ?? DateTime(anchor.year, anchor.month, 1);
    final monthStart = DateTime(month.year, month.month, 1);
    final monthEnd = DateTime(month.year, month.month + 1, 0);
    // Web Month grid also shows the leading / trailing days of the
    // neighbouring months (Sunday-first rows), so fetch the whole grid.
    final gridStart = monthStart.subtract(Duration(days: monthStart.weekday % 7));
    final gridEnd = monthEnd.add(Duration(days: 6 - (monthEnd.weekday % 7)));

    // All shifts must paginate like Week/Month — a single `limit: 50` page
    // truncated the list vs web (e.g. 50 of 54).
    final weekResult = await ApiPageFetcher.fetchAll(
      _api,
      path: ApiEndpoints.shifts,
      query: {
        if (span != ScheduleSpan.list) ...{
          'from': span == ScheduleSpan.month ? _ymd(gridStart) : from,
          'to': span == ScheduleSpan.month ? _ymd(gridEnd) : to,
        },
        'residenceId': ?scopedResidenceId,
        if (mine) 'mine': true,
      },
      pageSize: _pageSize,
    );
    if (weekResult.isFailure) {
      return Result.failure(
        weekResult.error ??
            const ApiError(message: 'Could not load the schedule.'),
      );
    }
    final week = _applyShiftFilters(
      weekResult.value ?? const [],
      residenceId: residenceId,
      status: status,
    );

    final swapBase = <String, dynamic>{
      'residenceId': ?scopedResidenceId,
    };

    final results = await Future.wait([
      // Web Open shifts rail follows the same week/month date filter as the
      // calendar (Past unstaffed / Upcoming only count opens in range).
      ApiPageFetcher.fetchAll(
        _api,
        path: ApiEndpoints.shifts,
        query: {
          'status': 'open',
          'from': span == ScheduleSpan.month ? _ymd(monthStart) : from,
          'to': span == ScheduleSpan.month ? _ymd(monthEnd) : to,
          'residenceId': ?scopedResidenceId,
          if (mine) 'mine': true,
        },
        pageSize: _pageSize,
      ),
      // Web "Swap Requests" / pending queue is manager-actionable only
      // (`awaiting_manager`). `awaiting_peer` handovers are peer-owned and
      // must not appear as pending manager cards (empty on web).
      ApiPageFetcher.fetchAll(
        _api,
        path: ApiEndpoints.shiftSwaps,
        query: {
          ...swapBase,
          'status': 'awaiting_manager',
        },
        pageSize: _pageSize,
      ),
      ApiPageFetcher.fetchAll(
        _api,
        path: ApiEndpoints.shiftSwaps,
        query: {
          ...swapBase,
          'status': 'approved',
        },
        pageSize: _pageSize,
      ),
      ApiPageFetcher.fetchAll(
        _api,
        path: ApiEndpoints.shiftSwaps,
        query: {
          ...swapBase,
          'status': 'declined,rejected',
        },
        pageSize: _pageSize,
      ),
    ]);

    for (final result in results) {
      if (result.isFailure) {
        return Result.failure(
          result.error ??
              const ApiError(message: 'Could not load the full schedule.'),
        );
      }
    }

    var coverageRows = week;
    if (span != ScheduleSpan.week) {
      final coverageResult = await ApiPageFetcher.fetchAll(
        _api,
        path: ApiEndpoints.shifts,
        query: {
          'from': from,
          'to': to,
          'residenceId': ?scopedResidenceId,
          if (mine) 'mine': true,
        },
        pageSize: _pageSize,
      );
      if (coverageResult.isSuccess) {
        coverageRows = _applyShiftFilters(
          coverageResult.value ?? const [],
          residenceId: residenceId,
          status: status,
        );
      }
    }

    return Result.success(
      SchedulingMapper.compose(
        weekBody: week,
        coverageBody: coverageRows,
        openBody: _applyShiftFilters(
          results[0].value ?? const <dynamic>[],
          residenceId: residenceId,
        ),
        pendingSwapsBody: results[1].value,
        approvedSwapsBody: results[2].value,
        declinedSwapsBody: results[3].value,
        weekOf: anchor,
        selectedDay: selectedDay,
        // Monthly staff hours count only the active month, not the
        // neighbouring days shown on the grid.
        hoursBody: span == ScheduleSpan.month
            ? [
                for (final row in week)
                  if (_inMonth(row, monthStart, monthEnd)) row,
              ]
            : null,
      ),
    );
  }

  static bool _inMonth(dynamic row, DateTime monthStart, DateTime monthEnd) {
    if (row is! Map) return false;
    final starts = JsonCodec.dateTime(row['startsAt']);
    if (starts == null) return false;
    final wall = TenantClock.wallOf(starts);
    final day = DateTime(wall.year, wall.month, wall.day);
    return !day.isBefore(monthStart) && !day.isAfter(monthEnd);
  }

  /// Client-side guard so filters still apply when the API ignores the
  /// `residenceId` query or returns every lifecycle state.
  List<dynamic> _applyShiftFilters(
    List<dynamic> rows, {
    String? residenceId,
    ShiftStatusFilter? status,
  }) {
    if (residenceId == null && status == null) return rows;
    return rows.where((row) {
      final json = JsonCodec.asMap(row);
      if (residenceId != null) {
        final rowResidence = JsonCodec.string(
          json['residenceId'] ?? JsonCodec.mapAt(json, 'residence')?['id'],
        );
        if (rowResidence != null && rowResidence != residenceId) return false;
      }
      if (status != null) {
        final rowStatus = JsonCodec.string(json['status'])?.toLowerCase();
        if (rowStatus == null || !status.apiValues.contains(rowStatus)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  @override
  Future<Result<List<ShiftResidenceOption>>> getResidences() async {
    final result = await _api.get(
      ApiEndpoints.residences,
      silent: true,
    );
    return result.when(
      success: (body) async =>
          Result.success(SchedulingMapper.residencesFrom(body)),
      failure: (error) async => Result.failure(error),
    );
  }

  @override
  Future<Result<int>> getDefaultBreakMinutes() async {
    await _loadTenantTimeZone();
    final result = await _api.get(
      ApiEndpoints.settingsScheduling,
      silent: true,
    );
    return result.when(
      success: (body) async {
        final json = JsonCodec.unwrapMap(body);
        final minutes = JsonCodec.integer(json['defaultBreakMinutes']) ?? 30;
        return Result.success(minutes.clamp(0, 240));
      },
      failure: (error) async => Result.failure(error),
    );
  }

  /// `GET /settings/general` timezone, so shift times match the web.
  Future<void> _loadTenantTimeZone() =>
      TenantClock.syncFromApi(_api, force: true);

  @override
  Future<Result<List<ShiftClientOption>>> getClients(String residenceId) async {
    final result = await _api.get(
      ApiEndpoints.clients,
      query: {'residenceId': residenceId, 'page': 1, 'limit': _pageSize},
      silent: true,
    );
    return result.when(
      success: (body) async =>
          Result.success(SchedulingMapper.clientsFrom(body)),
      failure: (error) async => Result.failure(error),
    );
  }

  @override
  Future<Result<List<ShiftStaffOption>>> getStaffOptions({
    String? residenceId,
  }) async {
    if (!Get.isRegistered<UserSession>() ||
        !Get.find<UserSession>().canReadStaffList) {
      return Result.success(const []);
    }
    // Web `useStaffOptions`: GET /staff for EVERYONE (all pages, no residence
    // filter), then narrow in the client. Filtering server-side with
    // `residenceId` would drop staff with no residence, who may work anywhere.
    final all = <ShiftStaffOption>[];
    for (var page = 1; page <= 20; page++) {
      final result = await _api.get(
        ApiEndpoints.staff,
        query: {'page': page, 'limit': _pageSize},
        silent: true,
      );
      if (result.isFailure) {
        if (page == 1) return Result.failure(result.error!);
        break;
      }
      final batch = SchedulingMapper.staffFrom(result.value);
      all.addAll(batch);
      final rawCount = JsonCodec.unwrapList(result.value).length;
      if (rawCount < _pageSize) break;
    }
    final seen = <String>{};
    var options = [
      for (final o in all)
        if (seen.add(o.id)) o,
    ];
    if (residenceId != null && residenceId.isNotEmpty) {
      options = [
        for (final o in options)
          if (o.residenceIds.contains(residenceId))
            o
          else if (o.residenceIds.isEmpty)
            ShiftStaffOption(
              id: o.id,
              name: o.name,
              detail: [
                if (o.role != null && o.role!.isNotEmpty) o.role!,
                'Unassigned, any residence',
              ].join(' · '),
              initials: o.initials,
              role: o.role,
              categoryId: o.categoryId,
              residenceLabel: 'Unassigned, any residence',
              residenceIds: o.residenceIds,
            ),
      ];
    }
    return Result.success(options);
  }

  @override
  Future<Result<List<ShiftWindowRow>>> listShiftsInRange({
    required String from,
    required String to,
    String? residenceId,
  }) async {
    final result = await _api.get(
      ApiEndpoints.shifts,
      query: {
        'from': from,
        'to': to,
        'limit': 200,
        'page': 1,
        if (residenceId != null && residenceId.isNotEmpty)
          'residenceId': residenceId,
      },
      silent: true,
    );
    return result.when(
      success: (body) async =>
          Result.success(SchedulingMapper.shiftWindowRowsFrom(body)),
      failure: (error) async => Result.failure(error),
    );
  }

  @override
  Future<Result<ShiftConflictsResult>> checkStaffConflicts({
    required List<String> staffIds,
    required String startsAtIso,
    required String endsAtIso,
    String? residenceId,
    String? excludeShiftId,
  }) async {
    if (staffIds.isEmpty) {
      return Result.success(const ShiftConflictsResult());
    }
    final result = await _api.post(
      ApiEndpoints.shiftConflicts,
      data: {
        'staffIds': staffIds,
        'windows': [
          {'startsAt': startsAtIso, 'endsAt': endsAtIso},
        ],
        if (excludeShiftId != null && excludeShiftId.isNotEmpty)
          'excludeShiftId': excludeShiftId,
        if (residenceId != null && residenceId.isNotEmpty)
          'residenceId': residenceId,
      },
      allowQueue: false,
      silent: true,
    );
    return result.when(
      success: (body) async =>
          Result.success(SchedulingMapper.shiftConflictsFrom(body)),
      failure: (error) async => Result.failure(error),
    );
  }

  @override
  Future<Result<int>> createShift(Map<String, dynamic> payload) async {
    final result = await _api.post(
      ApiEndpoints.shifts,
      data: payload,
      allowQueue: false,
    );
    return result.when(
      success: (body) async => Result.success(_createdCount(body)),
      failure: (error) async => Result.failure(error),
    );
  }

  @override
  Future<Result<CreateShiftDraft>> getShiftDraft(String shiftId) async {
    final result = await _api.get(ApiEndpoints.shiftById(shiftId));
    return result.when(
      success: (body) async =>
          Result.success(SchedulingMapper.draftFromShift(body)),
      failure: (error) async => Result.failure(error),
    );
  }

  @override
  Future<Result<void>> updateShift({
    required String shiftId,
    required Map<String, dynamic> payload,
    required List<String> staffIds,
    String? restOverrideReason,
    bool updateAssignments = true,
  }) async {
    final patched = await _api.patch(
      ApiEndpoints.shiftById(shiftId),
      data: payload,
      allowQueue: false,
    );
    if (patched.isFailure) return Result.failure(patched.error!);
    if (!updateAssignments) return Result.success(null);
    final reason = restOverrideReason?.trim();
    final assigned = await _api.put(
      ApiEndpoints.shiftAssignments(shiftId),
      data: {
        'staffIds': staffIds,
        if (reason != null && reason.isNotEmpty) 'restOverrideReason': reason,
      },
      allowQueue: false,
    );
    return assigned.when(
      success: (_) async => Result.success(null),
      failure: (error) async => Result.failure(error),
    );
  }

  @override
  Future<Result<void>> decideShiftSwap({
    required String swapId,
    required bool approve,
  }) async {
    final result = await _api.post(
      ApiEndpoints.shiftSwapDecide(swapId),
      data: {
        'decision': approve ? 'approved' : 'rejected',
      },
      allowQueue: false,
    );
    return result.when(
      success: (_) async => Result.success(null),
      failure: (error) async => Result.failure(error),
    );
  }

  @override
  Future<Result<void>> acceptShiftBid({
    required String shiftId,
    required String bidId,
  }) async {
    final result = await _api.post(
      ApiEndpoints.shiftBidAccept(shiftId, bidId),
      data: const <String, dynamic>{},
      allowQueue: false,
    );
    return result.when(
      success: (_) async => Result.success(null),
      failure: (error) async => Result.failure(error),
    );
  }

  @override
  Future<Result<void>> rejectShiftBid({
    required String shiftId,
    required String bidId,
  }) async {
    final result = await _api.post(
      ApiEndpoints.shiftBidReject(shiftId, bidId),
      data: const <String, dynamic>{},
      allowQueue: false,
    );
    return result.when(
      success: (_) async => Result.success(null),
      failure: (error) async => Result.failure(error),
    );
  }

  @override
  Future<Result<void>> placeShiftBid({
    required String shiftId,
    required String staffId,
    String? note,
  }) async {
    final result = await _api.post(
      ApiEndpoints.shiftBids(shiftId),
      data: {
        'staffId': staffId,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
      allowQueue: false,
    );
    return result.when(
      success: (_) async => Result.success(null),
      failure: (error) async => Result.failure(error),
    );
  }

  @override
  Future<Result<void>> openShift(String shiftId) async {
    final result = await _api.post(
      ApiEndpoints.shiftOpen(shiftId),
      allowQueue: false,
    );
    return result.when(
      success: (_) async => Result.success(null),
      failure: (error) async => Result.failure(error),
    );
  }

  @override
  Future<Result<void>> cancelShift(String shiftId) async {
    final result = await _api.post(
      ApiEndpoints.shiftCancel(shiftId),
      allowQueue: false,
    );
    return result.when(
      success: (_) async => Result.success(null),
      failure: (error) async => Result.failure(error),
    );
  }

  @override
  Future<Result<void>> deleteShift(String shiftId) async {
    final result = await _api.delete(
      ApiEndpoints.shiftById(shiftId),
      allowQueue: false,
    );
    return result.when(
      success: (_) async => Result.success(null),
      failure: (error) async => Result.failure(error),
    );
  }

  @override
  Future<Result<void>> requestSwap({
    required String shiftId,
    String? note,
    String? targetStaffId,
    String? toShiftId,
  }) async {
    final result = await _api.post(
      ApiEndpoints.shiftSwapRequests(shiftId),
      data: {
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        if (targetStaffId != null && targetStaffId.isNotEmpty)
          'targetStaffId': targetStaffId,
        if (toShiftId != null && toShiftId.isNotEmpty) 'toShiftId': toShiftId,
      },
      allowQueue: false,
    );
    return result.when(
      success: (_) async => Result.success(null),
      failure: (error) async => Result.failure(error),
    );
  }

  @override
  Future<Result<List<ShiftStaffOption>>> listSwapColleagues({
    String? residenceId,
  }) async {
    final result = await _api.get(
      ApiEndpoints.staffDirectory,
      query: {
        'page': 1,
        'limit': 100,
        if (residenceId != null && residenceId.isNotEmpty)
          'residenceId': residenceId,
      },
      silent: true,
    );
    return result.when(
      success: (body) async =>
          Result.success(SchedulingMapper.staffFrom(body)),
      failure: (error) async => Result.failure(error),
    );
  }

  @override
  Future<Result<List<({String id, String label})>>> listColleagueShifts(
    String staffId,
  ) async {
    final today = TenantClock.now();
    final from =
        '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final result = await _api.get(
      ApiEndpoints.shifts,
      query: {
        'page': 1,
        'limit': 50,
        'from': from,
        'staffId': staffId,
      },
      silent: true,
    );
    return result.when(
      success: (body) async {
        final shifts = <({String id, String label})>[];
        for (final item in JsonCodec.unwrapList(body)) {
          if (item is! Map) continue;
          final json = JsonCodec.asMap(item);
          final status = JsonCodec.stringOr(json['status'], '').toLowerCase();
          if (status == 'cancelled' || status == 'canceled') continue;
          final id = JsonCodec.string(json['id']);
          final start = JsonCodec.dateTime(
            json['startsAt'] ?? json['startAt'],
          );
          if (id == null || start == null) continue;
          final wall = TenantClock.wallOf(start);
          shifts.add((id: id, label: _swapShiftLabel(wall)));
        }
        return Result.success(shifts);
      },
      failure: (error) async => Result.failure(error),
    );
  }

  static String _swapShiftLabel(DateTime start) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final day = start.day.toString().padLeft(2, '0');
    final month = start.month.toString().padLeft(2, '0');
    final hour = start.hour.toString().padLeft(2, '0');
    final minute = start.minute.toString().padLeft(2, '0');
    return '${days[start.weekday - 1]} $day/$month/${start.year} $hour:$minute';
  }

  static String _ymd(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  /// `POST /shifts` answers with one shift, or a list for a recurring series.
  int _createdCount(dynamic body) {
    final data = body is Map ? body['data'] ?? body : body;
    if (data is List) return data.isEmpty ? 1 : data.length;
    if (data is Map && data['items'] is List) {
      final items = data['items'] as List;
      return items.isEmpty ? 1 : items.length;
    }
    return 1;
  }
}
