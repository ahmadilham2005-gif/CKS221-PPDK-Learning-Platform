import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppdk_learning/main.dart';

Future<void> exerciseTablet(WidgetTester t,
    {bool rotate = false, bool audio = false}) async {
  await t.pumpWidget(MaterialApp(
      home: SessionGate(
          audio: audio,
          authenticate: (u, p) async =>
              (token: 'test', userId: '1', role: 'child'))));
  await t.pumpAndSettle();
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  debugPrint('Tablet test logical size: $size');
  expect(find.byKey(const Key('wideLogin')), findsOneWidget);
  expect(t.getCenter(find.text('Sun')).dx,
      lessThan(t.getCenter(find.text('Sign in')).dx));
  Future<void> tap(String name) async {
    final f = find.text(name);
    expect(f.hitTestable(), findsOneWidget, reason: name);
    await t.tap(f);
    await t.pumpAndSettle();
  }

  await tap('Sun');
  await t.enterText(find.byType(TextField).last, '1234');
  await t.tap(find.text('Sign in'));
  await t.pumpAndSettle();
  final positions = ['Letter match', 'Count the stars', 'Wash your hands']
      .map((s) => t.getTopLeft(find.widgetWithText(FilledButton, s)).dy);
  expect(positions.toSet().length, 1);
  await tap('Count the stars');
  // Native audio preparation can outlast the last scheduled Flutter frame.
  for (var i = 0; i < 150 && find.text('2').evaluate().isEmpty; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  await tap('2');
  if (rotate) {
    t.view.physicalSize = const Size(800, 1280);
    await t.pumpAndSettle();
    expect(find.text('Step 2 of 2'), findsOneWidget);
  }
  await tap('3');
  expect(find.text('You earned 10 points!'), findsOneWidget);
  await tap('Sign out');
  expect(find.text('Sign in'), findsOneWidget);
}

void main() {
  for (final width in [1024, 1280, 1920]) {
    testWidgets('Landscape $width and portrait preserve lesson', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(width.toDouble(), width == 1024 ? 600 : 800);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await exerciseTablet(t, rotate: true);
    });
  }
}
