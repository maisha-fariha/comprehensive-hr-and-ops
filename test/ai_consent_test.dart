import 'package:comprehensive_hr_and_ops/core/privacy/ai_consent.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  setUp(AiConsent.reset);

  Future<Future<bool>> ask(WidgetTester tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));
    final answer = AiConsent.ensure();
    await tester.pumpAndSettle();
    return answer;
  }

  testWidgets('Don’t allow answers no and asks again next time', (tester) async {
    final first = await ask(tester);
    expect(find.text('Use AI features?'), findsOneWidget);
    await tester.tap(find.text('Don’t allow'));
    await tester.pumpAndSettle();
    expect(await first, isFalse);

    final second = await ask(tester);
    expect(find.text('Use AI features?'), findsOneWidget);
    await tester.tap(find.text('Don’t allow'));
    await tester.pumpAndSettle();
    expect(await second, isFalse);
  });

  testWidgets('Allow is remembered', (tester) async {
    final first = await ask(tester);
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(await first, isTrue);

    final second = await ask(tester);
    expect(find.text('Use AI features?'), findsNothing);
    expect(await second, isTrue);
  });
}
