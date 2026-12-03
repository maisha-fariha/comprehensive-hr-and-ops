import 'package:flutter/material.dart';
import 'package:gems_responsive/gems_responsive.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/formatting/web_formats.dart';
import '../../../../../core/widgets/app_svg_icon.dart';
import '../../../../../core/widgets/status_badge.dart';
import '../../../../../core/widgets/surface_card.dart';
import '../../domain/entities/closed_incident.dart';
import '../../domain/entities/incidents_enums.dart';
import 'incident_icon_style.dart';

/// A row on the Closed tab, carrying the web table columns: ID, incident and
/// category, client, residence, severity, reported (date and who), status
/// with its acknowledgement, and the CIR deadline.
class ClosedIncidentCard extends StatelessWidget {
  final ClosedIncident incident;

  const ClosedIncidentCard({super.key, required this.incident});

  static (String, Color, Color) _severity(IncidentSeverity s) => switch (s) {
        IncidentSeverity.critical =>
          ('CRITICAL', AppColors.criticalRed, AppColors.criticalBackgroundSoft),
        IncidentSeverity.high =>
          ('HIGH', AppColors.criticalRed, AppColors.criticalBackgroundSoft),
        IncidentSeverity.medium =>
          ('MEDIUM', AppColors.urgentAmber, AppColors.urgentBackground),
        IncidentSeverity.low =>
          ('LOW', AppColors.activeGreen, AppColors.activeBackground),
      };

  /// Web `eA`: regulator countdown, overdue, or filed.
  static (String, Color, Color)? _deadline(ClosedIncident i) {
    final due = i.regulatoryDeadlineAt;
    if (due == null) return null;
    if (i.notificationFiledAt != null) {
      return (
        'Regulator notified ${WebFormat.dateTime(i.notificationFiledAt)}',
        AppColors.activeGreen,
        AppColors.activeBackground,
      );
    }
    final hours = due.difference(DateTime.now()).inMinutes / 60;
    if (hours < 0) {
      return (
        'Notification overdue — due ${WebFormat.dateTime(due)}',
        AppColors.criticalRed,
        AppColors.criticalBackgroundSoft,
      );
    }
    final h = hours.floor();
    final m = ((hours - h) * 60).floor();
    return (
      'Regulator: ${h}h ${m}m left',
      hours <= 4 ? AppColors.criticalRed : AppColors.urgentAmber,
      hours <= 4 ? AppColors.criticalBackgroundSoft : AppColors.urgentBackground,
    );
  }

  @override
  Widget build(BuildContext context) {
    final i = incident;
    final iconStyle = IncidentIconStyle.forKind(i.iconKind);
    final iconBoxSize = ResponsiveHelper.getResponsiveSize(context, 42);
    final severity = i.severity == null ? null : _severity(i.severity!);
    final deadline = _deadline(i);
    final place = [
      i.subtitle,
      i.residence,
    ].where((p) => p.trim().isNotEmpty).join(' · ');

    TextStyle text(double size, FontWeight weight, Color color) => TextStyle(
          fontFamily: 'Outfit',
          fontWeight: weight,
          fontSize: ResponsiveHelper.getResponsiveFontSize(context, size),
          color: color,
        );

    return SurfaceCard.card(
      padding: ResponsiveHelper.getResponsivePadding(context, all: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: iconBoxSize,
                height: iconBoxSize,
                decoration: BoxDecoration(
                  color: AppColors.dividerLight,
                  borderRadius: BorderRadius.circular(
                    ResponsiveHelper.getResponsiveRadius(context, 12),
                  ),
                ),
                alignment: Alignment.center,
                child: iconStyle.asset != null
                    ? AppSvgIcon(
                        iconStyle.asset!,
                        size: 20,
                        color: AppColors.textSecondary,
                      )
                    : Icon(
                        iconStyle.materialIcon,
                        size: ResponsiveHelper.getResponsiveSize(context, 20),
                        color: AppColors.textSecondary,
                      ),
              ),
              SizedBox(width: ResponsiveHelper.getResponsiveWidth(context, 12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (i.shortId.isNotEmpty)
                      Text('#${i.shortId}',
                          style: text(11.5, FontWeight.w600,
                              AppColors.textSecondary)),
                    Text(
                      i.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text(15, FontWeight.w700, AppColors.textHeading),
                    ),
                    if (i.category.isNotEmpty && i.category != i.title)
                      Text(i.category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text(12, FontWeight.w400, AppColors.textMuted)),
                    if (place.isNotEmpty)
                      Text(place,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text(12.5, FontWeight.w400,
                              AppColors.textSecondary)),
                  ],
                ),
              ),
              if (severity != null) ...[
                SizedBox(width: ResponsiveHelper.getResponsiveWidth(context, 8)),
                StatusBadge(
                  label: severity.$1,
                  background: severity.$3,
                  foreground: severity.$2,
                  radius: 999,
                  fontSize: 11,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                ),
              ],
            ],
          ),
          Padding(
            padding: EdgeInsets.only(
              top: ResponsiveHelper.getResponsiveHeight(context, 12),
              bottom: ResponsiveHelper.getResponsiveHeight(context, 10),
            ),
            child: const Divider(height: 1, color: AppColors.dividerLight),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _ColumnLabel('REPORTED'),
                    const SizedBox(height: 4),
                    Text(i.reportedAtLabel.isEmpty ? '—' : i.reportedAtLabel,
                        style: text(13, FontWeight.w600, AppColors.textHeading)),
                    if (i.reportedBy.isNotEmpty)
                      Text(i.reportedBy,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text(11.5, FontWeight.w400,
                              AppColors.textMuted)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _ColumnLabel('STATUS'),
                    const SizedBox(height: 4),
                    StatusBadge(
                      label: i.isArchived ? 'Archived' : '● Closed',
                      background: i.isArchived
                          ? AppColors.dividerLight
                          : AppColors.activeBackground,
                      foreground: i.isArchived
                          ? AppColors.textSecondary
                          : AppColors.activeGreen,
                      radius: 999,
                      fontSize: 11,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                    ),
                    const SizedBox(height: 4),
                    i.acknowledgedAtLabel == null
                        ? Text('Unacknowledged',
                            style: text(11, FontWeight.w600,
                                AppColors.criticalRed))
                        : Text('Ack ${i.acknowledgedAtLabel}',
                            style: text(11, FontWeight.w400,
                                AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const _ColumnLabel('CIR DEADLINE'),
          const SizedBox(height: 4),
          if (deadline == null)
            Text('—', style: text(12, FontWeight.w400, AppColors.textMuted))
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: deadline.$3,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.schedule_rounded, size: 12, color: deadline.$2),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(deadline.$1,
                        style: text(11.5, FontWeight.w600, deadline.$2)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ColumnLabel extends StatelessWidget {
  final String text;

  const _ColumnLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'Outfit',
        fontWeight: FontWeight.w600,
        fontSize: ResponsiveHelper.getResponsiveFontSize(context, 10),
        color: AppColors.textFaint,
        letterSpacing: 0.3,
      ),
    );
  }
}
