import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppdk_learning/main.dart';

void main() {
  Future<void> choose(WidgetTester t, String label) async {
    final target = label == 'Home' ? find.byTooltip(label) : find.text(label);
    await t.ensureVisible(target);
    await t.tap(target);
    await t.pumpAndSettle();
  }

  testWidgets('Stars, retry, abandon and complete once', (t) async {
    final calls = <(String, int, int)>[];
    await t.pumpWidget(
        MaterialApp(home: Scaffold(body: Lesson(record: (id, total, ms) async {
      calls.add((id, total, ms));
      return null;
    }))));
    await choose(t, 'Count the stars');
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(2));
    await choose(t, '1');
    expect(find.text('Try again'), findsOneWidget);
    await choose(t, 'Home');
    expect(calls, isEmpty);
    await choose(t, 'Count the stars');
    await choose(t, '2');
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(3));
    await choose(t, '3');
    expect(calls.single.$1, 'numeracy');
    expect(calls.single.$2, 2);
    expect(calls.single.$3, greaterThanOrEqualTo(0));
    expect(find.text('1 queued this session'), findsOneWidget);
  });
  testWidgets('Small screen, large text, mute, failed save', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
                child: Lesson(record: (_, a, b) async => throw Exception())))));
    await t.tap(find.byTooltip('Mute sound'));
    await t.pumpAndSettle();
    expect(find.byTooltip('Turn sound on'), findsOneWidget);
    for (final s in ['Wash your hands', 'Wet hands', 'Soap', 'Rinse', 'Dry']) {
      await choose(t, s);
    }
    expect(find.textContaining('could not be saved'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Home controls meet Android touch size and label guidelines',
      (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: Lesson())));
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
  });
}
