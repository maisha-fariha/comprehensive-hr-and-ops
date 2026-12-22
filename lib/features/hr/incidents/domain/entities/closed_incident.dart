import 'package:flutter/foundation.dart';

import 'incidents_enums.dart';

/// A single row in the "Resolved Incidents" list on the Closed tab. Covers
/// both terminal states Figma shows in this tab: a fully reviewed
/// "Resolved" incident (with a reviewer) and an "Archived" one (no reviewer
/// shown in the source screenshot).
@immutable
class ClosedIncident {
  final String id;
  final String title;
  final IncidentIconKind iconKind;
  final bool isArchived;
  final String subtitle;
  final String dateLabel;
  final String? reviewerInitials;
  final String? reviewerName;

  /// Web table columns (ID, category, residence, severity, reported,
  /// acknowledgement, CIR deadline).
  final String shortId;
  final String category;
  final String residence;
  final IncidentSeverity? severity;
  final String reportedAtLabel;
  final String reportedBy;
  final String? acknowledgedAtLabel;
  final DateTime? regulatoryDeadlineAt;
  final DateTime? notificationFiledAt;

  const ClosedIncident({
    required this.id,
    required this.title,
    required this.iconKind,
    required this.isArchived,
    required this.subtitle,
    required this.dateLabel,
    this.reviewerInitials,
    this.reviewerName,
    this.shortId = '',
    this.category = '',
    this.residence = '',
    this.severity,
    this.reportedAtLabel = '',
    this.reportedBy = '',
    this.acknowledgedAtLabel,
    this.regulatoryDeadlineAt,
    this.notificationFiledAt,
  });
}
