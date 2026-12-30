import 'shared/reading_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'features/activities/learning_activity.dart';

import 'core/auth/api.dart';
import 'core/auth/sign_in.dart';

class SessionGate extends StatefulWidget {
  const SessionGate({super.key, this.authenticate = login});
  final Future<Session> Function(String, String) authenticate;
  @override
  State<SessionGate> createState() => _GateState();
}

class _GateState extends State<SessionGate> {
  Session? session;
  @override
  Widget build(BuildContext context) {
    final s = session;
    return ReadingView(
        onLogout: s == null ? null : () => setState(() => session = null),
        child: s == null
            ? SignIn(
                authenticate: widget.authenticate,
                onLogin: (value) => setState(() => session = value))
            : s.role == 'child'
                ? const Lesson()
                : const Center(
                    child: Text('Staff reports are awaiting integration.')));
  }
}

void main() => runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: const Color(0xff005757),
          scaffoldBackgroundColor: const Color(0xfff2faf7),
        ),
        home: const SessionGate(),
      ),
    );

typedef RecordLesson = Future<int?> Function(
    String id, int total, int durationMs);

class Lesson extends StatefulWidget {
  const Lesson({super.key, this.record});
  final RecordLesson? record;
  @override
  State<Lesson> createState() => _LessonState();
}

class _LessonState extends State<Lesson> with WidgetsBindingObserver {
  LearningActivity? game;
  final timer = Stopwatch();
  int step = 0, points = 0, pending = 0, failed = 0, saving = 0;
  bool muted = false;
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
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (game != null && state == AppLifecycleState.resumed) {
      timer.start();
    } else {
      timer.stop();
    }
  }

  void open(LearningActivity? activity) {
    timer
      ..stop()
      ..reset();
    if (activity != null) {
      timer.start();
    }
    setState(() {
      game = activity;
      step = 0;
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

  void answer(LearningActivity current, int index, String value) {
    if (current != game || index != step) return;
    if (const bool.fromEnvironment('PPDK_TIMING')) {
      final watch = Stopwatch()..start();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          debugPrint(
              'PPDK answer-to-postframe us=${watch.elapsedMicroseconds}');
        }
      });
    }
    if (!muted) {
      SystemSound.play(SystemSoundType.click);
    }
    setState(() {
      if (value != current.rounds[index].$3) {
        feedback = 'Try again';
        return;
      }
      feedback = 'Well done!';
      if (++step == current.rounds.length) {
        timer.stop();
        points += 10;
        feedback = 'You earned 10 points!';
        game = null;
        step = 0;
      }
    });
    if (game == null) {
      save(current, timer.elapsedMilliseconds);
    }
  }

  Widget tile(String label, VoidCallback action, {LearningActivity? activity}) {
    final size = MediaQuery.sizeOf(context);
    final wide =
        size.width >= 900 && MediaQuery.textScalerOf(context).scale(20) <= 26;
    final width = (size.width.clamp(900, 1200) - 96) / 3;
    final bold = MediaQuery.highContrastOf(context);
    final (icon, bg, ink) = switch (activity?.id) {
      'literacy' => (Icons.menu_book_rounded, 0xffd2eee5, 0xff064e43),
      'numeracy' => (Icons.star_rounded, 0xffffedbd, 0xff674200),
      'living' => (Icons.water_drop_rounded, 0xffdce9ff, 0xff163f74),
      _ => (Icons.extension, 0xff005757, 0xffffffff)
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
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18)),
        onPressed: action,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (activity != null) ...[
            Icon(icon, size: wide ? 76 : 44),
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

  Widget prompt(LearningActivity g, int index) {
    final question = g.rounds[index].$1;
    if (g.id == 'numeracy' && RegExp(r'^[?\s\u2605]+$').hasMatch(question)) {
      final count = question.replaceAll(RegExp(r'\s'), '').length;
      return Column(children: [
        const Text('Count the stars',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        Wrap(alignment: WrapAlignment.center, children: [
          for (int i = 0; i < count; i++)
            const Icon(Icons.star_rounded,
                size: 64, color: Color(0xff804500), semanticLabel: 'Star')
        ])
      ]);
    }
    return Text(question,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 34));
  }

  @override
  Widget build(BuildContext context) {
    final g = game, index = step;
    return SafeArea(
        child: Center(
            child: SingleChildScrollView(
                key: ValueKey(g?.id),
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
                                color: Color(0xff825100), size: 32),
                            Text('Session: $points points',
                                style: const TextStyle(
                                    fontSize: 19, fontWeight: FontWeight.w600)),
                            IconButton.filledTonal(
                                tooltip: muted ? 'Turn sound on' : 'Mute sound',
                                style: IconButton.styleFrom(
                                    minimumSize: const Size.square(56)),
                                onPressed: () => setState(() => muted = !muted),
                                icon: Icon(
                                    muted ? Icons.volume_off : Icons.volume_up))
                          ]),
                      if (widget.record == null)
                        const Text('Practice only. Points reset at sign-out.')
                      else ...[
                        if (confirmedPoints != null)
                          Text('Confirmed total: $confirmedPoints points'),
                        if (saving > 0) const Text('Saving progress...'),
                        if (pending > 0) Text('$pending queued this session'),
                        if (failed > 0)
                          Text('$failed results could not be saved')
                      ],
                      const SizedBox(height: 20),
                      if (g == null)
                        const Text('Choose an activity',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 32))
                      else ...[
                        ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 300),
                            child: LinearProgressIndicator(
                                value: (index + 1) / g.rounds.length,
                                minHeight: 8,
                                borderRadius: BorderRadius.circular(8),
                                semanticsLabel: 'Lesson progress')),
                        const SizedBox(height: 8),
                        Text('Step ${index + 1} of ${g.rounds.length}',
                            style: const TextStyle(fontSize: 20)),
                        const SizedBox(height: 12),
                        prompt(g, index)
                      ],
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
                                          : const Color(0xff005757))))),
                      Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 18,
                          runSpacing: 14,
                          children: [
                            if (g == null)
                              for (final a in activities)
                                tile(a.title, () => open(a), activity: a)
                            else
                              for (final v in g.rounds[index].$2)
                                tile(v, () => answer(g, index, v))
                          ]),
                      if (g != null) ...[
                        const SizedBox(height: 22),
                        OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                                minimumSize: const Size(146, 60)),
                            onPressed: () => open(null),
                            icon: const Icon(Icons.home_rounded),
                            label: const Text('Home'))
                      ]
                    ])))));
  }
}
