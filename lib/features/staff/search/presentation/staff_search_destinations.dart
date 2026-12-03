import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/roles/permission_gate.dart';
import '../../../common/support_tickets/presentation/pages/support_tickets_page.dart';
import '../../../hr/ai_alerts/presentation/pages/ai_alerts_page.dart';
import '../../../hr/communication/presentation/pages/communication_page.dart';
import '../../../hr/compliance/presentation/pages/compliance_page.dart';
import '../../../hr/finance/presentation/pages/finance_page.dart';
import '../../../hr/org_settings/presentation/pages/org_settings_page.dart';
import '../../attendance/presentation/pages/staff_attendance_page.dart';
import '../../extras/presentation/pages/staff_appointments_page.dart';
import '../../extras/presentation/pages/staff_clients_page.dart';
import '../../extras/presentation/pages/staff_documents_page.dart';
import '../../extras/presentation/pages/staff_emergency_page.dart';
import '../../extras/presentation/pages/staff_inventory_page.dart';
import '../../extras/presentation/pages/staff_recurring_checks_page.dart';
import '../../extras/presentation/pages/staff_residences_page.dart';
import '../../extras/presentation/pages/staff_shift_handovers_page.dart';
import '../../extras/presentation/pages/staff_training_page.dart';
import '../../incidents/presentation/pages/staff_incidents_list_page.dart';
import '../../medication/presentation/pages/staff_medication_page.dart';
import '../../staff_shell.dart';
import '../../tasks_messages/presentation/pages/staff_tasks_messages_page.dart';
import '../../../hr/team_reports/presentation/pages/team_reports_page.dart';
import '../../../hr/users_access/presentation/pages/users_access_page.dart';
import '../domain/entities/staff_search_record.dart';

/// One entry of the web tenant sidebar (`tenantNavItems`) as listed in the
/// header "Search pages..." palette.
class StaffSearchDestination {
  final String label;

  /// Any one of these grants access (web `can(me, ...permission)`).
  final List<String> permissions;

  /// Tenant module that must be enabled (web `hasModule`).
  final String? module;

  /// Tenant add-on that must be on (web `hasAddon`).
  final String? addon;

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;

  /// Null when the Staff app has no screen for this web page.
  final VoidCallback? open;

  const StaffSearchDestination({
    required this.label,
    required this.permissions,
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    this.module,
    this.addon,
    this.open,
  });

  bool get hasStaffPage => open != null;
}

void _openTab(int index) => Get.offAll(() => StaffShell(initialIndex: index));

/// Web `tenantNavItems` in sidebar order, mapped to Staff screens.
List<StaffSearchDestination> staffSearchDestinations() {
  return [
    StaffSearchDestination(
      label: 'Dashboard',
      permissions: const ['dashboard:read'],
      icon: Icons.dashboard_outlined,
      iconBackground: AppColors.activeBackground,
      iconColor: AppColors.activeGreen,
      open: () => _openTab(0),
    ),
    StaffSearchDestination(
      label: 'Residences',
      permissions: const ['residences:read'],
      icon: Icons.home_work_outlined,
      iconBackground: AppColors.activeBackground,
      iconColor: AppColors.activeGreen,
      open: () => openPermittedPage(
        title: 'Residences',
        anyOf: const ['residences:read'],
        builder: () => const StaffResidencesPage(),
      ),
    ),
    StaffSearchDestination(
      label: 'Clients',
      permissions: const ['clients:read'],
      icon: Icons.groups_outlined,
      iconBackground: AppColors.infoBackground,
      iconColor: AppColors.infoBlue,
      open: () => openPermittedPage(
        title: 'Clients',
        anyOf: const ['clients:read'],
        builder: () => const StaffClientsPage(),
      ),
    ),
    // Admissions UI temporarily hidden for all roles (code kept).
    StaffSearchDestination(
      label: 'Users & Access',
      permissions: const ['users:read', 'roles:read', 'staff:update', 'staff:write'],
      icon: Icons.admin_panel_settings_outlined,
      iconBackground: AppColors.nightBackground,
      iconColor: AppColors.nightPurple,
      open: () => openPermittedPage(
        title: 'Users & Access',
        anyOf: const ['users:read', 'roles:read', 'staff:update', 'staff:write'],
        builder: () => const UsersAccessPage(),
      ),
    ),
    StaffSearchDestination(
      label: 'Scheduling',
      permissions: const ['scheduling:read'],
      module: 'scheduling',
      icon: Icons.calendar_month_outlined,
      iconBackground: AppColors.infoBackground,
      iconColor: AppColors.infoBlue,
      open: () => _openTab(1),
    ),
    StaffSearchDestination(
      label: 'Attendance',
      permissions: const ['attendance:read'],
      module: 'attendance',
      icon: Icons.access_time_rounded,
      iconBackground: AppColors.infoBackground,
      iconColor: AppColors.infoBlue,
      open: () => _openTab(2),
    ),
    StaffSearchDestination(
      label: 'Handovers',
      permissions: const ['shift-handovers:read'],
      module: 'scheduling',
      icon: Icons.swap_horiz_rounded,
      iconBackground: AppColors.infoBackground,
      iconColor: AppColors.infoBlue,
      open: () => openPermittedPage(
        title: 'Handovers',
        anyOf: const ['shift-handovers:read'],
        builder: () => const StaffShiftHandoversPage(),
      ),
    ),
    StaffSearchDestination(
      label: 'Recurring Checks',
      permissions: const ['recurring-checks:read'],
      module: 'scheduling',
      icon: Icons.fact_check_outlined,
      iconBackground: AppColors.urgentBackground,
      iconColor: AppColors.urgentAmber,
      open: () => openPermittedPage(
        title: 'Recurring Checks',
        anyOf: const ['recurring-checks:read'],
        builder: () => const StaffRecurringChecksPage(),
      ),
    ),
    StaffSearchDestination(
      label: 'Task Management',
      permissions: const ['tasks:read'],
      icon: Icons.task_alt_rounded,
      iconBackground: AppColors.activeBackground,
      iconColor: AppColors.activeGreen,
      open: () => openPermittedPage(
        title: 'Task Management',
        anyOf: const ['tasks:read'],
        builder: () => const StaffTasksMessagesPage(),
      ),
    ),
    StaffSearchDestination(
      label: 'Daily Logs',
      permissions: const ['daily-logs:read'],
      icon: Icons.edit_note_rounded,
      iconBackground: AppColors.infoBackground,
      iconColor: AppColors.infoBlue,
      open: () => _openTab(3),
    ),
    StaffSearchDestination(
      label: 'Emergency',
      permissions: const ['emergency:read'],
      icon: Icons.warning_amber_rounded,
      iconBackground: AppColors.urgentBackground,
      iconColor: AppColors.criticalRed,
      open: () => openPermittedPage(
        title: 'Emergency',
        anyOf: const ['emergency:read'],
        builder: () => const StaffEmergencyPage(),
      ),
    ),
    StaffSearchDestination(
      label: 'Incidents',
      permissions: const ['incidents:read'],
      module: 'incidents',
      icon: Icons.report_gmailerrorred_outlined,
      iconBackground: AppColors.urgentBackground,
      iconColor: AppColors.criticalRed,
      open: () => openPermittedPage(
        title: 'Incidents',
        anyOf: const ['incidents:read'],
        builder: () => const StaffIncidentsListPage(),
      ),
    ),
    StaffSearchDestination(
      label: 'Medication MAR',
      permissions: const ['mar:read'],
      module: 'mar',
      icon: Icons.medication_outlined,
      iconBackground: AppColors.nightBackground,
      iconColor: AppColors.nightPurple,
      open: () => openPermittedPage(
        title: 'Medication MAR',
        anyOf: const ['mar:read'],
        builder: () => const StaffMedicationPage(),
      ),
    ),
    StaffSearchDestination(
      label: 'Inventory',
      permissions: const ['inventory:read'],
      module: 'inventory',
      icon: Icons.inventory_2_outlined,
      iconBackground: AppColors.nightBackground,
      iconColor: AppColors.nightPurple,
      open: () => openPermittedPage(
        title: 'Inventory',
        anyOf: const ['inventory:read'],
        builder: () => const StaffInventoryPage(),
      ),
    ),
    StaffSearchDestination(
      label: 'Reports & Analytics',
      permissions: const ['reports:read'],
      module: 'reports',
      icon: Icons.insert_chart_outlined_rounded,
      iconBackground: AppColors.infoBackground,
      iconColor: AppColors.infoBlue,
      open: () => openPermittedPage(
        title: 'Reports & Analytics',
        anyOf: const ['reports:read'],
        builder: () => const TeamReportsPage(),
      ),
    ),
    StaffSearchDestination(
      label: 'Compliance & Audit',
      permissions: const ['compliance:read'],
      module: 'compliance',
      icon: Icons.verified_user_outlined,
      iconBackground: AppColors.activeBackground,
      iconColor: AppColors.activeGreen,
      open: () => openPermittedPage(
        title: 'Compliance & Audit',
        anyOf: const ['compliance:read'],
        builder: () => const CompliancePage(),
      ),
    ),
    // Daily Activity UI temporarily hidden for all roles (code kept).
    StaffSearchDestination(
      label: 'Finance & Payroll',
      permissions: const ['payroll:read', 'finance:read', 'billing:read'],
      module: 'payroll',
      icon: Icons.account_balance_wallet_outlined,
      iconBackground: AppColors.urgentBackgroundSoft,
      iconColor: AppColors.urgentAmber,
      // Staff portal surfaces the same module when payroll/finance perms exist.
      open: () => openPermittedPage(
        title: 'Finance & Payroll',
        anyOf: const ['payroll:read', 'finance:read', 'billing:read'],
        builder: () => const FinancePage(),
      ),
    ),
    StaffSearchDestination(
      label: 'Documents Management',
      permissions: const ['documents:read'],
      module: 'documents',
      icon: Icons.folder_outlined,
      iconBackground: AppColors.nightBackground,
      iconColor: AppColors.nightPurple,
      open: () => openPermittedPage(
        title: 'Documents Management',
        anyOf: const ['documents:read'],
        builder: () => const StaffDocumentsPage(),
      ),
    ),
    StaffSearchDestination(
      label: 'Appointments',
      permissions: const ['appointments:read'],
      module: 'appointments',
      icon: Icons.event_available_outlined,
      iconBackground: AppColors.activeBackground,
      iconColor: AppColors.activeGreen,
      open: () => openPermittedPage(
        title: 'Appointments',
        anyOf: const ['appointments:read'],
        builder: () => const StaffAppointmentsPage(),
      ),
    ),
    StaffSearchDestination(
      label: 'Training',
      permissions: const ['training:read'],
      module: 'training',
      icon: Icons.school_outlined,
      iconBackground: AppColors.urgentBackgroundSoft,
      iconColor: AppColors.urgentAmber,
      open: () => openPermittedPage(
        title: 'Training',
        anyOf: const ['training:read'],
        builder: () => const StaffTrainingPage(),
      ),
    ),
    StaffSearchDestination(
      label: 'Support & Tickets',
      permissions: const ['tickets:view_own', 'tickets:view_tenant'],
      module: 'tickets',
      icon: Icons.support_agent_outlined,
      iconBackground: AppColors.infoBackground,
      iconColor: AppColors.infoBlue,
      open: () => openPermittedPage(
        title: 'Support & Tickets',
        anyOf: const ['tickets:view_own', 'tickets:view_tenant'],
        builder: () => const SupportTicketsPage(),
      ),
    ),
    StaffSearchDestination(
      label: 'Communication',
      permissions: const ['messaging:read'],
      module: 'messaging',
      icon: Icons.forum_outlined,
      iconBackground: AppColors.infoBackground,
      iconColor: AppColors.infoBlue,
      open: () => openPermittedPage(
        title: 'Communication',
        anyOf: const ['messaging:read'],
        builder: () => const CommunicationPage(showStaffBottomNav: true),
      ),
    ),
    StaffSearchDestination(
      label: 'AI Alerts & Insights',
      permissions: const [],
      addon: 'ai_drafting',
      icon: Icons.auto_awesome_outlined,
      iconBackground: AppColors.nightBackground,
      iconColor: AppColors.nightPurple,
      open: () => openPermittedPage(
        title: 'AI Alerts & Insights',
        anyOf: const [],
        builder: () => const AiAlertsPage(),
      ),
    ),
    StaffSearchDestination(
      label: 'Settings',
      permissions: const ['settings:read'],
      icon: Icons.settings_outlined,
      iconBackground: AppColors.nightBackground,
      iconColor: AppColors.nightPurple,
      open: () => openPermittedPage(
        title: 'Settings',
        anyOf: const ['settings:read'],
        builder: () => const OrgSettingsPage(showShell: false),
      ),
    ),
  ];
}

/// Permission a record group needs before it is listed.
String staffSearchRecordPermission(StaffSearchRecordType type) {
  switch (type) {
    case StaffSearchRecordType.client:
      return 'clients:read';
    case StaffSearchRecordType.document:
      return 'documents:read';
    case StaffSearchRecordType.medication:
      return 'mar:read';
  }
}

String staffSearchRecordGroupLabel(StaffSearchRecordType type) {
  switch (type) {
    case StaffSearchRecordType.client:
      return 'Clients';
    case StaffSearchRecordType.document:
      return 'Documents';
    case StaffSearchRecordType.medication:
      return 'Medications';
  }
}

void openStaffSearchRecord(StaffSearchRecord record) {
  switch (record.type) {
    case StaffSearchRecordType.client:
      openPermittedPage(
        title: 'Clients',
        anyOf: const ['clients:read'],
        builder: () => const StaffClientsPage(),
      );
    case StaffSearchRecordType.document:
      openPermittedPage(
        title: 'Documents Management',
        anyOf: const ['documents:read'],
        builder: () => const StaffDocumentsPage(),
      );
    case StaffSearchRecordType.medication:
      openPermittedPage(
        title: 'Medication MAR',
        anyOf: const ['mar:read'],
        builder: () => const StaffMedicationPage(),
      );
  }
}
