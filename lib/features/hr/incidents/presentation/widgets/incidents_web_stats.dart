import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../domain/entities/incidents_board.dart';

/// Web Incidents stat cards: Total, Open, Investigating, High or Critical,
/// Closed. Open / Investigating / Closed switch the list; High or Critical
/// opens the list of serious incidents.
class IncidentsWebStats extends StatelessWidget {
  final IncidentsCounts counts;
  final VoidCallback onOpen;
  final VoidCallback onInvestigating;
  final VoidCallback onSerious;
  final VoidCallback onClosed;

  const IncidentsWebStats({
    super.key,
    required this.counts,
    required this.onOpen,
    required this.onInvestigating,
    required this.onSerious,
    required this.onClosed,
  });

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      _card('total', 'Total Incidents', counts.total, Icons.assignment_outlined,
          AppColors.infoBlue, AppColors.infoBackground, null),
      _card('open', 'Open', counts.open, Icons.folder_open_outlined,
          AppColors.criticalRed, AppColors.criticalBackgroundSoft, onOpen),
      _card('investigating', 'Investigating', counts.investigating,
          Icons.search_rounded, AppColors.urgentAmber,
          AppColors.urgentBackgroundSoft, onInvestigating),
      _card('serious', 'High or Critical', counts.serious,
          Icons.shield_outlined, AppColors.urgentAmber,
          AppColors.urgentBackgroundSoft, onSerious),
      _card('closed', 'Closed', counts.closed, Icons.assignment_turned_in_outlined,
          AppColors.textSecondary, AppColors.dividerLight, onClosed),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final w = (c.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final card in cards) SizedBox(width: w, child: card)],
        );
      },
    );
  }

  Widget _card(String id, String label, int value, IconData icon, Color fg,
      Color bg, VoidCallback? onTap) {
    final body = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: fg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textHeading,
                  ),
                ),
                Text(
                  label.toUpperCase(),
                  maxLines: 2,
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return body;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('incident-stat-$id'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: body,
      ),
    );
  }
}
