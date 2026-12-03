import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_it/get_it.dart';
import 'package:gems_responsive/gems_responsive.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../attendance/presentation/widgets/attendance_pagination.dart';
import '../../../handovers/presentation/widgets/handover_common.dart';
import '../../domain/entities/hr_appointment.dart';
import '../controllers/hr_appointments_controller.dart';
import '../widgets/hr_appointment_card.dart';
import '../widgets/hr_appointment_detail_sheet.dart';
import '../widgets/hr_appointment_form_sheet.dart';
import '../widgets/hr_appointment_reason_dialog.dart';
import '../widgets/hr_appointments_calendar.dart';
import '../widgets/hr_appointments_kpi_grid.dart';
import '../widgets/hr_appointments_toolbar.dart';
import '../widgets/hr_outing_card.dart';
import '../widgets/hr_outing_decide_dialog.dart';
import '../../../presentation/widgets/hr_header_primary_action.dart';
import 'package:comprehensive_hr_and_ops/core/widgets/app_bottom_sheet.dart';
import 'package:comprehensive_hr_and_ops/core/widgets/app_refresh_indicator.dart';
import '../../../../../core/widgets/stat_card_tap.dart';

/// Manager "Family Appointments & Approvals" — mirrors web
/// `/dashboard/appointments`.
class HrAppointmentsPage extends StatefulWidget {
  const HrAppointmentsPage({super.key});

  @override
  State<HrAppointmentsPage> createState() => _HrAppointmentsPageState();
}

class _HrAppointmentsPageState extends State<HrAppointmentsPage> {
  /// Stat cards scroll here once they set the tab and status.
  final _listKey = GlobalKey();

  late final HrAppointmentsController _c;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _c = Get.put(GetIt.instance<HrAppointmentsController>());
  }

  @override
  void dispose() {
    _search.dispose();
    Get.delete<HrAppointmentsController>();
    super.dispose();
  }

  Future<void> _openForm({HrAppointment? editing, DateTime? date}) =>
      showHrAppointmentFormSheet(
        context,
        controller: _c,
        editing: editing,
        initialDate: date,
      );

  Future<void> _view(HrAppointment a) async {
    final edit = await showHrAppointmentDetailSheet(context, controller: _c, appointment: a);
    if (edit && mounted) await _openForm(editing: a);
  }

  Future<void> _confirmDelete(HrAppointment a) async {
    final confirmed = await showAppPopup<bool>(
      context: context,
      builder: (dialogContext) => AppSheetDialog(
        backgroundColor: AppColors.surfaceWhite,
        title: Text(
          'Delete this appointment?',
          style: handoverText(dialogContext, 17, weight: FontWeight.w700),
        ),
        content: Text(
          'It leaves every list. The request is kept rather than destroyed, so it can be restored.',
          style: handoverText(dialogContext, 13.5, color: AppColors.textSecondary),
        ),
        actions: [
          HandoverButton(
            label: 'Cancel',
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          Material(
            color: AppColors.criticalRed,
            borderRadius: BorderRadius.circular(9),
            child: InkWell(
              key: const ValueKey('appointment-delete-confirm'),
              borderRadius: BorderRadius.circular(9),
              onTap: () => Navigator.of(dialogContext).pop(true),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Text(
                  'Delete',
                  style: handoverText(
                    dialogContext,
                    13.5,
                    weight: FontWeight.w600,
                    color: AppColors.surfaceWhite,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) await _c.delete(a);
  }

  void _onAction(HrAppointment a, HrAppointmentAction action) {
    switch (action) {
      case HrAppointmentAction.view:
        _view(a);
      case HrAppointmentAction.approve:
        _c.approve(a);
      case HrAppointmentAction.reject:
        showHrAppointmentReasonDialog(context, controller: _c, appointment: a, reject: true);
      case HrAppointmentAction.edit:
        _openForm(editing: a);
      case HrAppointmentAction.cancel:
        showHrAppointmentReasonDialog(context, controller: _c, appointment: a, reject: false);
      case HrAppointmentAction.delete:
        _confirmDelete(a);
    }
  }

  void _clearFilters() {
    _search.clear();
    _c.clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final pad = ResponsiveHelper.getResponsiveWidth(context, 16);
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Column(
        children: [
          ColoredBox(
            color: AppColors.surfaceWhite,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 16, 10),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textHeading),
                    ),
                    Expanded(
                      child: Text(
                        'Appointments',
                        style: handoverText(context, 18, weight: FontWeight.w700),
                      ),
                    ),
                    Obx(() {
                      if (!_c.canWrite) return const SizedBox.shrink();
                      return HrHeaderPrimaryAction(
                        actionKey: const ValueKey('appointments-create'),
                        label: 'Appointment',
                        onTap: () => _openForm(),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: AppRefreshIndicator(
              color: AppColors.secondaryTeal,
              onRefresh: () async {
                if (_c.canRead) await _c.refreshAll();
              },
              child: Obx(
                () => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(pad, 14, pad, 24),
                  children: [
                    _heading(context),
                    const SizedBox(height: 15),
                    if (_c.summary.value case final s?) ...[
                      HrAppointmentsKpiGrid(
                        summary: s,
                        onOpen: (tab, status) {
                          _c.openStat(tab, status);
                          revealStatList(_listKey);
                        },
                      ),
                      const SizedBox(height: 15),
                    ],
                    HrAppointmentsToolbar(
                      key: _listKey,
                      tab: _c.tab.value,
                      counts: _c.tabCounts,
                      search: _search,
                      filtersShown: _c.filtersShown.value,
                      onTab: _c.setTab,
                      onSearch: _c.setSearch,
                      onToggleFilters: _c.toggleFilters,
                    ),
                    const SizedBox(height: 15),
                    if (!_c.showingOutings) ...[
                      _viewToggle(context),
                      const SizedBox(height: 12),
                    ],
                    if (_c.showingOutings)
                      _outingsRegister(context)
                    else if (_c.calendarView)
                      HrAppointmentsCalendar(
                        controller: _c,
                        onView: _view,
                        onBook: _c.canWrite ? (d) => _openForm(date: d) : null,
                      )
                    else
                      _register(context),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _viewToggle(BuildContext context) {
    Widget chip(String id, String label, IconData icon) {
      final active = _c.view.value == id;
      return Expanded(
        child: Material(
          color: active ? AppColors.secondaryTeal : AppColors.filterButtonBackground,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            key: ValueKey('appointments-view-$id'),
            borderRadius: BorderRadius.circular(8),
            onTap: () => _c.setView(id),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 16, color: active ? Colors.white : AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: handoverText(
                      context,
                      13,
                      weight: FontWeight.w600,
                      color: active ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        chip('list', 'List', Icons.view_list_rounded),
        const SizedBox(width: 8),
        chip('calendar', 'Calendar', Icons.calendar_month_rounded),
      ],
    );
  }

  Widget _heading(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Family Appointments & Approvals',
          style: handoverText(context, 20, weight: FontWeight.w700, color: AppColors.primaryNavy),
        ),
        const SizedBox(height: 2),
        Text(
          'Visit requests from families, and the appointments the home books itself',
          style: handoverText(context, 13, color: AppColors.textMuted),
        ),
        if (_c.canExport) ...[
          const SizedBox(height: 12),
          HandoverButton(
            key: const ValueKey('appointments-export'),
            label: _c.exporting.value ? 'Preparing…' : 'Export List',
            icon: Icons.download_rounded,
            foreground: AppColors.secondaryTeal,
            onPressed: _c.exporting.value ? null : _c.export,
          ),
        ],
      ],
    );
  }

  Widget _outingsRegister(BuildContext context) {
    final awaiting = _c.outingScope.value == 'pending';
    return HandoverPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _outingScopeChip(
                context,
                key: const ValueKey('outings-scope-pending'),
                label: 'Awaiting decision',
                active: awaiting,
                onTap: () => _c.setOutingScope('pending'),
              ),
              const SizedBox(width: 8),
              _outingScopeChip(
                context,
                key: const ValueKey('outings-scope-all'),
                label: 'All outings',
                active: !awaiting,
                onTap: () => _c.setOutingScope('all'),
              ),
            ],
          ),
          if (!_c.canDecideOutings && _c.canWrite) ...[
            const SizedBox(height: 10),
            Text(
              'Only management can approve or decline an outing.',
              style: handoverText(context, 12, color: AppColors.textMuted),
            ),
          ],
          const SizedBox(height: 14),
          ..._outingRows(context),
        ],
      ),
    );
  }

  Widget _outingScopeChip(
    BuildContext context, {
    required Key key,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Material(
      color: active ? AppColors.secondaryTeal : AppColors.filterButtonBackground,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            label,
            style: handoverText(
              context,
              12.5,
              weight: FontWeight.w600,
              color: active ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _outingRows(BuildContext context) {
    if (_c.loading.value && _c.outings.isEmpty) {
      return [
        for (var i = 0; i < 2; i++)
          Container(
            height: 110,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.filterButtonBackground,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
      ];
    }
    if (_c.outings.isEmpty) {
      final awaiting = _c.outingScope.value == 'pending';
      final error = !_c.canRead
          ? 'You do not have permission to view appointments.'
          : _c.loadError.value;
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 36),
          child: Column(
            children: [
              const Icon(Icons.explore_outlined, size: 22, color: AppColors.textMuted),
              const SizedBox(height: 8),
              Text(
                error != null
                    ? 'Outing requests could not be loaded'
                    : awaiting
                        ? 'No outings waiting for a decision'
                        : 'No outing requests yet',
                textAlign: TextAlign.center,
                style: handoverText(context, 15, weight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                error ?? 'Families request outings from the family portal.',
                textAlign: TextAlign.center,
                style: handoverText(context, 13.5, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ];
    }
    return [
      for (final outing in _c.outings) ...[
        HrOutingCard(
          outing: outing,
          canDecide: _c.canDecideOutings,
          busy: _c.busyId.value == outing.id,
          onApprove: () => showHrOutingDecideDialog(
            context,
            controller: _c,
            outing: outing,
            approve: true,
          ),
          onDecline: () => showHrOutingDecideDialog(
            context,
            controller: _c,
            outing: outing,
            approve: false,
          ),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }

  Widget _register(BuildContext context) {
    final total = _c.total.value;
    return HandoverPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Requests & Appointments',
                      style: handoverText(context, 16, weight: FontWeight.w600, color: AppColors.primaryNavy),
                    ),
                    Text(
                      'Sorted by the time they are due · earliest first',
                      style: handoverText(context, 12.5, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.filterButtonBackground,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$total ${total == 1 ? 'request' : 'requests'}',
                  style: handoverText(context, 11, weight: FontWeight.w600, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          if (_c.filtersShown.value) ...[
            const SizedBox(height: 12),
            HrAppointmentsFilters(
              status: _c.status.value,
              type: _c.type.value,
              residenceId: _c.residenceId.value,
              residences: _c.residences.toList(),
              onChanged: _c.setFilter,
              onClear: _clearFilters,
            ),
          ],
          const SizedBox(height: 14),
          ..._rows(context),
        ],
      ),
    );
  }

  List<Widget> _rows(BuildContext context) {
    if (_c.loading.value && _c.items.isEmpty) {
      return [
        for (var i = 0; i < 3; i++)
          Container(
            height: 96,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.filterButtonBackground,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
      ];
    }
    if (_c.items.isEmpty) {
      final error = !_c.canRead
          ? 'You do not have permission to view appointments.'
          : _c.loadError.value;
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.filterButtonBackground,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.edit_calendar_rounded, size: 19, color: AppColors.textMuted),
              ),
              const SizedBox(height: 8),
              Text(
                error != null ? 'Requests could not be loaded' : 'Nothing here',
                textAlign: TextAlign.center,
                style: handoverText(context, 15, weight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                error ?? 'Visit requests from families appear here as they arrive.',
                textAlign: TextAlign.center,
                style: handoverText(context, 13.5, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ];
    }
    return [
      for (final a in _c.items) ...[
        HrAppointmentCard(
          key: ValueKey('appointment-${a.id}'),
          appointment: a,
          canWrite: _c.canWrite,
          busy: _c.busyId.value == a.id,
          onAction: (action) => _onAction(a, action),
        ),
        const SizedBox(height: 12),
      ],
      if (_c.total.value > 0)
        AttendancePagination(
          page: _c.page.value,
          limit: _c.limit.value,
          total: _c.total.value,
          totalPages: _c.totalPages.value < 1 ? 1 : _c.totalPages.value,
          limitOptions: HrAppointmentsController.pageSizes,
          onPage: _c.setPage,
          onLimit: _c.setLimit,
        ),
    ];
  }
}
