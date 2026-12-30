import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ppdk_learning/features/teacher/report_data.dart';
import 'package:ppdk_learning/features/teacher/reports.dart';

const base = 'http://127.0.0.1:3000/api';
const row = {
  'name': 'Sun',
  'userId': 'child1',
  'activityId': 'literacy',
  'attempts': 3,
  'points': 30,
  'durationMs': 15000,
};
http.Response sample([String name = 'Sun']) => http.Response(
  jsonEncode({
    'rows': [
      {...row, 'name': name},
    ],
  }),
  200,
);

Widget page(String session, {double scale = 1}) => MaterialApp(
  home: Scaffold(
    body: MediaQuery(
      data: MediaQueryData(
        textScaler: TextScaler.linear(scale),
        disableAnimations: true,
      ),
      child: ReportsPage(baseUrl: base, token: session),
    ),
  ),
);

void main() {
  final fixture = ClassReport.parse({
    'rows': [
      row,
      {
        ...row,
        'activityId': 'living',
        'attempts': 1,
        'points': 10,
        'durationMs': 3001,
      },
      {
        ...row,
        'activityId': 'numeracy',
        'attempts': 2,
        'points': 20,
        'durationMs': 9123,
      },
      {...row, 'userId': 'child2'},
    ],
  });
  test('T01 valid authenticated report', () async {
    final session = UniqueKey().toString();
    final data = await ReportService(
      MockClient((req) async {
        expect(req.url.toString(), '$base/teacher/reports');
        expect(req.method, 'GET');
        expect(req.headers['Authorization'], 'Bearer $session');
        return sample();
      }),
    ).load(base, session);
    expect(data.learners.single.name, 'Sun');
  });
  test('T02 learner aggregation', () {
    final t = fixture.learners.first.total;
    expect([t.attempts, t.points, t.ms], [6, 60, 27124]);
  });
  test('T03 confirmed points', () => expect(fixture.total.points, 90));
  test('T04 attempts', () => expect(fixture.total.attempts, 9));
  test('T05 cumulative duration', () => expect(fixture.total.ms, 42124));
  test('T06 activity breakdown', () {
    expect(
      activities.keys.map((id) => fixture.learners.first.activity(id)?.points),
      [30, 20, 10],
    );
  });
  test('T07 identical names remain separate', () {
    expect(fixture.learners.map((l) => l.total.points), [60, 30]);
  });

  Future<void> scenario(
    WidgetTester t,
    List<http.Response> replies,
    Future<void> Function() verify,
  ) async {
    await http.runWithClient(() async {
      await t.pumpWidget(page(UniqueKey().toString()));
      await t.pumpAndSettle();
      await verify();
      expect(replies, isEmpty);
    }, () => MockClient((_) async => replies.removeAt(0)));
  }

  testWidgets('T08 empty report', (t) async {
    await scenario(t, [http.Response('{"rows":[]}', 200)], () async {
      expect(find.textContaining('No completed'), findsOneWidget);
      expect(find.text('Confirmed points'), findsNothing);
    });
  });
  testWidgets('T14 manual refresh replaces snapshot', (t) async {
    await scenario(t, [sample(), http.Response('{"rows":[]}', 200)], () async {
      expect(find.text('Sun'), findsOneWidget);
      await t.tap(find.text('Refresh'));
      await t.pumpAndSettle();
      expect(find.text('Sun'), findsNothing);
      expect(find.textContaining('No completed'), findsOneWidget);
    });
  });
  testWidgets('T15 retry after service recovery', (t) async {
    await scenario(t, [http.Response('', 503), sample()], () async {
      expect(find.text(ReportError.unavailable.message), findsOneWidget);
      await t.tap(find.text('Retry'));
      await t.pumpAndSettle();
      expect(find.text('Sun'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });
  });
  testWidgets('T19 logout then another teacher', (t) async {
    await scenario(t, [sample(), sample('Moon')], () async {
      expect(find.text('Sun'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      expect(find.text('Sun'), findsNothing);
      await t.pumpWidget(page(UniqueKey().toString()));
      await t.pumpAndSettle();
      expect(find.text('Moon'), findsOneWidget);
      expect(find.text('Sun'), findsNothing);
    });
  });
  testWidgets('T20 refresh before and after sync with repeat read', (t) async {
    final updated = http.Response(
      jsonEncode({
        'rows': [
          {...row, 'attempts': 4, 'points': 40, 'durationMs': 17000},
        ],
      }),
      200,
    );
    await scenario(t, [sample(), sample(), updated, updated], () async {
      for (final value in ['30', '40', '40']) {
        await t.tap(find.text('Refresh'));
        await t.pumpAndSettle();
        expect(find.text(value), findsOneWidget);
      }
      expect(find.textContaining('4 attempts'), findsOneWidget);
      expect(find.text('17 s'), findsOneWidget);
    });
  });

  test('uses IDs and sums each aggregate once including milliseconds', () {
    final data = ClassReport.parse({
      'rows': [
        row,
        {...row, 'activityId': 'living', 'durationMs': 3600001},
        {...row, 'userId': 'child2'},
      ],
    });
    expect(data.learners.length, 2);
    expect(data.learners.first.total.time, '1 h 0 min 15.001 s');
    expect(data.learners.first.total.points, 60);
    expect(data.learners.first.activity('numeracy'), isNull);
    expect(
      data.csv,
      'learners,attempts,confirmedPoints,durationMs\r\n2,9,90,3630001\r\n',
    );
  });

  test('rejects partial, inconsistent and duplicate aggregates', () {
    for (final bad in [
      null,
      row,
      {...row, 'points': -1},
      {...row, 'attempts': '3'},
      {...row, 'userId': ''},
      {...row, 'activityId': 'unknown'},
      {...row, 'activityId': 'living', 'name': 'Other'},
    ]) {
      expect(
        () => ClassReport.parse({
          'rows': [row, bad],
        }),
        throwsFormatException,
      );
    }
  });

  for (final status in {
    401: ReportError.expired,
    403: ReportError.forbidden,
    503: ReportError.unavailable,
    200: ReportError.invalid,
  }.entries) {
    test(
      '${const {401: 'T11', 403: 'T12', 503: 'T13', 200: 'T09'}[status.key]} handles ${status.key} without showing raw content',
      () async {
        final session = UniqueKey().toString();
        final api = ReportService(
          MockClient((request) async {
            expect(request.url.toString(), '$base/teacher/reports');
            expect(request.method, 'GET');
            expect(request.headers['Authorization'], 'Bearer $session');
            return http.Response('{', status.key);
          }),
        );
        await expectLater(api.load(base, session), throwsA(status.value));
      },
    );
  }

  testWidgets(
    'T17 tablet landscape retry, empty, refresh, breakdown and invalidation',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final session = UniqueKey().toString();
      final replies = [
        http.Response('', 503),
        http.Response('{"rows":[]}', 200),
        sample(),
        http.Response('', 401),
      ];
      await http.runWithClient(() async {
        await tester.pumpWidget(page(session));
        await tester.pumpAndSettle();
        for (final action in ['Retry', 'Refresh']) {
          await tester.tap(find.text(action));
          await tester.pumpAndSettle();
          if (action == 'Retry') {
            expect(find.textContaining('No completed'), findsOneWidget);
          }
        }
        await tester.tap(find.text('Sun'));
        await tester.pumpAndSettle();
        for (final label in activities.values) {
          expect(find.text(label), findsOneWidget);
        }
        await tester.tap(find.text('Refresh'));
        await tester.pumpAndSettle();
        expect(find.text('Sun'), findsNothing);
        expect(find.text(ReportError.expired.message), findsOneWidget);
        expect(find.text('Refresh'), findsNothing);
      }, () => MockClient((_) async => replies.removeAt(0)));
    },
  );

  testWidgets('T16 old response cannot replace new account or survive logout', (
    tester,
  ) async {
    final late = Completer<http.Response>();
    var count = 0;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(page(UniqueKey().toString()));
        await tester.pumpWidget(page(UniqueKey().toString()));
        await tester.pumpAndSettle();
        late.complete(sample());
        await tester.pumpAndSettle();
        expect(find.text('Moon'), findsOneWidget);
        expect(find.text('Sun'), findsNothing);
        await tester.pumpWidget(const SizedBox());
        expect(find.text('Moon'), findsNothing);
      },
      () => MockClient(
        (_) async => count++ == 0 ? await late.future : sample('Moon'),
      ),
    );
  });

  testWidgets('T10 timeout clears loading on small portrait with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await http.runWithClient(() async {
      await tester.pumpWidget(page(UniqueKey().toString(), scale: 2));
      expect(find.text('Loading report…'), findsOneWidget);
      await tester.pump(const Duration(seconds: 9));
      await tester.pump();
      expect(find.text(ReportError.timeout.message), findsOneWidget);
    }, () => MockClient((_) => Completer<http.Response>().future));
  });
  testWidgets('T18 portrait details with large text and expiry while open', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 30;
    final payload = base64Url.encode(utf8.encode(jsonEncode({'exp': exp})));
    final marker = UniqueKey().toString();
    await http.runWithClient(() async {
      await t.pumpWidget(page('$marker.$payload.$marker', scale: 2));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Sun'), 220);
      await t.tap(find.text('Sun'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Daily Living Skills'), 220);
      expect(t.takeException(), isNull);
      await t.pump(const Duration(seconds: 31));
      await t.pumpAndSettle();
      expect(find.text('Sun'), findsNothing);
      expect(find.text(ReportError.expired.message), findsOneWidget);
    }, () => MockClient((_) async => sample()));
  });
}
