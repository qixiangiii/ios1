import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:my_iphone_app/main.dart';

void main() {
  testWidgets('workflow dashboard renders collection summary', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('接口流程工作台'), findsWidgets);
    expect(find.textContaining('获取手机号'), findsOneWidget);
    expect(find.textContaining('注册提交'), findsOneWidget);
    expect(find.text('Postman 参考'), findsOneWidget);
  });

  testWidgets('local variables update the request preview', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.enterText(find.byKey(const Key('phoneField')), '18812345678');
    await tester.enterText(find.byKey(const Key('codeField')), '654321');
    final registerStep = find.byKey(const Key('step-6'));
    await tester.scrollUntilVisible(
      registerStep,
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(registerStep);
    await tester.pumpAndSettle();

    expect(find.textContaining('"username": "18812345678"'), findsOneWidget);
    expect(find.textContaining('"code": "654321"'), findsOneWidget);
  });
}
