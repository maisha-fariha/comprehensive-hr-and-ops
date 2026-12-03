import 'package:flutter/foundation.dart';

/// A selectable client/resident from `GET /clients?search=`.
@immutable
class IncidentClientOption {
  final String id;
  final String name;
  final String? residenceId;
  final String? residenceName;
  final String? subtitle;

  /// Resident record fields for the web "From the resident’s record" card.
  final String? middleName;
  final String? firstName;
  final String? lastName;
  final String? dateOfBirth;
  final String? gender;
  final String? roomNumber;
  final String? careLevel;

  const IncidentClientOption({
    required this.id,
    required this.name,
    this.residenceId,
    this.residenceName,
    this.subtitle,
    this.middleName,
    this.firstName,
    this.lastName,
    this.dateOfBirth,
    this.gender,
    this.roomNumber,
    this.careLevel,
  });

  /// Web card name: first, middle and last name.
  String get recordName {
    final parts = [firstName, middleName, lastName]
        .map((p) => p?.trim() ?? '')
        .where((p) => p.isNotEmpty)
        .toList();
    return parts.isEmpty ? name : parts.join(' ');
  }

}
