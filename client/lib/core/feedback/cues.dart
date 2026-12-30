import 'dart:async';

import 'device_player.dart' if (dart.library.js_interop) 'browser_player.dart';

import 'package:flutter/foundation.dart';

/// One prepared player per short clip. Only one voice speaks at a time.
abstract final class Cues {
  static const prompts = {
    'literacy': ['apple', 'ball'],
    'numeracy': ['stars', 'stars'],
    'living': ['first', 'wet', 'scrub', 'rinse'],
  };
  static final muted = ValueNotifier(false);
  static final _players = <String, CuePlayer>{};
  static Future<void>? _ready;
  static Future<void> _queue = Future.value();
  static CuePlayer? _active;
  static int _generation = 0;
  static String? _last;

  static Future<void> init() => _ready ??= Future.wait(
    {
      'correct',
      'retry',
      ...prompts.values.expand((names) => names),
    }.map(_prepare),
  ).then((_) {});

  static Future<void> _prepare(String name) async {
    CuePlayer? player;
    try {
      player = CuePlayer();
      await player.prepare(name);
      _players[name] = player;
    } catch (error) {
      debugPrint('Cue $name unavailable: $error');
      if (player != null) await _safe(player.dispose);
    }
  }

  static Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      debugPrint('Audio unavailable: $error');
    }
  }

  static void prompt(String id, int step) {
    final names = prompts[id];
    _last = names != null && step >= 0 && step < names.length
        ? names[step]
        : null;
    replay();
  }

  static void replay() => _request(_last);
  static void answer(bool correct) => _request(correct ? 'correct' : 'retry');
  static void setMuted(bool value) {
    muted.value = value;
    if (value) stop();
  }

  static void stop() => _request(null);

  static void _request(String? name) {
    final ticket = ++_generation;
    // Keep play() inside the user gesture on web. A pending browser
    // play promise must never delay the next stop, replay or mute.
    if (kIsWeb) {
      final previous = _active;
      if (previous != null) unawaited(_safe(previous.stop));
      final player = muted.value ? null : _players[name];
      _active = player;
      if (player != null) unawaited(_safe(player.resume));
      return;
    }
    _queue = _queue.then(
      (_) => _safe(() async {
        if (ticket != _generation) return;
        final previous = _active;
        _active = null;
        if (previous != null) await _safe(previous.stop);
        if (name == null || muted.value || ticket != _generation) return;
        final player = _players[name];
        if (player == null) return;
        _active = player;
        await player.resume();
      }),
    );
  }

  static Future<void> dispose() async {
    stop();
    await _ready;
    await _queue;
    await Future.wait(_players.values.map((p) => _safe(p.dispose)));
    _players.clear();
    _last = null;
    _ready = null;
  }
}
