import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../handovers/presentation/widgets/handover_common.dart';

/// Web highlighted warning (`role="status"`, warning border) explaining why a
/// part of the employee form is hidden for this role.
class AccessCallout extends StatelessWidget {
  final String title;
  final String body;

  const AccessCallout({super.key, required this.title, required this.body});

  /// Web copy when pay fields are hidden (no `payroll:write`).
  static const payroll = AccessCallout(
    key: ValueKey('callout-payroll-access'),
    title: 'Payroll access required',
    body:
        'Pay figures can only be viewed or updated by someone with payroll access. Ask an administrator to grant your role payroll permissions, or have a payroll admin update these figures.',
  );

  /// Web copy when Add Document is hidden (no `documents:write`).
  static const documents = AccessCallout(
    key: ValueKey('callout-document-access'),
    title: 'Document upload access required',
    body:
        'New documents can only be added by someone with document write access. Ask an administrator to grant your role document upload permissions, or have an authorized user add them.',
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.urgentBackgroundSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.urgentAmber.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.warning_amber_rounded,
              size: 16,
              color: AppColors.urgentAmber,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: handoverText(
                    context,
                    12.5,
                    weight: FontWeight.w600,
                    color: AppColors.urgentAmber,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: handoverText(context, 12, color: AppColors.textBody),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
