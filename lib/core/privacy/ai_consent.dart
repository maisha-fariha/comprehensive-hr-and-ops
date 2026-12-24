import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../roles/user_session.dart';
import '../widgets/app_bottom_sheet.dart';

/// Permission to send data to the outside AI provider behind `/ai/*`
/// (App Store guideline 5.1.2(i)).
///
/// "Allow" is remembered per user until the app is closed. "Don't allow" is
/// not remembered, so the next use of an AI feature asks again.
abstract final class AiConsent {
  static final Set<String> _granted = {};
  static Future<bool>? _asking;

  static final Uri _privacyPolicy = Uri.parse(
    'https://caresgrid-653d1.web.app/privacy-policy',
  );

  static Future<bool> ensure() {
    final user = Get.isRegistered<UserSession>()
        ? Get.find<UserSession>().userIdListenable.value ?? ''
        : '';
    if (_granted.contains(user)) return Future.value(true);
    return _asking ??= _ask(user).whenComplete(() => _asking = null);
  }

  static Future<bool> _ask(String user) async {
    final allowed = await showAppPopupWidget<bool>(
      Builder(
        builder: (context) => AppSheetDialog(
          title: const Text('Use AI features?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'To create this result, the information needed for your '
                'request is sent to Anthropic, an outside AI company (Claude). '
                'It can include resident and staff names, care notes, '
                'medication records and incident details.\n\n'
                'Nothing is sent from this screen unless you allow it.',
              ),
              TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => launchUrl(
                  _privacyPolicy,
                  mode: LaunchMode.externalApplication,
                ),
                child: const Text('Privacy Policy'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Don’t allow'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Allow'),
            ),
          ],
        ),
      ),
    );
    if (allowed != true) return false;
    _granted.add(user);
    return true;
  }

  @visibleForTesting
  static void reset() {
    _granted.clear();
    _asking = null;
  }
}
