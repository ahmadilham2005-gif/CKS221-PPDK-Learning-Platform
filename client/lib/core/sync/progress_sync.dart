import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../local_storage/attempt_queue.dart';

class ProgressSync extends ChangeNotifier with WidgetsBindingObserver {
  ProgressSync(String baseUrl, String userId, String token)
      : this.configured(baseUrl, userId, token, http.Client());

  @visibleForTesting
  ProgressSync.configured(
      String baseUrl, String userId, this._token, this._client,
      {String? path})
      : _url =
            Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/progress'),
        _queue = AttemptQueue(userId,
            path: path, legacyOwner: jsonEncode([baseUrl, userId])) {
    if (userId.trim().isEmpty ||
        _token.trim().isEmpty ||
        _url.host.isEmpty ||
        _url.userInfo.isNotEmpty ||
        !(_url.scheme == 'https' ||
            (_url.scheme == 'http' &&
                const ['10.0.2.2', '127.0.0.1', 'localhost']
                    .contains(_url.host)))) {
      _client.close();
      throw ArgumentError('Invalid progress session or insecure endpoint');
    }
    WidgetsBinding.instance.addObserver(this);
    _wake();
  }

  final Uri _url;
  final String _token;
  final http.Client _client;
  final AttemptQueue _queue;
  final _waiting = <String, int?>{};
  static const _rounds = {'literacy': 2, 'numeracy': 2, 'living': 4};
  static final _uuid = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
  Timer? _timer;
  Future<void>? _active;
  bool _disposed = false, _blocked = false, _again = false;
  int _delay = 1, _writes = 0;
  final _closed = Completer<void>();
  @visibleForTesting
  Future<void> get closed => _closed.future;

  int pending = 0, rejected = 0;
  int? confirmed;
  String? problem;
  Future<void> _refresh() async {
    final counts = await _queue.counts();
    if (_disposed) return;
    pending = counts.$1;
    rejected = counts.$2;
    notifyListeners();
  }

  bool get _stopped => _disposed || _blocked;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _wake();
  }

  void _wake() {
    unawaited(flush().catchError((Object _) {
      debugPrint('Progress queue unavailable. Retry scheduled.');
    }));
  }

  Future<int?> record(String activityId, int total, int durationMs) async {
    if (_disposed) throw StateError('Session closed');
    if (_rounds[activityId] != total || durationMs < 0) {
      throw ArgumentError('Invalid completion');
    }
    final id = const Uuid().v4();
    _waiting[id] = null;
    try {
      _writes++;
      try {
        // Propagate failed writes. Never claim an unsaved attempt is pending.
        await _queue.save(id, activityId, total, durationMs);
        if (!_disposed) await _refresh();
      } finally {
        _writes--;
        _maybeClose();
      }
      if (_timer == null) await flush();
      return _waiting[id];
    } finally {
      _waiting.remove(id);
    }
  }

  Future<void> flush() {
    if (_stopped) return Future.value();
    final running = _active;
    if (running != null) {
      _again = true;
      return running;
    }
    _timer?.cancel();
    _timer = null;
    return _active = _run();
  }

  Future<void> _run() async {
    try {
      do {
        _again = false;
        while (!_stopped) {
          await _refresh();
          final row = await _queue.first();
          if (_stopped || row == null) break;
          final id = row['attemptId'] as String;
          final duration = row['durationMs'];
          if (!_uuid.hasMatch(id) ||
              row['total'] is! int ||
              _rounds[row['activityId']] != row['total'] ||
              row['correct'] != row['total'] ||
              duration is! int ||
              duration < 0) {
            await _queue.quarantine(id, 'invalid local data');
            continue;
          }
          if (!await _send(id, row)) {
            if (!_disposed) {
              problem = _blocked
                  ? 'Sync paused. Sign out and sign in again.'
                  : 'Sync unavailable. Retrying automatically.';
              notifyListeners();
            }
            _retry();
            return;
          }
          problem = null;
          _delay = 1;
        }
      } while (_again && !_stopped);
    } catch (_) {
      if (!_disposed) {
        problem = 'Progress queue unavailable. Retrying.';
        notifyListeners();
      }
      _retry();
      rethrow;
    } finally {
      _active = null;
      _maybeClose();
    }
  }

  Future<bool> _send(String id, Map<String, Object?> row) async {
    late http.Response response;
    try {
      final request = http.Request('POST', _url)
        ..followRedirects = false
        ..headers.addAll({
          'Authorization': 'Bearer $_token',
          'Content-Type': 'application/json'
        })
        ..body = jsonEncode(row);
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 10));
    } on Exception {
      return false;
    }
    if (_disposed) return false;
    final status = response.statusCode;
    if (status == 401 || status == 403) {
      _blocked = true;
      return false;
    }
    if (const [400, 409, 422].contains(status)) {
      await _queue.quarantine(id, 'HTTP $status');
      return true;
    }
    if (status != 200) return false;
    dynamic body;
    try {
      body = jsonDecode(response.body);
    } on FormatException {
      return false;
    }
    if (body is! Map || body['attemptId'] != id || body['points'] != 10) {
      return false;
    }
    final total = body['totalPoints'];
    if (total is! int || total < 10 || total % 10 != 0) return false;
    await _queue.acknowledge(id);
    if (!_disposed && total > (confirmed ?? -1)) confirmed = total;
    if (_waiting.containsKey(id)) _waiting[id] = total;
    return true;
  }

  void _retry() {
    if (_stopped) return;
    _timer = Timer(Duration(seconds: _delay), _wake);
    _delay = min(60, _delay * 2);
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _client.close();
    super.dispose();
    _maybeClose();
  }

  void _maybeClose() {
    if (_disposed && _active == null && _writes == 0 && !_closed.isCompleted) {
      _closed.complete(_queue.close());
    }
  }
}
