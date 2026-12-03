import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/formatting/web_formats.dart';
import '../../../../../core/network/api_endpoints.dart';
import '../../../../../core/network/api_page_fetcher.dart';
import '../../../../../core/network/app_api_client.dart';
import '../../../../../core/network/json_codec.dart';
import '../../../../../core/widgets/app_bottom_sheet.dart';
import '../../../handovers/presentation/widgets/handover_common.dart';

class _SeriousRow {
  final String id;
  final String title;
  final String detail;
  final String severity;
  final String status;
  final String sortKey;

  const _SeriousRow(this.id, this.title, this.detail, this.severity,
      this.status, this.sortKey);
}

/// Web "High or critical incidents" — every high / critical incident,
/// whatever its status. Tapping one opens it.
Future<void> showSeriousIncidentsSheet(
  BuildContext context, {
  required void Function(String incidentId) onOpenIncident,
}) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (ctx) => _SeriousSheet(onOpenIncident: onOpenIncident),
  );
}

class _SeriousSheet extends StatefulWidget {
  final void Function(String incidentId) onOpenIncident;

  const _SeriousSheet({required this.onOpenIncident});

  @override
  State<_SeriousSheet> createState() => _SeriousSheetState();
}

class _SeriousSheetState extends State<_SeriousSheet> {
  List<_SeriousRow>? _rows;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = GetIt.instance<AppApiClient>();
    final results = await Future.wait([
      for (final severity in const ['critical', 'high'])
        ApiPageFetcher.fetchAll(
          api,
          path: ApiEndpoints.incidents,
          query: {'severity': severity},
          silent: true,
        ),
    ]);
    if (!mounted) return;
    final failed = results.where((r) => r.isFailure).firstOrNull;
    if (failed != null) {
      setState(() => _error = failed.error?.message ?? 'Could not load.');
      return;
    }
    final rows = <_SeriousRow>[];
    for (final r in results) {
      for (final raw in r.value!.whereType<Map>()) {
        final j = JsonCodec.asMap(raw);
        final id = JsonCodec.stringOr(j['id'], '');
        if (id.isEmpty) continue;
        final client = JsonCodec.mapAt(j, 'client');
        final clientName = [
          JsonCodec.string(client?['firstName']),
          JsonCodec.string(client?['lastName']),
        ].whereType<String>().join(' ').trim();
        final residence = JsonCodec.string(
              JsonCodec.mapAt(j, 'residence')?['name'] ?? j['residenceName'],
            ) ??
            '';
        final reportedRaw = JsonCodec.string(j['reportedAt']) ?? '';
        final reported = JsonCodec.dateTime(j['reportedAt']);
        final shortId = id.length > 8 ? id.substring(0, 8) : id;
        rows.add(_SeriousRow(
          id,
          JsonCodec.string(j['title']) ??
              JsonCodec.string(j['reference']) ??
              'Untitled incident',
          [
            '#$shortId',
            if (clientName.isNotEmpty) clientName,
            if (residence.isNotEmpty) residence,
            if (reported != null) WebFormat.date(reported),
          ].join(' · '),
          JsonCodec.stringOr(j['severity'], ''),
          JsonCodec.stringOr(j['status'], ''),
          reportedRaw,
        ));
      }
    }
    rows.sort((a, b) => b.sortKey.compareTo(a.sortKey));
    setState(() => _rows = rows);
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.shield_outlined, color: AppColors.urgentAmber),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'High or critical incidents',
                    style: handoverText(context, 17, weight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Text(
              'Every incident reported as high or critical severity, whatever its status. Choose one to open it.',
              style: handoverText(context, 12.5, color: AppColors.textMuted),
            ),
            const SizedBox(height: 14),
            Flexible(
              child: _error != null
                  ? Text(_error!,
                      style: handoverText(context, 13,
                          color: AppColors.criticalRed))
                  : rows == null
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 30),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      : rows.isEmpty
                          ? Text(
                              'No incident has been reported as high or critical.',
                              style: handoverText(context, 13,
                                  color: AppColors.textMuted),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              itemCount: rows.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, i) {
                                final r = rows[i];
                                final critical =
                                    r.severity.toLowerCase() == 'critical';
                                return InkWell(
                                  key: ValueKey('serious-incident-${r.id}'),
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () {
                                    Navigator.of(context).pop();
                                    widget.onOpenIncident(r.id);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: AppColors.cardBorder),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(r.title,
                                            style: handoverText(context, 13.5,
                                                weight: FontWeight.w600)),
                                        const SizedBox(height: 2),
                                        Text(r.detail,
                                            style: handoverText(context, 12,
                                                color: AppColors.textMuted)),
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 6,
                                          children: [
                                            _pill(
                                              r.severity.toUpperCase(),
                                              critical
                                                  ? AppColors.criticalRed
                                                  : AppColors.urgentAmber,
                                            ),
                                            _pill(
                                              WebFormat.humanise(r.status),
                                              AppColors.textSecondary,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryNavy,
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      );
}
