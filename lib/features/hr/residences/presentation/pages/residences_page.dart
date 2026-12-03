import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_it/get_it.dart';
import 'package:gems_responsive/gems_responsive.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_dimens.dart';
import '../../../attendance/presentation/widgets/attendance_pagination.dart';
import '../../../handovers/presentation/widgets/handover_common.dart';
import '../../../../../core/roles/permission_gate.dart';
import '../../../clients/presentation/pages/clients_page.dart';
import '../../../presentation/widgets/hr_directory_widgets.dart';
import 'package:comprehensive_hr_and_ops/core/widgets/app_bottom_sheet.dart';
import '../../../presentation/widgets/hr_header_primary_action.dart';
import '../../domain/entities/residence_summary.dart';
import '../controllers/residences_controller.dart';
import '../residences_labels.dart';
import '../widgets/residence_card.dart';
import '../widgets/residences_common.dart';
import 'residence_detail_page.dart';
import 'residence_form_page.dart';
import 'package:comprehensive_hr_and_ops/core/widgets/app_refresh_indicator.dart';

/// Manager "Residences Management" — mirrors web `/dashboard/residences`.
class ResidencesPage extends StatefulWidget {
  const ResidencesPage({super.key});

  @override
  State<ResidencesPage> createState() => _ResidencesPageState();
}

class _ResidencesPageState extends State<ResidencesPage> {
  late final ResidencesController controller = _resolveController();
  int _searchEpoch = 0;

  ResidencesController _resolveController() {
    try {
      return Get.find<ResidencesController>();
    } catch (_) {
      return Get.put(GetIt.instance<ResidencesController>());
    }
  }

  void _clearFilters() {
    setState(() => _searchEpoch++);
    controller.query.value = '';
    controller.statusFilter.value = null;
    controller.typeFilter.value = null;
    controller.page.value = 1;
    controller.loadResidences();
  }

  /// Web Residents card → the client directory (permission checked there).
  void _openResidents() => openPermittedPage(
        title: 'Client Directory',
        anyOf: const ['clients:read'],
        builder: () => const ClientsPage(),
      );

  /// Web "Residence capacity" modal: homes with beds free / at capacity.
  Future<void> _showCapacity(bool atCapacity) async {
    final result = await controller.repository.getResidences();
    if (!mounted) return;
    final all = result.isSuccess ? result.value! : controller.residences;
    final homes = [
      for (final r in all)
        if (atCapacity ? r.atCapacity : r.bedsFree > 0) r,
    ];
    await showAppBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                atCapacity ? 'Homes at capacity' : 'Homes with beds free',
                style: handoverText(ctx, 17, weight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                atCapacity
                    ? 'Homes that cannot take anyone more. Choose a home to open it.'
                    : 'Where there is room for someone more. Choose a home to open it.',
                style: handoverText(ctx, 12.5, color: AppColors.textMuted),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: homes.isEmpty
                    ? Text(
                        atCapacity
                            ? 'No home is at capacity.'
                            : 'No home has a bed free.',
                        style: handoverText(ctx, 13, color: AppColors.textMuted),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: homes.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final r = homes[i];
                          return InkWell(
                            key: ValueKey('capacity-home-${r.id}'),
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              Navigator.of(ctx).pop();
                              _view(r);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          r.name,
                                          style: handoverText(ctx, 13.5,
                                              weight: FontWeight.w600),
                                        ),
                                        if ((r.address ?? '').isNotEmpty)
                                          Text(
                                            r.address!,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: handoverText(ctx, 12.5,
                                                color: AppColors.textMuted),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    atCapacity
                                        ? '${r.residents} / ${r.bedCapacity} beds'
                                        : '${r.bedsFree} free of ${r.bedCapacity}',
                                    style: handoverText(
                                      ctx,
                                      12,
                                      weight: FontWeight.w600,
                                      color: atCapacity
                                          ? AppColors.criticalRed
                                          : AppColors.activeGreen,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryNavy,
                ),
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _view(ResidenceSummary r) =>
      Get.to(() => ResidenceDetailPage(residence: r));

  void _openForm({ResidenceSummary? editing}) => Get.to(
        () => ResidenceFormPage(controller: controller, editing: editing),
      );

  Future<void> _onAction(ResidenceSummary r, ResidenceRowAction action) async {
    switch (action) {
      case ResidenceRowAction.view:
        _view(r);
      case ResidenceRowAction.edit:
        final row = controller.rowById(r.id);
        if (row != null) _openForm(editing: row);
      case ResidenceRowAction.toggleStatus:
        await controller.setResidenceStatus(r, r.isActive ? 'inactive' : 'active');
      case ResidenceRowAction.delete:
        if (await confirmResidenceDelete(context)) {
          await controller.deleteResidence(r);
        }
    }
  }

  List<ResidenceRowAction> get _actions => [
        ResidenceRowAction.view,
        if (controller.canUpdate) ...[
          ResidenceRowAction.edit,
          ResidenceRowAction.toggleStatus,
        ],
        if (controller.canDelete) ResidenceRowAction.delete,
      ];

  @override
  Widget build(BuildContext context) {
    final gap = ResponsiveHelper.getResponsiveHeight(context, 12);
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: hrSubPageAppBar(
        context,
        'Residences Management',
        actions: [
          Obx(() {
            if (!controller.canCreate) return const SizedBox.shrink();
            final limited = controller.limitReached;
            final action = HrHeaderPrimaryAction(
              actionKey: const ValueKey('residence-add'),
              label: 'Residence',
              onTap: limited ? () {} : () => _openForm(),
            );
            if (!limited) return action;
            return Tooltip(
              message: controller.limitTooltip,
              child: Opacity(opacity: 0.45, child: action),
            );
          }),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Obx(() {
          final items = controller.residences;
          return AppRefreshIndicator(
            color: AppColors.secondaryTeal,
            onRefresh: controller.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: ResponsiveHelper.getResponsivePadding(
                context,
                horizontal: AppDimens.screenPaddingHorizontal,
                vertical: 16,
              ),
              children: [
                _headerActions(context),
                SizedBox(height: gap),
                _kpis(),
                SizedBox(height: gap),
                HrSearchField(
                  key: ValueKey('residence-search-$_searchEpoch'),
                  hint: 'Search by residence name or manager....',
                  onChanged: (v) => controller.query.value = v,
                ),
                SizedBox(height: gap),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    HrFilterPill(
                      key: const ValueKey('residence-status-filter'),
                      allLabel: 'All statuses',
                      value: controller.statusFilter.value,
                      options: [for (final (v, _) in ResidencesLabels.statusFilters) v],
                      labelOf: (v) => ResidencesLabels.statusFilters
                          .firstWhere((o) => o.$1 == v, orElse: () => (v, hrHumanize(v)))
                          .$2,
                      onChanged: controller.setStatusFilter,
                    ),
                    HrFilterPill(
                      key: const ValueKey('residence-type-filter'),
                      allLabel: 'All types',
                      value: controller.typeFilter.value,
                      options: controller.types,
                      labelOf: hrHumanize,
                      onChanged: controller.setTypeFilter,
                    ),
                    if (controller.hasFilters)
                      TextButton(
                        onPressed: _clearFilters,
                        child: Text(
                          'Clear filters',
                          style: handoverText(
                            context,
                            12.5,
                            weight: FontWeight.w600,
                            color: AppColors.secondaryTeal,
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: gap),
                ..._body(context, items, gap),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _headerActions(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        if (controller.canExport)
          HandoverButton(
            key: const ValueKey('residence-export'),
            label: controller.exporting.value ? 'Preparing…' : 'Export List',
            icon: Icons.cloud_download_outlined,
            foreground: AppColors.secondaryTeal,
            onPressed: controller.exporting.value ? null : controller.exportList,
          ),
      ],
    );
  }

  Widget _kpis() {
    final s = controller.kpis.value;
    return ResidenceTileGrid(
      children: [
        // Web: Homes and Residents open their lists; Beds free and At
        // capacity open the homes behind the number.
        ResidenceKpiTile(
          label: 'Homes',
          value: '${s?.residences ?? 0}',
          bottom: s == null ? '—' : '${s.active} active',
          onTap: s == null ? null : _clearFilters,
        ),
        ResidenceKpiTile(
          label: 'Residents',
          value: '${s?.residents ?? 0}',
          bottom: 'Living in them today',
          // Plain number when the role cannot open Clients (web useStatLink).
          // Permission is checked when tapped (web opens the directory).
          onTap: s == null ? null : _openResidents,
        ),
        ResidenceKpiTile(
          label: 'Beds free',
          value: '${s?.bedsFree ?? 0}',
          bottom: s == null ? '—' : 'Of ${s.beds} licensed',
          onTap: (s?.bedsFree ?? 0) > 0 ? () => _showCapacity(false) : null,
        ),
        ResidenceKpiTile(
          label: 'At capacity',
          value: '${s?.atCapacity ?? 0}',
          bottom: 'Homes that cannot take anyone',
          danger: (s?.atCapacity ?? 0) > 0,
          onTap: (s?.atCapacity ?? 0) > 0 ? () => _showCapacity(true) : null,
        ),
      ],
    );
  }

  List<Widget> _body(
    BuildContext context,
    List<ResidenceSummary> items,
    double gap,
  ) {
    if (items.isEmpty && controller.isLoading.value) {
      return const [
        Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: CircularProgressIndicator(color: AppColors.secondaryTeal),
          ),
        ),
      ];
    }
    if (items.isEmpty && controller.errorMessage.value.isNotEmpty) {
      return [
        HrMessageView(
          icon: Icons.error_outline_rounded,
          message: controller.errorMessage.value,
          onRetry: controller.refresh,
        ),
      ];
    }
    if (items.isEmpty) {
      return [
        HandoverPanel(
          child: ResidenceMutedMessage(
            title: 'No residences found',
            message: controller.hasFilters
                ? 'No residence matches these filters.'
                : 'Residences you add will appear here.',
          ),
        ),
      ];
    }
    final actions = _actions;
    return [
      for (final residence in items) ...[
        ResidenceCard(
          key: ValueKey('residence-${residence.id}'),
          residence: residence,
          busy: controller.busyId.value == residence.id,
          actions: actions,
          onAction: (a) => _onAction(residence, a),
          onStatus: controller.canUpdate
              ? (status) => controller.setResidenceStatus(residence, status)
              : null,
          onTap: () => _view(residence),
        ),
        SizedBox(height: gap),
      ],
      if (controller.total.value > 0)
        AttendancePagination(
          page: controller.page.value,
          limit: controller.limit.value,
          total: controller.total.value,
          totalPages: controller.totalPages.value,
          limitOptions: ResidencesController.pageSizes,
          onPage: controller.setPage,
          onLimit: controller.setLimit,
        ),
    ];
  }
}
