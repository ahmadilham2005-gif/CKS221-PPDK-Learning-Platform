// Integration adapter. Keep the owner's core/sync path free for handoff.
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class ProgressSync extends ChangeNotifier {
  ProgressSync(this.baseUrl, this.userId, this._token);
  final String baseUrl, userId, _token;
  final _client = http.Client();
  late final Future<Database> _db = openDatabase('g9_queue.db',
      version: 1,
      onCreate: (d, _) => d.execute(
          'CREATE TABLE attempts(id TEXT PRIMARY KEY, owner TEXT, payload TEXT, rejected INTEGER DEFAULT 0)'));
  String get _owner => jsonEncode([baseUrl, userId]);
  int pending = 0, rejected = 0, _delay = 2;
  int? confirmed;
  String? problem;
  bool _closed = false, _expired = false, _again = false;
  Timer? _retry;
  Future<void>? _running;

  Future<int?> record(String activityId, int total, int durationMs) async {
    if (_closed) throw StateError('Session closed');
    final id = const Uuid().v4();
    final db = await _db;
    await db.insert('attempts', {
      'id': id,
      'owner': _owner,
      'payload': jsonEncode({
        'attemptId': id,
        'activityId': activityId,
        'correct': total,
        'total': total,
        'durationMs': durationMs
      })
    });
    if (_closed) return null;
    await flush();
    if (_closed ||
        (await db.query('attempts', where: 'id=?', whereArgs: [id])).isNotEmpty) {
      return null;
    }
    return confirmed;
  }

  Future<void> flush() {
    if (_closed) return Future.value();
    _again = true;
    return _running ??= _drain().whenComplete(() {
      _running = null;
      if (_again && !_closed) unawaited(flush());
    });
  }

  Future<void> _drain() async {
    _retry?.cancel();
    do {
      _again = false;
      try {
        final db = await _db;
        final rows = await db.query('attempts',
            where: 'owner=?', whereArgs: [_owner], orderBy: 'rowid');
        if (_closed) return;
        final active = rows.where((r) => r['rejected'] == 0).toList();
        pending = active.length;
        rejected = rows.length - pending;
        if (!_expired) problem = null;
        notifyListeners();
        for (final row in active) {
          if (_closed || _expired) return;
          final res = await _client
              .post(Uri.parse('$baseUrl/progress'),
                  headers: {
                    'Authorization': 'Bearer $_token',
                    'Content-Type': 'application/json'
                  },
                  body: row['payload'] as String)
              .timeout(const Duration(seconds: 6));
          if (_closed) return;
          if (res.statusCode == 401 || res.statusCode == 403) {
            _expired = true;
            problem = 'Sync paused. Sign out and sign in again.';
            notifyListeners();
            return;
          }
          final args = [row['id'], _owner];
          if ([400, 409, 422].contains(res.statusCode)) {
            await db.update('attempts', {'rejected': 1},
                where: 'id=? AND owner=?', whereArgs: args);
            rejected++;
          } else {
            if (res.statusCode != 200) throw const FormatException();
            final body = jsonDecode(res.body);
            final balance = body['totalPoints'];
            if (body['attemptId'] != row['id'] ||
                body['points'] != 10 ||
                balance is! int ||
                balance < 10 ||
                balance % 10 != 0) {
              throw const FormatException();
            }
            await db.delete('attempts',
                where: 'id=? AND owner=?', whereArgs: args);
            if (balance > (confirmed ?? -1)) confirmed = balance;
          }
          if (_closed) return;
          pending--;
          _delay = 2;
          notifyListeners();
        }
      } catch (_) {
        if (_closed) return;
        problem = 'Sync unavailable. Retrying automatically.';
        notifyListeners();
        _retry?.cancel();
        _retry = Timer(Duration(seconds: _delay), flush);
        if (_delay < 32) _delay *= 2;
        return;
      }
    } while (_again && !_closed);
  }

  @override
  void dispose() {
    _closed = true;
    _retry?.cancel();
    _client.close();
    // The shared database belongs to the app. Queued writes must survive logout.
    super.dispose();
  }
}
