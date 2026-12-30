import '../../shared/learning_theme.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/feedback/cues.dart';
import 'exercise.dart';
import 'pictures.dart';

const _ink = Color(0xff143952);


/// Mount after Cues.init(). The host owns timing, points and navigation.
class ActivityPlayer extends StatefulWidget {
  const ActivityPlayer({
    super.key,
    required this.activity,
    required this.onComplete,
    required this.onHome,
  });
  final LearningActivity activity;
  final VoidCallback onComplete, onHome;

  @override
  State<ActivityPlayer> createState() => _ActivityPlayerState();
}

class _ActivityPlayerState extends State<ActivityPlayer> {
  int step = 0;
  bool? result;
  bool finished = false;
  Timer? next;
  LearningActivity get game => widget.activity;

  @override
  void initState() {
    super.initState();
    Cues.prompt(game.id, 0);
  }

  @override
  void didUpdateWidget(ActivityPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activity.id != game.id) {
      next?.cancel();
      step = 0;
      result = null;
      finished = false;
      Cues.prompt(game.id, 0);
    }
  }

  @override
  void dispose() {
    next?.cancel();
    if (!finished) Cues.stop();
    super.dispose();
  }

  void choose(int round, String value) {
    if (finished || round != step) return;
    next?.cancel();
    if (const bool.fromEnvironment('PPDK_TIMING')) {
      final watch = Stopwatch()..start();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          debugPrint(
              'PPDK answer-to-postframe us=${watch.elapsedMicroseconds}');
        }
      });
    }
    final correct = game.rounds[step].$3 == value;
    Cues.answer(correct);
    setState(() {
      result = correct;
      if (correct) {
        if (step + 1 == game.rounds.length) {
          finished = true;
        } else {
          step++;
          // Leave time for the short praise clip without blocking input.
          next = Timer(
            const Duration(milliseconds: 1450),
            () {
              if (WidgetsBinding.instance.lifecycleState ==
                  AppLifecycleState.resumed) {
                Cues.prompt(game.id, step);
              }
            },
          );
        }
      }
    });
    if (finished) widget.onComplete();
  }

  Widget control(IconData icon, String label, VoidCallback? action) =>
      IconButton.filledTonal(
        tooltip: label,
        icon: Icon(icon, size: 30),
        style: IconButton.styleFrom(
          minimumSize: const Size.square(60),
          backgroundColor: const Color(0xffdbeaff),
          foregroundColor: ocean,
        ),
        onPressed: action,
      );

  @override
  Widget build(BuildContext context) {
    final index = step;
    final (question, options, _) = game.rounds[index];
    final count = game.id == 'numeracy';
    final routine = game.id == 'living';
    final picture = switch (game.id) {
      'literacy' => ['Apple', 'Ball'][index],
      'living' => ['Soap', 'Wet hands', 'Scrub', 'Rinse'][index],
      _ => null,
    };
    return ColoredBox(
      color: MediaQuery.highContrastOf(context) ? Colors.white : sky,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      control(Icons.home_rounded, 'Home', () {
                        next?.cancel();
                        Cues.stop();
                        widget.onHome();
                      }),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              game.title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                color: _ink,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text('Step ${index + 1} of ${game.rounds.length}'),
                            Wrap(
                              spacing: 6,
                              children: [
                                for (int i = 0; i < game.rounds.length; i++)
                                  Container(
                                    width: 30,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(5),
                                      color: i <= index
                                          ? ocean
                                          : const Color(0xffc3d7ee),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      ValueListenableBuilder<bool>(
                        valueListenable: Cues.muted,
                        builder: (_, muted, child) => Row(
                          children: [
                            control(
                              Icons.replay_rounded,
                              'Replay',
                              muted ||
                                      finished ||
                                      !Cues.prompts.containsKey(game.id)
                                  ? null
                                  : () {
                                      next?.cancel();
                                      Cues.prompt(game.id, step);
                                    },
                            ),
                            const SizedBox(width: 8),
                            control(
                              muted
                                  ? Icons.volume_off_rounded
                                  : Icons.volume_up_rounded,
                              muted ? 'Unmute' : 'Mute',
                              () {
                                Cues.setMuted(!muted);
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  if (count)
                    FittedBox(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final _ in question.split(' '))
                            const Icon(
                              Icons.star_rounded,
                              size: 108,
                              color: Color(0xffb76500),
                              semanticLabel: 'Star',
                            ),
                        ],
                      ),
                    )
                  else if (picture != null)
                    Semantics(
                      label: routine && index == 0 ? 'Hand washing' : picture,
                      child: routine && index == 0
                          ? const Icon(
                              Icons.wash_rounded,
                              size: 102,
                              color: ocean,
                            )
                          : Picture(picture, size: 112),
                    ),
                  const SizedBox(height: 10),
                  Text(
                    count ? 'How many stars?' : question,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 26),
                  LayoutBuilder(
                    builder: (_, box) {
                      final narrow = box.maxWidth < 540;
                      final width =
                          narrow ? box.maxWidth : (box.maxWidth - 32) / 3;
                      return Wrap(
                        spacing: 16,
                        runSpacing: 12,
                        alignment: WrapAlignment.center,
                        children: [
                          for (final value in options)
                            SizedBox(
                              width: width,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: _ink,
                                  minimumSize: Size(0, narrow ? 84 : 152),
                                  padding: const EdgeInsets.all(12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(24),
                                    side: BorderSide(
                                      color: MediaQuery.highContrastOf(context)
                                          ? Colors.black
                                          : ocean,
                                      width: 2.5,
                                    ),
                                  ),
                                ),
                                onPressed: finished
                                    ? null
                                    : () => choose(index, value),
                                child: Flex(
                                  direction:
                                      narrow ? Axis.horizontal : Axis.vertical,
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (routine)
                                      Picture(value, size: narrow ? 58 : 80),
                                    if (routine && narrow)
                                      const SizedBox(width: 12),
                                    Flexible(
                                      fit: FlexFit.loose,
                                      child: Text(
                                        value,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: routine ? 24 : 48,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  Semantics(
                    liveRegion: true,
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        if (result != null)
                          Icon(
                            result!
                                ? Icons.check_circle
                                : Icons.refresh_rounded,
                            color: result! ? mintInk : const Color(0xff933e08),
                            size: 32,
                          ),
                        Text(
                          result == null
                              ? ' '
                              : result!
                                  ? 'Well done!'
                                  : 'Try again',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w700,
                            color: result == false
                                ? const Color(0xff933e08)
                                : mintInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
