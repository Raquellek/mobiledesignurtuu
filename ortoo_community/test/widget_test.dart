import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ortoo_community/main.dart';

void main() {
  testWidgets('Changes theme and returns to settings', (tester) async {
    await tester.pumpWidget(const OrtooApp());
    await tester.tap(find.text('Миний булан'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Тохиргоо'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Харагдац'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Цагаан + хөх'));
    await tester.pumpAndSettle();
    expect(find.text('✓ Сонгосон'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('Өнгөний горим'))).brightness,
      Brightness.light,
    );
    await tester.tap(find.text('Дуусгах'));
    await tester.pumpAndSettle();
    expect(find.text('Тохиргоо'), findsOneWidget);
    expect(find.text('Цагаан + хөх'), findsOneWidget);
  });

  testWidgets('Discovers a community and sends a local channel message', (
    tester,
  ) async {
    await tester.pumpWidget(const OrtooApp());
    await tester.tap(find.byTooltip('Өртөө хайх'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ном');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Номын булан'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Өртөөнд нэгдэх'));
    await tester.tap(find.text('Өртөөнд нэгдэх'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ерөнхий'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Сайн байна уу!');
    await tester.tap(find.byTooltip('Илгээх'));
    await tester.pumpAndSettle();
    expect(find.text('Сайн байна уу!'), findsOneWidget);
  });
}
