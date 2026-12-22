import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/errors/app_snackbar.dart';
import '../../../../../core/network/api_endpoints.dart';
import '../../../../../core/network/app_api_client.dart';
import '../../../../../core/network/json_codec.dart';
import '../../../../../core/widgets/app_bottom_sheet.dart';
import '../../../handovers/presentation/widgets/handover_common.dart';

/// Web `INCIDENT_EMAIL_MAX_RECIPIENTS`.
const int incidentEmailMaxRecipients = 5;

final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// Web chip input: split on spaces, commas or semicolons, lower-case, and
/// drop anything already added (so `a@x.com, A@X.COM` is one chip).
List<String> addIncidentEmailRecipients(List<String> current, String raw) {
  final out = [...current];
  for (final part in raw.split(RegExp(r'[\s,;]+'))) {
    final email = part.trim().toLowerCase();
    if (email.isEmpty || out.contains(email)) continue;
    if (out.length >= incidentEmailMaxRecipients) break;
    out.add(email);
  }
  return out;
}

/// Web "Email report" — `POST /incidents/:id/email` `{to, message?}`.
/// Returns true when the server sent it (the incident timeline then shows
/// who received it).
Future<bool> showIncidentEmailReportSheet(
  BuildContext context, {
  required String incidentId,
  String? reference,
}) async {
  final sent = await showAppBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (_) => _EmailReportSheet(
      incidentId: incidentId,
      reference: reference,
    ),
  );
  return sent == true;
}

class _EmailReportSheet extends StatefulWidget {
  final String incidentId;
  final String? reference;

  const _EmailReportSheet({required this.incidentId, this.reference});

  @override
  State<_EmailReportSheet> createState() => _EmailReportSheetState();
}

class _EmailReportSheetState extends State<_EmailReportSheet> {
  final _input = TextEditingController();
  final _message = TextEditingController();
  List<String> _to = const [];
  String? _toError;
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    _message.dispose();
    super.dispose();
  }

  String get _fileName {
    final ref = widget.reference?.trim();
    final base = (ref == null || ref.isEmpty)
        ? 'incident-${widget.incidentId}'
        : ref;
    return '${base.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '-')}.pdf';
  }

  void _commit([String? raw]) {
    final text = raw ?? _input.text;
    if (text.trim().isEmpty) return;
    setState(() {
      _to = addIncidentEmailRecipients(_to, text);
      _toError = null;
      _input.clear();
    });
  }

  Future<void> _send() async {
    _commit();
    if (_to.isEmpty) {
      setState(() => _toError = 'Add at least one email address');
      return;
    }
    final bad = _to.where((e) => !_emailPattern.hasMatch(e)).toList();
    if (bad.isNotEmpty) {
      setState(() => _toError = bad.length == 1
          ? '"${bad.first}" isn\'t a valid email address'
          : '${bad.length} addresses aren\'t valid — fix or remove them');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
      _toError = null;
    });
    final message = _message.text.trim();
    final result = await GetIt.instance<AppApiClient>().post(
      '${ApiEndpoints.incidentById(widget.incidentId)}/email',
      data: {'to': _to, if (message.isNotEmpty) 'message': message},
      allowQueue: false,
    );
    if (!mounted) return;
    result.when(
      success: (body) {
        final map = JsonCodec.unwrapMap(body);
        final sent = [for (final e in JsonCodec.listAt(map, 'sent')) '$e'];
        final failed = [for (final e in JsonCodec.listAt(map, 'failed')) '$e'];
        if (failed.isNotEmpty) {
          AppSnackbar.show(
            'Report partly sent',
            'Sent to ${sent.join(', ')}. Couldn\'t reach ${failed.join(', ')} — check the address and try again.',
            force: true,
          );
        } else {
          AppSnackbar.show(
            sent.length == 1
                ? 'Report emailed to ${sent.first}'
                : 'Report emailed to ${sent.length} people',
            '',
            force: true,
          );
        }
        Navigator.of(context).pop(true);
      },
      failure: (error) => setState(() {
        _sending = false;
        _error = error.message;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final full = _to.length >= incidentEmailMaxRecipients;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.mail_outline_rounded,
                    color: AppColors.secondaryTeal),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Email incident report',
                    style: handoverText(context, 17, weight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  onPressed:
                      _sending ? null : () => Navigator.of(context).pop(false),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Text(
              (widget.reference?.trim().isNotEmpty ?? false)
                  ? '${widget.reference!.trim()} · sent with the full report attached'
                  : 'Sent with the full report attached',
              style: handoverText(context, 12.5, color: AppColors.textMuted),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: handoverText(context, 13, color: AppColors.criticalRed),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Text('To *',
                    style: handoverText(context, 13, weight: FontWeight.w600)),
                const Spacer(),
                Text(
                  '${_to.length} of $incidentEmailMaxRecipients',
                  style: handoverText(context, 11.5, color: AppColors.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _toError != null
                      ? AppColors.criticalRed
                      : AppColors.searchBorder,
                ),
              ),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final email in _to)
                    InputChip(
                      key: ValueKey('incident-email-chip-$email'),
                      label: Text(email),
                      backgroundColor: _emailPattern.hasMatch(email)
                          ? AppColors.filterButtonBackground
                          : AppColors.criticalBackgroundSoft,
                      onDeleted: _sending
                          ? null
                          : () => setState(
                                () => _to = [
                                  for (final e in _to)
                                    if (e != email) e,
                                ],
                              ),
                    ),
                  if (!full)
                    SizedBox(
                      width: 220,
                      child: TextField(
                        key: const ValueKey('incident-email-input'),
                        controller: _input,
                        enabled: !_sending,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: 'name@example.com',
                        ),
                        onChanged: (v) {
                          if (RegExp(r'[\s,;]').hasMatch(v)) {
                            _commit(v);
                          } else {
                            setState(() {});
                          }
                        },
                        onSubmitted: (v) => _commit(v),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _toError ??
                  "Each person gets their own email, so recipients don't see each other.",
              style: handoverText(
                context,
                11.5,
                color: _toError != null
                    ? AppColors.criticalRed
                    : AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            Text('Message',
                style: handoverText(context, 13, weight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(
              key: const ValueKey('incident-email-message'),
              controller: _message,
              enabled: !_sending,
              maxLines: 4,
              maxLength: 2000,
              decoration: InputDecoration(
                hintText: 'Add a note for the recipients (optional)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.criticalBackgroundSoft,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.description_outlined,
                        color: AppColors.criticalRed),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: handoverText(context, 13.5,
                              weight: FontWeight.w600),
                        ),
                        Text(
                          'Full report: details, people, investigation, evidence and timeline',
                          style: handoverText(context, 12,
                              color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('PDF',
                      style: handoverText(context, 11,
                          weight: FontWeight.w600,
                          color: AppColors.textMuted)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.filterButtonBackground,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                "This report is confidential. The email shows only its reference — not who it is about. Replies come to you, and who it was sent to is recorded on the incident's timeline.",
                style: handoverText(context, 12, color: AppColors.textMuted),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const ValueKey('incident-email-send'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryNavy,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed:
                  _sending || (_to.isEmpty && _input.text.trim().isEmpty)
                      ? null
                      : _send,
              icon: _sending
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 16),
              label: Text(
                _sending
                    ? 'Sending…'
                    : _to.length > 1
                        ? 'Send to ${_to.length} people'
                        : 'Send report',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
