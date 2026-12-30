import 'shared/learning_theme.dart';
import 'package:flutter/foundation.dart';
import 'core/sync/progress_sync.dart';
import 'features/teacher/reports.dart';
import 'shared/reading_view.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'core/feedback/cues.dart';
import 'features/activities/activity_player.dart';

import 'features/activities/learning_activity.dart';

import 'core/auth/api.dart';
import 'core/auth/sign_in.dart';

class SessionGate extends StatefulWidget {
  const SessionGate(
      {super.key,
      this.authenticate = login,
      this.connected = false,
      this.audio = false});
  final bool connected;
  final bool audio;
  final Future<Session> Function(String, String) authenticate;
  @override
  State<SessionGate> createState() => _GateState();
}

class _GateState extends State<SessionGate> {
  Session? session;
  ProgressSync? sync;
  void change(Session? value) {
    sync?.dispose();
    sync = null;
    if (widget.connected &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        value?.role == 'child') {
      sync = ProgressSync(apiBase, value!.userId, value.token);
    }
    setState(() => session = value);
  }

  @override
  void dispose() {
    sync?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = session;
    return ReadingView(
        onLogout: s == null ? null : () => change(null),
        child: s == null
            ? SignIn(authenticate: widget.authenticate, onLogin: change)
            : s.role == 'child'
                ? Lesson(
                    key: ValueKey(s.userId),
                    audio: widget.audio,
                    sync: sync,
                    record: sync?.record)
                : s.role == 'teacher' && widget.connected
                    ? ReportsPage(baseUrl: apiBase, token: s.token)
                    : const Center(
                        child: Text('Staff account • No learner activities')));
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: learningTheme(),
      home: const SessionGate(audio: true, connected: true),
    ),
  );
}

typedef RecordLesson = Future<int?> Function(
    String id, int total, int durationMs);

class Lesson extends StatefulWidget {
  const Lesson({super.key, this.record, this.sync, this.audio = false});
  final bool audio;
  final ProgressSync? sync;
  final RecordLesson? record;
  @override
  State<Lesson> createState() => _LessonState();
}

class _LessonState extends State<Lesson> with WidgetsBindingObserver {
  LearningActivity? game;
  final timer = Stopwatch();
  int points = 0, pending = 0, failed = 0, saving = 0;
  bool opening = false;
  bool get muted => Cues.muted.value;
  int? confirmedPoints;
  String feedback = '';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer.stop();
    Cues.stop();
    if (widget.audio) unawaited(Cues.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (game != null && state == AppLifecycleState.resumed) {
      timer.start();
    } else {
      Cues.stop();
      timer.stop();
    }
  }

  Future<void> open(LearningActivity? activity) async {
    if (opening) return;
    if (activity != null && widget.audio) {
      opening = true;
      try {
        await Cues.init();
      } finally {
        opening = false;
      }
      if (!mounted) return;
    }
    timer
      ..stop()
      ..reset();
    if (activity != null) {
      timer.start();
    }
    setState(() {
      game = activity;
      feedback = '';
    });
  }

  Future<void> save(LearningActivity g, int elapsed) async {
    final record = widget.record;
    if (record == null) return;
    saving++;
    try {
      final result = await record(g.id, g.rounds.length, elapsed);
      if (!mounted) return;
      if (result == null) {
        pending++;
      } else if (confirmedPoints == null || result > confirmedPoints!) {
        // Rewards only accumulate. A slower response may contain an older total.
        confirmedPoints = result;
      }
    } catch (_) {
      failed++;
    } finally {
      if (mounted) {
        setState(() {
          saving--;
        });
      }
    }
  }

  void finish(LearningActivity current) {
    if (game != current) return;
    timer.stop();
    setState(() {
      points += 10;
      feedback = 'You earned 10 points!';
      game = null;
    });
    unawaited(save(current, timer.elapsedMilliseconds));
  }

  Widget tile(String label, VoidCallback action, {LearningActivity? activity}) {
    final size = MediaQuery.sizeOf(context);
    final wide =
        size.width >= 900 && MediaQuery.textScalerOf(context).scale(20) <= 26;
    final width = (size.width.clamp(900, 1200) - 96) / 3;
    final bold = MediaQuery.highContrastOf(context);
    final (icon, bg, ink) = switch (activity?.id) {
      'literacy' => (Icons.menu_book_rounded, 0xffe9e0ff, 0xff482884),
      'numeracy' => (Icons.star_rounded, 0xffffe597, 0xff613800),
      'living' => (Icons.water_drop_rounded, 0xffbff3f4, 0xff005365),
      _ => (Icons.extension, 0xff1656ad, 0xffffffff)
    };
    return FilledButton(
        style: FilledButton.styleFrom(
            maximumSize: wide ? Size(width, double.infinity) : null,
            minimumSize: wide
                ? Size(
                    width,
                    activity == null
                        ? 114
                        : (size.height * 0.29).clamp(160.0, 258.0))
                : Size(activity == null ? 108 : 184, 86),
            backgroundColor: bold ? Colors.black : Color(bg),
            foregroundColor: bold ? Colors.white : Color(ink),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18)),
        onPressed: action,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (activity != null) ...[
            if (bold)
              Icon(icon, size: wide ? 76 : 44)
            else
              DecoratedBox(
                decoration: const BoxDecoration(
                    shape: BoxShape.circle, color: Colors.white),
                child: Padding(
                  padding: EdgeInsets.all(wide ? 12 : 7),
                  child: Icon(icon, size: wide ? 70 : 42, color: Color(ink)),
                ),
              ),
            const SizedBox(height: 10)
          ],
          Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize:
                      activity == null ? (wide ? 38 : 30) : (wide ? 26 : 22),
                  fontWeight: FontWeight.w600))
        ]));
  }

  @override
  Widget build(BuildContext context) {
    final g = game;
    if (g != null) {
      return ActivityPlayer(
        key: ValueKey(g.id),
        activity: g,
        onHome: () => open(null),
        onComplete: () => finish(g),
      );
    }
    return SafeArea(
        child: Center(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1180),
                    child: Column(children: [
                      Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 16,
                          children: [
                            const Icon(Icons.stars_rounded,
                                color: Color(0xffa15a00), size: 32),
                            Text('Session: $points points',
                                style: const TextStyle(
                                    fontSize: 19, fontWeight: FontWeight.w600)),
                            IconButton.filledTonal(
                                tooltip: muted ? 'Turn sound on' : 'Mute sound',
                                style: IconButton.styleFrom(
                                    minimumSize: const Size.square(56)),
                                onPressed: () =>
                                    setState(() => Cues.setMuted(!muted)),
                                icon: Icon(
                                    muted ? Icons.volume_off : Icons.volume_up))
                          ]),
                      if (widget.record == null)
                        const Text('Practice only. Points reset at sign-out.')
                      else if (widget.sync case final ProgressSync sync)
                        ListenableBuilder(
                            listenable: sync,
                            builder: (_, child) => Column(children: [
                                  if (sync.confirmed != null)
                                    Text(
                                        'Confirmed total: ${sync.confirmed} points'),
                                  if (sync.pending > 0)
                                    Text('Pending: ${sync.pending}'),
                                  if (sync.problem != null) Text(sync.problem!),
                                  if (sync.rejected > 0)
                                    Text(
                                        'Rejected: ${sync.rejected}. Contact your teacher.'),
                                  if (failed > 0)
                                    Text('Could not save locally: $failed'),
                                  if (saving > 0 && sync.pending == 0)
                                    const Text('Saving progress...'),
                                ]))
                      else ...[
                        if (confirmedPoints != null)
                          Text('Confirmed total: $confirmedPoints points'),
                        if (saving > 0) const Text('Saving progress...'),
                        if (pending > 0) Text('$pending queued this session'),
                        if (failed > 0)
                          Text('$failed results could not be saved')
                      ],
                      const SizedBox(height: 20),
                      const Text('Choose an activity',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 32)),
                      Semantics(
                          liveRegion: true,
                          child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(feedback,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: feedback == 'Try again'
                                          ? const Color(0xff893000)
                                          : mintInk)))),
                      Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 18,
                          runSpacing: 14,
                          children: [
                            for (final a in activities)
                              tile(a.title, () => open(a), activity: a)
                          ]),
                    ])))));
  }
}
