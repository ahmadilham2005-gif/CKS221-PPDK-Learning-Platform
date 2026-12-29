import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ppdk_learning/main.dart';

void main() {
  testWidgets('retry then earn once', (t) async {
    await t.pumpWidget(const MaterialApp(home: Lesson()));
    for (final s in ['Letter match', 'B', 'A', 'B']) {
      await t.tap(find.text(s));
      await t.pumpAndSettle();
    }
    expect(find.text('You earned 10 points!'), findsOneWidget);
  });
}
