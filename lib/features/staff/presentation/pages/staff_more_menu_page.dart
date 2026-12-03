import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:gems_responsive/gems_responsive.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimens.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/roles/permission_gate.dart';
import '../../../../core/roles/user_session.dart';
import '../../daily_activity/presentation/pages/staff_daily_activity_page.dart';
import '../../extras/presentation/pages/staff_admissions_page.dart';
import '../../extras/presentation/pages/staff_appointments_page.dart';
import '../../../common/support_tickets/presentation/pages/support_tickets_page.dart';
import '../../extras/presentation/pages/staff_clients_page.dart';
import '../../extras/presentation/pages/staff_documents_page.dart';
import '../../extras/presentation/pages/staff_emergency_page.dart';
import '../../extras/presentation/pages/staff_inventory_page.dart';
import '../../extras/presentation/pages/staff_recurring_checks_page.dart';
import '../../extras/presentation/pages/staff_residences_page.dart';
import '../../extras/presentation/pages/staff_shift_handovers_page.dart';
import '../../extras/presentation/pages/staff_training_page.dart';
import '../../incidents/presentation/pages/staff_incidents_list_page.dart';
import '../../../hr/ai_alerts/presentation/pages/ai_alerts_page.dart';
import '../../../hr/communication/presentation/pages/communication_page.dart';
import '../../../hr/org_settings/presentation/pages/org_settings_page.dart';
import '../open_staff_profile.dart';
import '../widgets/staff_menu_entry.dart';

class StaffMoreMenuPage extends StatelessWidget {
  const StaffMoreMenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = Get.find<UserSession>();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceWhite,
        elevation: 0,
        centerTitle: false,
        title: Text(
          'More',
          style: AppTextStyles.base(
            fontSize: ResponsiveHelper.getResponsiveFontSize(context, 18),
            fontWeight: AppFontWeight.semiBold,
            color: AppColors.textHeading,
          ),
        ),
      ),
      body: SafeArea(
        child: Obx(() {
          session.permissionEpoch;
          bool can(String permission) =>
              session.permissionsReady && session.can(permission);
          final entries = <StaffMenuEntry>[
            if (can('residences:read'))
              const StaffMenuEntry(
                icon: Icons.home_work_outlined,
                iconBackground: AppColors.activeBackground,
                iconColor: AppColors.activeGreen,
                title: 'Residence',
                subtitle: 'Your assigned home and residence details',
              ),
            if (session.permissionsReady && session.canAccessClients)
              const StaffMenuEntry(
                icon: Icons.groups_outlined,
                iconBackground: AppColors.infoBackground,
                iconColor: AppColors.infoBlue,
                title: 'Clients',
                subtitle: 'Client directory, profiles, and admissions',
              ),
            // Web sidebar also needs the plan module (`hasModule`).
            if (can('recurring-checks:read') && session.hasModule('scheduling'))
              const StaffMenuEntry(
                icon: Icons.fact_check_outlined,
                iconBackground: AppColors.urgentBackground,
                iconColor: AppColors.urgentAmber,
                title: 'Recurring Checks',
                subtitle: 'Due recurring checks assigned to you',
              ),
            if (session.permissionsReady && session.canReadEmergency)
              const StaffMenuEntry(
                icon: Icons.warning_amber_rounded,
                iconBackground: AppColors.urgentBackground,
                iconColor: AppColors.criticalRed,
                title: 'Emergency',
                subtitle: 'Active alarms and response alerts',
              ),
            if (session.permissionsReady &&
                session.canAccessHandovers &&
                session.hasModule('scheduling'))
              const StaffMenuEntry(
                icon: Icons.swap_horiz_rounded,
                iconBackground: AppColors.infoBackground,
                iconColor: AppColors.infoBlue,
                title: 'Shift handovers',
                subtitle: 'Write and acknowledge handovers',
              ),
            // Daily Activity UI temporarily hidden for all roles (code kept).
            if (session.permissionsReady &&
                session.canAccessMessaging &&
                session.hasModule('messaging'))
              const StaffMenuEntry(
                icon: Icons.forum_outlined,
                iconBackground: AppColors.infoBackground,
                iconColor: AppColors.infoBlue,
                title: 'Communication',
                subtitle: 'Direct, group, and family conversations',
              ),
            if (session.permissionsReady &&
                session.canAccessDocuments &&
                session.hasModule('documents'))
              const StaffMenuEntry(
                icon: Icons.folder_outlined,
                iconBackground: AppColors.nightBackground,
                iconColor: AppColors.nightPurple,
                title: 'Documents Management',
                subtitle: 'Care plans, certificates, and filings',
              ),
            if (session.permissionsReady &&
                session.canAccessAppointments &&
                session.hasModule('appointments'))
              const StaffMenuEntry(
                icon: Icons.event_available_outlined,
                iconBackground: AppColors.activeBackground,
                iconColor: AppColors.activeGreen,
                title: 'Appointments',
                subtitle: 'Visits and scheduled appointments',
              ),
            if (session.permissionsReady &&
                session.canAccessTraining &&
                session.hasModule('training'))
              const StaffMenuEntry(
                icon: Icons.school_outlined,
                iconBackground: AppColors.urgentBackgroundSoft,
                iconColor: AppColors.urgentAmber,
                title: 'Training',
                subtitle: 'Assignments, quizzes, and certificates',
              ),
            if (session.permissionsReady &&
                session.canAccessInventory &&
                session.hasModule('inventory'))
              const StaffMenuEntry(
                icon: Icons.inventory_2_outlined,
                iconBackground: AppColors.nightBackground,
                iconColor: AppColors.nightPurple,
                title: 'Inventory',
                subtitle: 'Stock on hand at your residence',
              ),
            // Admissions UI temporarily hidden for all roles (code kept).
            if ((can('tickets:view_own') || can('tickets:view_tenant')) &&
                session.hasModule('tickets'))
              const StaffMenuEntry(
                icon: Icons.support_agent_outlined,
                iconBackground: AppColors.infoBackground,
                iconColor: AppColors.infoBlue,
                title: 'Support & Tickets',
                subtitle: 'Tenant support requests and replies',
              ),
            if (session.permissionsReady &&
                session.canAccessIncidents &&
                session.hasModule('incidents'))
              const StaffMenuEntry(
                icon: Icons.report_gmailerrorred_outlined,
                iconBackground: AppColors.urgentBackground,
                iconColor: AppColors.criticalRed,
                title: 'Incidents',
                subtitle: 'My reports & all residence incidents',
              ),
            // Web: no permission; shown when the AI add-on is on.
            if (session.hasAddon('ai_drafting'))
              const StaffMenuEntry(
                icon: Icons.auto_awesome_outlined,
                iconBackground: AppColors.nightBackground,
                iconColor: AppColors.nightPurple,
                title: 'AI Alerts & Insights',
                subtitle:
                    'Scheduled AI checks — medication, incidents, rotas, stock',
              ),
            if (can('settings:read'))
              const StaffMenuEntry(
                icon: Icons.settings_outlined,
                iconBackground: AppColors.nightBackground,
                iconColor: AppColors.nightPurple,
                title: 'Settings',
                subtitle: 'Organisation, notifications, payroll & care',
              ),
            const StaffMenuEntry(
              icon: Icons.person_outline_rounded,
              iconBackground: AppColors.nightBackground,
              iconColor: AppColors.nightPurple,
              title: 'My Profile',
              subtitle: 'Account & preferences',
            ),
          ];

          return ListView.separated(
            padding: ResponsiveHelper.getResponsivePadding(
              context,
              horizontal: AppDimens.screenPaddingHorizontal,
              vertical: 20,
            ),
            itemCount: entries.length,
            separatorBuilder: (context, index) => SizedBox(
              height: ResponsiveHelper.getResponsiveHeight(context, 12),
            ),
            itemBuilder: (context, index) {
              final entry = entries[index];
              return StaffMenuTile(
                entry: entry,
                onTap: () => _open(entry.title),
              );
            },
          );
        }),
      ),
    );
  }

  void _open(String title) {
    switch (title) {
      case 'Residence':
        openPermittedPage(
          title: title,
          anyOf: const ['residences:read'],
          builder: () => const StaffResidencesPage(),
        );
      case 'Clients':
        openPermittedPage(
          title: title,
          anyOf: const ['clients:read'],
          builder: () => const StaffClientsPage(),
        );
      case 'Recurring Checks':
        openPermittedPage(
          title: title,
          anyOf: const ['recurring-checks:read'],
          builder: () => const StaffRecurringChecksPage(),
        );
      case 'Emergency':
        openPermittedPage(
          title: title,
          anyOf: const ['emergency:read', 'emergency:raise'],
          builder: () => const StaffEmergencyPage(),
        );
      case 'Shift handovers':
        openPermittedPage(
          title: title,
          anyOf: const ['shift-handovers:read'],
          builder: () => const StaffShiftHandoversPage(),
        );
      case 'Daily Activity':
        openPermittedPage(
          title: title,
          anyOf: const ['client-activities:read'],
          builder: () => const StaffDailyActivityPage(),
        );
      case 'Communication':
        openPermittedPage(
          title: title,
          anyOf: const ['messaging:read'],
          builder: () => const CommunicationPage(showStaffBottomNav: true),
        );
      case 'Documents Management':
        openPermittedPage(
          title: title,
          anyOf: const ['documents:read'],
          builder: () => const StaffDocumentsPage(),
        );
      case 'Appointments':
        openPermittedPage(
          title: title,
          anyOf: const ['appointments:read'],
          builder: () => const StaffAppointmentsPage(),
        );
      case 'Training':
        openPermittedPage(
          title: title,
          anyOf: const ['training:read'],
          builder: () => const StaffTrainingPage(),
        );
      case 'Inventory':
        openPermittedPage(
          title: title,
          anyOf: const ['inventory:read'],
          builder: () => const StaffInventoryPage(),
        );
      case 'Admissions':
        openPermittedPage(
          title: title,
          anyOf: const ['admissions:read'],
          builder: () => const StaffAdmissionsPage(),
        );
      case 'Support & Tickets':
        openPermittedPage(
          title: title,
          anyOf: const ['tickets:view_own', 'tickets:view_tenant'],
          builder: () => const SupportTicketsPage(),
        );
      case 'Incidents':
        openPermittedPage(
          title: title,
          anyOf: const ['incidents:read'],
          builder: () => const StaffIncidentsListPage(),
        );
      case 'AI Alerts & Insights':
        openPermittedPage(
          title: title,
          anyOf: const [],
          builder: () => const AiAlertsPage(),
        );
      case 'Settings':
        openPermittedPage(
          title: title,
          anyOf: const ['settings:read'],
          builder: () => const OrgSettingsPage(showShell: false),
        );
      case 'My Profile':
        openStaffProfile();
    }
  }
}
