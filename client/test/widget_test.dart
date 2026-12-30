import 'package:ppdk_learning/shared/learning_theme.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ppdk_learning/features/teacher/reports.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ppdk_learning/main.dart';

void main() {
  testWidgets('Tablet profiles retain labels when contrast changes', (t) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
        theme: learningTheme(), home: const SessionGate()));
    expect(find.byType(ProfilePicture), findsNWidgets(2));
    await t.tap(find.byTooltip('Display settings'));
    await t.pumpAndSettle();
    await t.tap(find.text('High contrast'));
    await t.pumpAndSettle();
    expect(find.byType(ProfilePicture), findsNothing);
    expect(find.text('Sun'), findsOneWidget);
    expect(find.text('Moon'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('retry then earn once', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: Lesson())));
    for (final s in ['Letter match', 'B', 'A', 'B']) {
      await t.ensureVisible(find.text(s));
      await t.tap(find.text(s));
      await t.pumpAndSettle();
    }
    expect(find.text('You earned 10 points!'), findsOneWidget);
  });
  Future<void> tap(WidgetTester t, String label) async {
    final target = find.text(label);
    await t.ensureVisible(target);
    await t.tap(target);
    await t.pumpAndSettle();
  }

  testWidgets('Slow saves never block play or roll back a confirmed total',
      (t) async {
    final saves = <Completer<int?>>[];
    await t.pumpWidget(
        MaterialApp(home: Scaffold(body: Lesson(record: (id, total, ms) {
      final save = Completer<int?>();
      saves.add(save);
      return save.future;
    }))));
    for (var i = 0; i < 2; i++) {
      for (final label in ['Count the stars', '2', '3']) {
        await tap(t, label);
      }
      expect(find.text('You earned 10 points!'), findsOneWidget);
    }
    expect(saves, hasLength(2));
    expect(find.text('Saving progress...'), findsOneWidget);
    expect(find.textContaining('Confirmed total'), findsNothing);
    saves.last.complete(70);
    await t.pumpAndSettle();
    expect(find.text('Confirmed total: 70 points'), findsOneWidget);
    saves.first.complete(60);
    await t.pumpAndSettle();
    expect(find.text('Session: 20 points'), findsOneWidget);
    expect(find.text('Confirmed total: 70 points'), findsOneWidget);
    expect(find.text('Saving progress...'), findsNothing);
  });

  testWidgets('Staff login rejects child role and clears credentials on logout',
      (t) async {
    var calls = 0;
    await t.pumpWidget(MaterialApp(
        home: SessionGate(
            authenticate: (u, p) async => (
                  userId: u,
                  role: ++calls == 1 ? 'child' : 'teacher',
                  token: 'test'
                ))));
    await tap(t, 'Sign in');
    expect(
        find.text('Choose a picture or enter your username.'), findsOneWidget);
    await tap(t, 'Sun');
    await tap(t, 'Sign in');
    expect(find.text('Enter your PIN.'), findsOneWidget);
    expect(calls, 0);
    await tap(t, 'Staff sign-in');
    final fields = find.byType(TextField);
    await t.enterText(fields.first, 'demo');
    await tap(t, 'Sign in');
    expect(find.text('Enter your password.'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await t.enterText(fields.last, 'test');
      await tap(t, 'Sign in');
      if (i == 0) {
        expect(find.text('Choose the correct sign-in type.'), findsOneWidget);
        expect(find.text('Sign out'), findsNothing);
      }
    }
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Choose an activity'), findsNothing);
    await tap(t, 'Sign out');
    expect(fields, findsNWidgets(2));
    for (final field in t.widgetList<TextField>(fields)) {
      expect(field.controller!.text, isEmpty);
    }
  });
  testWidgets(
      'Only a connected teacher opens the new report and logout removes it',
      (t) async {
    var requests = 0;
    await http.runWithClient(() async {
      await t.pumpWidget(MaterialApp(
          home: SessionGate(
        connected: true,
        authenticate: (u, p) async => (userId: u, role: u, token: 'test-$u'),
      )));
      for (final role in ['teacher', 'admin']) {
        await tap(t, 'Staff sign-in');
        final fields = find.byType(TextField);
        await t.enterText(fields.first, role);
        await t.enterText(fields.last, 'fixture');
        await tap(t, 'Sign in');
        expect(find.byType(ReportsPage),
            role == 'teacher' ? findsOneWidget : findsNothing);
        expect(requests, 1);
        await tap(t, 'Sign out');
        expect(find.byType(ReportsPage), findsNothing);
      }
    },
        () => MockClient((req) async {
              requests++;
              expect(req.url.path, '/api/teacher/reports');
              expect(req.headers['Authorization'], 'Bearer test-teacher');
              return http.Response('{"rows":[]}', 200);
            }));
  });
}
