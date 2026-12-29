import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:ppdk_learning/core/auth/api.dart';
import 'package:ppdk_learning/main.dart';

void main() {
  test('POST login uses contract', () async {
    final s = await login('sam', '1234', client: MockClient((r) async {
      expect(r.url.path, '/api/login');
      expect(r.method, 'POST');
      expect(r.body, '{"username":"sam","password":"1234"}');
      return Response('{"token":"abc","userId":"42","role":"child"}', 200);
    }));
    expect(s.userId, '42');
  });
  for (final r in [
    Response('', 401),
    Response('{"token":"abc","userId":"42","role":"other"}', 200),
    Response('{}', 200)
  ]) {
    test('reject ${r.statusCode} ${r.body}', () async {
      await expectLater(login('a', 'b', client: MockClient((_) async => r)),
          throwsFormatException);
    });
  }
  for (final role in ['child', 'teacher', 'admin']) {
    testWidgets('$role sign-in and logout', (t) async {
      await t.pumpWidget(MaterialApp(
          home: SessionGate(
              authenticate: (u, p) async =>
                  (token: 'a', userId: '1', role: role))));
      Future<void> tap(String s) async {
        await t.ensureVisible(find.text(s));
        await t.tap(find.text(s));
        await t.pumpAndSettle();
      }

      if (role == 'child') {
        await tap('Sun');
      } else {
        await tap('Staff sign-in');
        await t.enterText(find.byType(TextField).first, 'teacher');
      }
      await t.enterText(find.byType(TextField).last, '1234');
      await tap('Sign in');
      expect(find.text('Choose an activity'),
          role == 'child' ? findsOneWidget : findsNothing);
      await tap('Sign out');
      expect(find.text('Sign in'), findsOneWidget);
    });
  }
}
