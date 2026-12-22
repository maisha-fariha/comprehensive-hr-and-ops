import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/roles/permission_gate.dart';
import '../../../core/roles/user_session.dart';
import '../ai_alerts/presentation/pages/ai_alerts_page.dart';
import '../appointments/presentation/pages/hr_appointments_page.dart';
import '../clients/presentation/pages/clients_page.dart';
import '../communication/presentation/pages/communication_page.dart';
import '../daily_logs/presentation/pages/daily_logs_page.dart';
import '../documents/presentation/pages/hr_documents_page.dart';
import '../emergency/presentation/pages/emergency_page.dart';
import '../finance/presentation/pages/finance_page.dart';
import '../handovers/presentation/pages/handovers_page.dart';
import '../hr_shell.dart';
import '../inventory/presentation/pages/inventory_page.dart';
import '../../staff/medication/presentation/pages/staff_medication_page.dart';
import '../training/presentation/pages/hr_training_page.dart';
import '../profile_settings/presentation/pages/hr_profile_settings_page.dart';
import '../org_settings/presentation/pages/org_settings_page.dart';
import '../recurring_checks/presentation/pages/recurring_checks_page.dart';
import '../residences/presentation/pages/residences_page.dart';
import '../compliance/presentation/pages/compliance_page.dart';
import '../tasks_compliance/presentation/pages/tasks_compliance_page.dart';
import '../team_reports/presentation/pages/team_reports_page.dart';
import '../users_access/presentation/pages/users_access_page.dart';
import '../../common/support_tickets/presentation/pages/support_tickets_page.dart';

/// A page the Manager can navigate to from the More menu or the
/// "Search pages" sheet on the dashboard.
class ManagerDestination {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final VoidCallback open;

  /// Extra words matched by the "Search pages" sheet.
  final List<String> keywords;

  /// Listed in the More menu (bottom-nav tabs are not).
  final bool inMoreMenu;

  const ManagerDestination({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.open,
    this.keywords = const [],
    this.inMoreMenu = true,
  });

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) ||
        subtitle.toLowerCase().contains(q) ||
        keywords.any((k) => k.contains(q));
  }
}

/// Web sidebar uses "Task Management" and "Compliance & Audit" as separate items.
String tasksMenuTitle(UserSession? session) {
  if (session == null || !session.permissionsReady) return 'Task Management';
  return 'Task Management';
}

UserSession? _session() {
  try {
    return Get.find<UserSession>();
  } catch (_) {
    return null;
  }
}

void _openTab(int index) => Get.offAll(() => HrShell(initialIndex: index));

/// Every manager destination the signed-in user has permission to open.
List<ManagerDestination> managerDestinations() {
  final session = _session();
  // Deny until grants are known, and deny when missing — never list a
  // module the user cannot open (no "Access denied" / Missing permission).
  bool can(String permission, {String? module}) =>
      session != null &&
      session.permissionsReady &&
      session.canAccessNav(anyOf: [permission], module: module);

  return [
    if (can('dashboard:read'))
      ManagerDestination(
        title: 'Dashboard',
        subtitle: 'Today at a glance',
        icon: Icons.dashboard_outlined,
        iconBackground: AppColors.infoBackground,
        iconColor: AppColors.infoBlue,
        open: () => _openTab(0),
        keywords: const ['home', 'overview'],
        inMoreMenu: false,
      ),
    if (can('users:read') ||
        can('roles:read') ||
        can('staff:update') ||
        can('staff:write'))
      ManagerDestination(
        title: 'Users & Access',
        subtitle: 'Accounts, roles and permission grants',
        icon: Icons.admin_panel_settings_outlined,
        iconBackground: AppColors.nightBackground,
        iconColor: AppColors.nightPurple,
        open: () => openPermittedPage(
          title: 'Users & Access',
          anyOf: const [
            'users:read',
            'roles:read',
            'staff:update',
            'staff:write',
          ],
          builder: () => const UsersAccessPage(),
        ),
        keywords: const ['users', 'roles', 'permissions', 'access', 'rbac'],
      ),
    if (can('residences:read'))
      ManagerDestination(
        title: 'Residences',
        subtitle: 'Homes, capacity & rooms',
        icon: Icons.home_work_outlined,
        iconBackground: AppColors.quickActionCreateShiftBg,
        iconColor: AppColors.secondaryTeal,
        open: () => openPermittedPage(
          title: 'Residences',
          anyOf: const ['residences:read'],
          builder: () => const ResidencesPage(),
        ),
        keywords: const ['homes', 'beds', 'rooms', 'houses'],
      ),
    if (session != null &&
        session.permissionsReady &&
        session.canAccessClients)
      ManagerDestination(
        title: 'Clients',
        subtitle: 'Client directory & care profiles',
        icon: Icons.people_outline_rounded,
        iconBackground: AppColors.activeBackground,
        iconColor: AppColors.activeGreen,
        open: () => openPermittedPage(
          title: 'Clients',
          anyOf: const ['clients:read'],
          builder: () => const ClientsPage(),
        ),
        keywords: const ['residents', 'directory', 'care plan'],
      ),
    // Admissions UI temporarily hidden for all roles (code kept).
    // if (can('admissions:read'))
    //   ManagerDestination(
    //     title: 'Admissions',
    //     ...
    //   ),
    if (can('scheduling:read', module: 'scheduling'))
      ManagerDestination(
        title: 'Scheduling',
        subtitle: 'Shifts, coverage & swap requests',
        icon: Icons.calendar_month_outlined,
        iconBackground: AppColors.infoBackground,
        iconColor: AppColors.infoBlue,
        open: () => _openTab(1),
        keywords: const ['schedule', 'shifts', 'rota'],
        inMoreMenu: false,
      ),
    if (can('attendance:read', module: 'attendance'))
      ManagerDestination(
        title: 'Attendance',
        subtitle: 'Check-ins, lateness & overtime',
        icon: Icons.access_time_rounded,
        iconBackground: AppColors.activeBackground,
        iconColor: AppColors.activeGreen,
        open: () => _openTab(2),
        keywords: const ['clock', 'timesheet'],
        inMoreMenu: false,
      ),
    if (can('incidents:read', module: 'incidents'))
      ManagerDestination(
        title: 'Incidents',
        subtitle: 'Alerts & incident reports',
        icon: Icons.report_gmailerrorred_rounded,
        iconBackground: AppColors.criticalBackgroundSoft,
        iconColor: AppColors.criticalRed,
        open: () => _openTab(3),
        keywords: const ['alerts'],
        inMoreMenu: false,
      ),
    if (can('emergency:read'))
      ManagerDestination(
        title: 'Emergency',
        subtitle: 'Raised alarms and who is responding',
        icon: Icons.crisis_alert_rounded,
        iconBackground: AppColors.criticalBackgroundSoft,
        iconColor: AppColors.criticalRed,
        open: () => openPermittedPage(
          title: 'Emergency',
          anyOf: const ['emergency:read'],
          builder: () => const EmergencyPage(),
        ),
        keywords: const ['emergency', 'alarm', 'alarms', 'sos', 'alert'],
      ),
    if (can('daily-logs:read'))
      ManagerDestination(
        title: 'Daily Logs',
        subtitle: 'Today’s board, review & resident notes',
        icon: Icons.assignment_outlined,
        iconBackground: AppColors.infoBackground,
        iconColor: AppColors.infoBlue,
        open: () => openPermittedPage(
          title: 'Daily Logs',
          anyOf: const ['daily-logs:read'],
          builder: () => const DailyLogsPage(),
        ),
        keywords: const ['handovers', 'logs', 'notes'],
      ),
    if (can('shift-handovers:read', module: 'scheduling'))
      ManagerDestination(
        title: 'Shift Handovers',
        subtitle: 'What one shift tells the next',
        icon: Icons.edit_note_rounded,
        iconBackground: AppColors.activeBackground,
        iconColor: AppColors.secondaryTeal,
        open: () => openPermittedPage(
          title: 'Shift Handovers',
          anyOf: const ['shift-handovers:read'],
          builder: () => const HandoversPage(),
        ),
        keywords: const ['handover', 'handovers', 'shift notes'],
      ),
    if (can('recurring-checks:read', module: 'scheduling'))
      ManagerDestination(
        title: 'Recurring Checks',
        subtitle: 'Scheduled resident checks, due and recorded',
        icon: Icons.timer_outlined,
        iconBackground: AppColors.activeBackground,
        iconColor: AppColors.secondaryTeal,
        open: () => openPermittedPage(
          title: 'Recurring Checks',
          anyOf: const ['recurring-checks:read'],
          builder: () => const RecurringChecksPage(),
        ),
        keywords: const ['recurring', 'checks', 'welfare', 'vitals', 'schedule'],
      ),
    if (can('mar:read', module: 'mar'))
      ManagerDestination(
        title: 'Medication Administration Record (MAR)',
        subtitle: 'Rounds, PRN, charted doses and stock',
        icon: Icons.medication_outlined,
        iconBackground: AppColors.activeBackground,
        iconColor: AppColors.activeGreen,
        open: () => openPermittedPage(
          title: 'Medication Administration Record (MAR)',
          anyOf: const ['mar:read'],
          builder: () => const StaffMedicationPage(showStaffBottomNav: false),
        ),
        keywords: const ['mar', 'meds', 'medication'],
      ),
    // Daily Activity UI temporarily hidden for all roles (code kept).
    // if (can('client-activities:read'))
    //   ManagerDestination(
    //     title: 'Daily Activity',
    //     ...
    //   ),
    if (can('appointments:read', module: 'appointments'))
      ManagerDestination(
        title: 'Appointments',
        subtitle: 'Family visit requests, approvals and bookings',
        icon: Icons.event_available_rounded,
        iconBackground: AppColors.urgentBackground,
        iconColor: AppColors.urgentAmber,
        open: () => openPermittedPage(
          title: 'Appointments',
          anyOf: const ['appointments:read'],
          builder: () => const HrAppointmentsPage(),
        ),
        keywords: const [
          'appointments',
          'appointment',
          'visits',
          'family visit',
          'approvals',
          'booking',
          'outing',
          'outings',
        ],
      ),
    if (can('inventory:read', module: 'inventory'))
      ManagerDestination(
        title: 'Inventory',
        subtitle: 'Stock, counts, transfers & purchasing',
        icon: Icons.inventory_2_outlined,
        iconBackground: AppColors.urgentBackground,
        iconColor: AppColors.urgentAmber,
        open: () => openPermittedPage(
          title: 'Inventory',
          anyOf: const ['inventory:read'],
          builder: () => const InventoryPage(),
        ),
        keywords: const ['inventory', 'stock', 'supplies', 'items', 'counts', 'transfers', 'purchasing', 'orders', 'suppliers'],
      ),
    if (can('documents:read', module: 'documents'))
      ManagerDestination(
        title: 'Documents',
        subtitle:
            'Certificates, care plans, policies & compliance filings',
        icon: Icons.folder_copy_outlined,
        iconBackground: AppColors.infoBackground,
        iconColor: AppColors.infoBlue,
        open: () => openPermittedPage(
          title: 'Documents',
          anyOf: const ['documents:read'],
          builder: () => const HrDocumentsPage(),
        ),
        keywords: const [
          'documents',
          'documentation',
          'certificates',
          'files',
          'compliance',
          'statutory',
          'expiry',
          'registry',
        ],
      ),
    if (can('training:read', module: 'training'))
      ManagerDestination(
        title: 'Training',
        subtitle: 'Courses, assignments, sittings & certificates',
        icon: Icons.school_outlined,
        iconBackground: AppColors.nightBackground,
        iconColor: AppColors.nightPurple,
        open: () => openPermittedPage(
          title: 'Training',
          anyOf: const ['training:read'],
          builder: () => const HrTrainingPage(),
        ),
        keywords: const ['training', 'course', 'courses', 'certificate', 'quiz', 'assignment', 'learning'],
      ),
    if (can('payroll:read', module: 'payroll') ||
        can('finance:read', module: 'payroll') ||
        can('billing:read', module: 'payroll'))
      ManagerDestination(
        title: 'Finance & Payroll',
        subtitle: 'Overview, pay runs, residence P&L & claims',
        icon: Icons.account_balance_wallet_outlined,
        iconBackground: AppColors.urgentBackgroundSoft,
        iconColor: AppColors.urgentAmber,
        open: () => openPermittedPage(
          title: 'Finance & Payroll',
          anyOf: const ['payroll:read', 'finance:read', 'billing:read'],
          builder: () => const FinancePage(),
        ),
        keywords: const [
          'finance',
          'payroll',
          'payslip',
          'claims',
          'expense',
          'mileage',
          'p&l',
          'profit',
        ],
      ),
    if (can('tasks:read'))
      ManagerDestination(
        title: tasksMenuTitle(session),
        subtitle: 'Due tasks, review queue & recurring work',
        icon: Icons.fact_check_outlined,
        iconBackground: AppColors.urgentBackground,
        iconColor: AppColors.urgentAmber,
        open: () => openPermittedPage(
          title: 'Task Management',
          anyOf: const ['tasks:read'],
          builder: () => const TasksCompliancePage(),
        ),
        keywords: const ['tasks', 'review', 'recurring'],
      ),
    if (can('compliance:read', module: 'compliance'))
      ManagerDestination(
        title: 'Compliance & Audit',
        subtitle: 'Readiness, requirements, findings & audit log',
        icon: Icons.verified_user_outlined,
        iconBackground: AppColors.infoBackground,
        iconColor: AppColors.infoBlue,
        open: () => openPermittedPage(
          title: 'Compliance & Audit',
          anyOf: const ['compliance:read'],
          builder: () => const CompliancePage(),
        ),
        keywords: const [
          'compliance',
          'audit',
          'findings',
          'requirements',
          'checks',
          'corrective',
        ],
      ),
    if (can('messaging:read', module: 'messaging'))
      ManagerDestination(
        title: 'Communication',
        subtitle: 'Announcements & messages',
        icon: Icons.chat_bubble_outline_rounded,
        iconBackground: AppColors.quickActionMessageBg,
        iconColor: AppColors.quickActionMessageIcon,
        open: () => openPermittedPage(
          title: 'Communication',
          anyOf: const ['messaging:read'],
          builder: () => const CommunicationPage(),
        ),
        keywords: const ['messages', 'chat', 'announcements'],
      ),
    // Web checks the `tickets` plan module on the page.
    if (can('tickets:view_own', module: 'tickets') ||
        can('tickets:view_tenant', module: 'tickets'))
      ManagerDestination(
        title: 'Support & Tickets',
        subtitle: 'Tenant support requests and replies',
        icon: Icons.support_agent_outlined,
        iconBackground: AppColors.infoBackground,
        iconColor: AppColors.infoBlue,
        open: () => openPermittedPage(
          title: 'Support & Tickets',
          anyOf: const ['tickets:view_own', 'tickets:view_tenant'],
          builder: () => const SupportTicketsPage(),
        ),
        keywords: const ['support', 'tickets', 'helpdesk', 'help'],
      ),
    // Web: no permission; shown when the AI add-on is on.
    if (Get.isRegistered<UserSession>() &&
        Get.find<UserSession>().hasAddon('ai_drafting'))
      ManagerDestination(
        title: 'AI Alerts & Insights',
        subtitle:
            'Scheduled AI checks — medication, incidents, rotas, stock and more',
        icon: Icons.auto_awesome_outlined,
        iconBackground: AppColors.nightBackground,
        iconColor: AppColors.nightPurple,
        open: () => openPermittedPage(
          title: 'AI Alerts & Insights',
          anyOf: const [],
          builder: () => const AiAlertsPage(),
        ),
        keywords: const [
          'ai',
          'alerts',
          'insights',
          'automations',
          'reorder',
          'reports',
        ],
      ),
    if (can('reports:read', module: 'reports'))
      ManagerDestination(
        title: 'Reports & Analytics',
        subtitle: 'Team, reports, insights & exports',
        icon: Icons.insert_chart_outlined_rounded,
        iconBackground: AppColors.infoBackground,
        iconColor: AppColors.infoBlue,
        open: () => openPermittedPage(
          title: 'Reports & Analytics',
          anyOf: const ['reports:read'],
          builder: () => const TeamReportsPage(),
        ),
        keywords: const [
          'reports',
          'analytics',
          'insights',
          'exports',
          'team reports',
          'kpi',
        ],
      ),
    if (can('settings:read'))
      ManagerDestination(
        title: 'Settings',
        subtitle:
            'General, notifications, security, family portal, payroll & care',
        icon: Icons.settings_outlined,
        iconBackground: AppColors.infoBackground,
        iconColor: AppColors.infoBlue,
        open: () => openPermittedPage(
          title: 'Settings',
          anyOf: const ['settings:read'],
          builder: () => const OrgSettingsPage(),
        ),
        keywords: const [
          'settings',
          'organisation',
          'organization',
          'timezone',
          'payroll',
          'notifications',
          'security',
          'family portal',
          'care & operations',
        ],
      ),
    ManagerDestination(
      title: 'My Profile',
      subtitle: 'Account, residences & preferences',
      icon: Icons.person_outline_rounded,
      iconBackground: AppColors.criticalBackgroundSoft,
      iconColor: AppColors.criticalRed,
      open: () => Get.to(() => const HrProfileSettingsPage()),
      keywords: const ['profile', 'password', 'account', 'settings'],
    ),
  ];
}
