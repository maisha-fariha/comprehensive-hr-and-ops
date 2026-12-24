import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/app_colors.dart';
import '../errors/app_snackbar.dart';
import 'user_session.dart';

/// Builds [builder] only while the signed-in user holds one of [anyOf].
///
/// When a tenant admin revokes the permission, the page is replaced and, if
/// it was pushed, popped. Hiding the menu is not the only check.
class PermissionGate extends StatelessWidget {
  final List<String> anyOf;
  final String title;
  final Widget Function() builder;

  const PermissionGate({
    super.key,
    required this.anyOf,
    required this.title,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    // Nothing to watch: an Obx that reads no observable throws (red screen).
    if (anyOf.isEmpty || !Get.isRegistered<UserSession>()) return builder();
    return Obx(() {
      if (_allowed()) return builder();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final navigator = Navigator.of(context);
        if (navigator.canPop()) navigator.pop();
      });
      return _PermissionBlocked(title: title);
    });
  }

  bool _allowed() => Get.find<UserSession>().canAny(anyOf);
}

void openPermittedPage({
  required String title,
  required List<String> anyOf,
  required Widget Function() builder,
}) {
  if (Get.isRegistered<UserSession>() &&
      !Get.find<UserSession>().canAny(anyOf)) {
    AppSnackbar.show(
      'Not allowed',
      'You do not have permission to open $title.',
      force: true,
    );
    return;
  }
  Get.to(
    () => PermissionGate(anyOf: anyOf, title: title, builder: builder),
    // GetX skips a push whose route name matches the current one. Every
    // gated page shares the PermissionGate type, so name each by its title
    // to let one gated page open another (e.g. Residences → Clients).
    routeName: '/PermissionGate-${title.hashCode}',
  );
}

/// Manager bottom-nav slots. More (4) is always available.
///
/// Optional tabs stay hidden until grants are known, and stay hidden when
/// the matching permission / tenant module is missing — never show then
/// error on tap (web `tenantNavItems` + `hasModule`).
bool managerTabAllowed(UserSession session, int index) {
  switch (index) {
    case 0:
      // Landing tab: visible before grants resolve; then needs dashboard.
      if (!session.permissionsReady) return true;
      return session.canAccessNav(anyOf: const ['dashboard:read']);
    case 1:
      return session.permissionsReady &&
          session.canAccessNav(
            anyOf: const ['scheduling:read'],
            module: 'scheduling',
          );
    case 2:
      return session.permissionsReady &&
          session.canAccessNav(
            anyOf: const ['attendance:read'],
            module: 'attendance',
          );
    case 3:
      return session.permissionsReady &&
          session.canAccessNav(
            anyOf: const ['incidents:read'],
            module: 'incidents',
          );
    default:
      return true;
  }
}

/// Staff bottom-nav slots. Home and More stay so the shell always has a place
/// to land; the home tiles themselves follow permissions.
///
/// Indices: 0 Home · 1 Schedule · 2 Attendance · 3 Daily Logs · 4 MAR/Tasks · 5 More
bool staffTabAllowed(UserSession session, int index) {
  switch (index) {
    case 1:
      return session.permissionsReady &&
          session.canAccessNav(
            anyOf: const ['scheduling:read'],
            module: 'scheduling',
          );
    case 2:
      return session.permissionsReady &&
          session.canAccessNav(
            anyOf: const ['attendance:read'],
            module: 'attendance',
          );
    case 3:
      return session.permissionsReady &&
          session.canAccessNav(anyOf: const ['daily-logs:read']);
    case 4:
      return session.permissionsReady &&
          // The tab lists MAR, Tasks, Recurring Checks and Communication;
          // each needs its plan module too (web `hasModule`).
          (session.canAccessNav(anyOf: const ['mar:read'], module: 'mar') ||
              session.canAccessNav(anyOf: const ['tasks:read']) ||
              session.canAccessNav(
                anyOf: const ['recurring-checks:read'],
                module: 'scheduling',
              ) ||
              session.canAccessNav(
                anyOf: const ['messaging:read'],
                module: 'messaging',
              ));
    default:
      return true;
  }
}

int firstAllowedTab({
  required int length,
  required bool Function(int index) allowed,
  int fallback = 0,
}) {
  // Prefer Home (0) and other low indices over More so a revoked Attendance
  // tab does not dump the user on More after swipe-refresh.
  for (var i = 0; i < length; i++) {
    if (allowed(i)) return i;
  }
  return allowed(fallback) ? fallback : 0;
}

class _PermissionBlocked extends StatelessWidget {
  final String title;

  const _PermissionBlocked({required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              '$title is not available for your account.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Outfit',
                fontSize: 15,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
