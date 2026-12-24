import 'package:comprehensive_hr_and_ops/core/roles/permission_gate.dart';
import 'package:comprehensive_hr_and_ops/core/roles/user_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  tearDown(Get.reset);

  Widget gate() => MaterialApp(
        home: PermissionGate(
          anyOf: const [],
          title: 'Open page',
          builder: () => const Text('page body'),
        ),
      );

  testWidgets('a page that needs no permission opens', (tester) async {
    Get.put(UserSession());
    await tester.pumpWidget(gate());

    expect(tester.takeException(), isNull);
    expect(find.text('page body'), findsOneWidget);
  });

  testWidgets('it also opens before a session exists', (tester) async {
    await tester.pumpWidget(gate());

    expect(tester.takeException(), isNull);
    expect(find.text('page body'), findsOneWidget);
  });
}
