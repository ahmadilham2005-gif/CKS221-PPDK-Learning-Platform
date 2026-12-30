import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppdk_learning/main.dart';

void main() {
  Future<void> tap(WidgetTester t, String label) async {
    final f = find.text(label);
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Future<void> enter(WidgetTester t, String name) async {
    await tap(t, name);
    await t.enterText(find.byType(TextField).last, '4321');
    await tap(t, 'Sign in');
  }

  testWidgets('Rejected login clears PIN and allows retry without staff access',
      (t) async {
    var tries = 0;
    await t
        .pumpWidget(MaterialApp(home: SessionGate(authenticate: (u, p) async {
      if (++tries == 1) {
        throw const FormatException('Check your sign-in details.');
      }
      return (userId: '1', role: 'teacher', token: 'test');
    })));
    await enter(t, 'Sun');
    expect(find.text('Check your sign-in details.'), findsOneWidget);
    expect(t.widget<TextField>(find.byType(TextField).last).controller!.text,
        isEmpty);
    await enter(t, 'Sun');
    expect(find.text('Choose the correct sign-in type.'), findsOneWidget);
    expect(find.text('Sign out'), findsNothing);
  });
  testWidgets('Display choices preserve lesson but sessions never share points',
      (t) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
        home: SessionGate(
            authenticate: (u, p) async =>
                (userId: u, role: 'child', token: 'test'))));
    await enter(t, 'Sun');
    await tap(t, 'Count the stars');
    await tap(t, '2');
    await t.tap(find.byTooltip('Display settings'));
    await t.pumpAndSettle();
    for (final v in ['Large text', 'High contrast', 'Reduce motion']) {
      await tap(t, v);
    }
    await t.tap(find.byTooltip('Close display settings'));
    await t.pumpAndSettle();
    final data = MediaQuery.of(t.element(find.text('Step 2 of 2')));
    expect(data.highContrast, isTrue);
    expect(data.disableAnimations, isTrue);
    expect(data.textScaler.scale(20), 25);
    await tap(t, '3');
    expect(find.text('Session: 10 points'), findsOneWidget);
    await tap(t, 'Sign out');
    await enter(t, 'Moon');
    expect(find.text('Session: 0 points'), findsOneWidget);
    expect(find.text('You earned 10 points!'), findsNothing);
  });
}
