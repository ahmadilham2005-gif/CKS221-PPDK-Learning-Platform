import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ppdk_learning/core/sync/progress_sync.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  late Directory dir;
  late String path;
  late ProgressSync sync;
  late List<String> sent;
  late Set<String> server;
  late int status;
  late String mode;
  const base = 'http://127.0.0.1:3000/api';

  Future<void> start(String child) async {
    sync = ProgressSync.configured(base, child, 'demo-$child',
        MockClient((req) async {
      expect(req.url.toString(), '$base/progress');
      expect(req.method, 'POST');
      expect(req.headers['Authorization'], 'Bearer demo-$child');
      final data = jsonDecode(req.body) as Map;
      expect(
          data.keys,
          unorderedEquals(
              ['attemptId', 'activityId', 'correct', 'total', 'durationMs']));
      expect(data['correct'], data['total']);
      final id = data['attemptId'] as String;
      sent.add(id);
      if (mode == 'offline') throw const SocketException('offline');
      if (status != 200) return http.Response('{}', status);
      server.add(id); // Simulated uniqueness only.
      if (mode == 'lost') throw const SocketException('response lost');
      return http.Response(
          jsonEncode({
            'attemptId': mode == 'wrong' ? 'wrong' : id,
            'points': 10,
            'totalPoints': server.length * 10,
          }),
          200);
    }), path: path);
    await sync.flush();
  }

  Future<void> stop() async {
    sync.dispose();
    await sync.closed;
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('ppdk-test');
    path = '${dir.path}/queue.db';
    sent = [];
    server = {};
    status = 200;
    mode = 'online';
    await start('a');
  });
  tearDown(() async {
    await stop();
    await dir.delete(recursive: true);
  });

  test('upgrade imports only this learner and retains the original UUID',
      () async {
    await stop();
    final old =
        await openDatabase('${dir.path}/g9_queue.db', singleInstance: false);
    try {
      await old.execute(
          'CREATE TABLE attempts(id TEXT PRIMARY KEY, owner TEXT, payload TEXT, rejected INTEGER)');
      const id = '11111111-1111-4111-8111-111111111111';
      for (final child in ['a', 'b']) {
        final key = child == 'a' ? id : '22222222-2222-4222-8222-222222222222';
        await old.insert('attempts', {
          'id': key,
          'owner': jsonEncode([base, child]),
          'rejected': 0,
          'payload': jsonEncode({
            'attemptId': key,
            'activityId': 'living',
            'total': 4,
            'correct': 4,
            'durationMs': 88
          })
        });
      }
      mode = 'offline';
      await start('a');
      expect(sync.pending, 1);
      expect(sync.confirmed, isNull);
      expect((await old.query('attempts')).single['owner'],
          jsonEncode([base, 'b']));
      mode = 'online';
      await sync.flush();
      expect(sync.confirmed, 10);
      expect(sync.pending, 0);
      expect(sent.toSet(), {id});
      expect(server, {id});
    } finally {
      await old.close();
    }
  });

  test('official total and invalid completion', () async {
    expect(await sync.record('living', 4, 90), 10);
    await expectLater(sync.record('living', 2, 1), throwsArgumentError);
    expect(sent, hasLength(1));
  });

  test('offline reopening, user separation and lost acknowledgement', () async {
    mode = 'offline';
    expect(await sync.record('numeracy', 2, 500), isNull);
    final id = sent.single;
    await stop();
    mode = 'online';
    await start('b');
    expect(sent, [id]);
    await stop();
    mode = 'lost';
    await start('a');
    expect(server, {id});
    mode = 'online';
    await sync.flush();
    expect(sent, [id, id, id]);
    expect(server, {id});
    await sync.flush();
    expect(sent, hasLength(3));
  });

  for (final code in [401, 403]) {
    test('HTTP $code blocks until next session', () async {
      status = code;
      expect(await sync.record('literacy', 2, 1), isNull);
      status = 200;
      await sync.flush();
      expect(sent, hasLength(1));
      await stop();
      await start('a');
      expect(server, hasLength(1));
    });
  }

  test('rejected row does not block next completion', () async {
    status = 422;
    expect(await sync.record('living', 4, 12), isNull);
    status = 200;
    expect(await sync.record('living', 4, 12), 10);
    expect(sent.toSet(), hasLength(2));
    final db = await openDatabase(path, singleInstance: false);
    try {
      expect((await db.query('attempts')).single['reason'], 'HTTP 422');
    } finally {
      await db.close();
    }
  });

  test('resume, shared flush and malformed acknowledgement', () async {
    status = 503;
    expect(await sync.record('numeracy', 2, 30), isNull);
    status = 200;
    mode = 'wrong';
    sync.didChangeAppLifecycleState(AppLifecycleState.resumed);
    final active = sync.flush();
    expect(identical(active, sync.flush()), isTrue);
    await active;
    mode = 'online';
    await sync.flush();
    expect(sent, hasLength(3));
    expect(sent.toSet(), hasLength(1));
  });

  test('automatic recovery without manual flush', () async {
    mode = 'offline';
    await sync.record('literacy', 2, 12);
    mode = 'online';
    for (var i = 0; i < 60 && server.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    await sync.flush();
    expect(sync.pending, 0);
    expect(sync.confirmed, 10);
    expect(server, hasLength(1));
  });
}
