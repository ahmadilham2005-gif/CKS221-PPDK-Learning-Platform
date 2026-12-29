import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'features/activities/learning_activity.dart';

void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorSchemeSeed: const Color(0xff005757),
      scaffoldBackgroundColor: const Color(0xfff2faf7),
    ),
    home: const Lesson(),
  ),
);

class Lesson extends StatefulWidget {
  const Lesson({super.key});
  @override
  State<Lesson> createState() => _LessonState();
}

class _LessonState extends State<Lesson> {
  LearningActivity? game;
  int step = 0, points = 0;
  String feedback = '';
  Widget button(String label, VoidCallback action) => Padding(
    padding: const EdgeInsets.all(7),
    child: FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size(240, 76),
        textStyle: const TextStyle(fontSize: 24),
      ),
      onPressed: action,
      child: Text(label),
    ),
  );
  void answer(String value) {
    SystemSound.play(SystemSoundType.click);
    setState(() {
      if (value != game!.rounds[step].$3) {
        feedback = 'Try again';
        return;
      }
      feedback = 'Well done!';
      if (++step == game!.rounds.length) {
        points += 10;
        feedback = 'You earned 10 points!';
        game = null;
        step = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final g = game;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  'PPDK    •    $points points',
                  style: const TextStyle(fontSize: 20),
                ),
                const SizedBox(height: 22),
                Text(
                  g == null ? 'Choose an activity' : g.rounds[step].$1,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 34,
                  ),
                ),
                Semantics(
                  liveRegion: true,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 80),
                    child: Text(
                      feedback,
                      key: ValueKey(feedback),
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ),
                if (g == null)
                  for (final a in activities)
                    button(
                      a.title,
                      () => setState(() {
                        game = a;
                        feedback = '';
                      }),
                    )
                else ...[
                  for (final v in g.rounds[step].$2) button(v, () => answer(v)),
                  button(
                    'Home',
                    () => setState(() {
                      game = null;
                      step = 0;
                      feedback = '';
                    }),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
