import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/formatting/web_formats.dart';
import '../../../../../core/time/tenant_clock.dart';

/// Web Report Incident "From the resident’s record" card shown under
/// Related Client: name, age · date of birth, gender, room, residence and
/// care level. Read-only.
class IncidentClientRecordCard extends StatelessWidget {
  final String name;
  final String? dateOfBirth;
  final String? gender;
  final String? room;
  final String? residence;
  final String? careLevel;

  const IncidentClientRecordCard({
    super.key,
    required this.name,
    this.dateOfBirth,
    this.gender,
    this.room,
    this.residence,
    this.careLevel,
  });

  /// `YYYY-MM-DD` (or an ISO timestamp) as a calendar date.
  static DateTime? _calendarDay(String? raw) {
    final text = raw?.trim() ?? '';
    if (text.length < 10) return null;
    final parts = text.substring(0, 10).split('-').map(int.tryParse).toList();
    if (parts.length != 3 || parts.contains(null)) return null;
    return DateTime(parts[0]!, parts[1]!, parts[2]!);
  }

  static int? _age(DateTime born) {
    final now = TenantClock.now();
    var age = now.year - born.year;
    if (now.month < born.month ||
        (now.month == born.month && now.day < born.day)) {
      age--;
    }
    return age >= 0 ? age : null;
  }

  static String _text(String? v) =>
      (v == null || v.trim().isEmpty) ? '—' : v.trim();

  @override
  Widget build(BuildContext context) {
    final born = _calendarDay(dateOfBirth);
    final age = born == null ? null : _age(born);
    final dob = born == null
        ? '—'
        : '${age != null ? '$age · ' : ''}${WebFormat.date(DateTime.utc(born.year, born.month, born.day, 12))}';
    final rows = <(IconData, String, String)>[
      (Icons.person_outline_rounded, 'Name', _text(name)),
      (Icons.cake_outlined, 'Age · Date of birth', dob),
      (
        Icons.person_outline_rounded,
        'Gender',
        gender == null || gender!.trim().isEmpty
            ? '—'
            : WebFormat.humanise(gender),
      ),
      (Icons.bed_outlined, 'Room', _text(room)),
      (Icons.apartment_outlined, 'Residence', _text(residence)),
      (
        Icons.monitor_heart_outlined,
        'Care level',
        careLevel == null || careLevel!.trim().isEmpty
            ? '—'
            : WebFormat.humanise(careLevel),
      ),
    ];
    return Container(
      key: const ValueKey('incident-client-record'),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.filterButtonBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.searchBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'FROM THE RESIDENT’S RECORD',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            runSpacing: 12,
            children: [
              for (final (icon, label, value) in rows)
                FractionallySizedBox(
                  widthFactor: 0.5,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, size: 15, color: AppColors.textMuted),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                            Text(
                              value,
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textHeading,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
