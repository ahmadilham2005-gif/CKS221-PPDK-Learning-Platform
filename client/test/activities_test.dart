import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ppdk_learning/core/feedback/cues.dart';
import 'package:ppdk_learning/features/activities/activity_player.dart';
import 'package:ppdk_learning/features/activities/learning_activity.dart';

void main() {
  const keys = {
    'literacy': ['A', 'B'],
    'numeracy': ['2', '3'],
    'living': ['Wet hands', 'Soap', 'Rinse', 'Dry'],
  };
  Widget play(LearningActivity game, VoidCallback done, {VoidCallback? home}) =>
      MaterialApp(
        home: Scaffold(
          body: ActivityPlayer(
            activity: game,
            onComplete: done,
            onHome: home ?? () {},
          ),
        ),
      );

  test('IDs, round counts and answers match the contract', () {
    expect(activities.map((a) => a.id), keys.keys);
    for (final a in activities) {
      expect(a.rounds.map((r) => r.$3), keys[a.id]);
      expect(Cues.prompts[a.id], hasLength(a.rounds.length));
      for (final (_, choices, key) in a.rounds) {
        expect(choices.toSet(), hasLength(3));
        expect(choices, contains(key));
      }
    }
  });

  testWidgets('all cue assets contain PCM samples', (t) async {
    for (final name in {
      'correct',
      'retry',
      ...Cues.prompts.values.expand((x) => x),
    }) {
      final data = await rootBundle.load('assets/audio/$name.wav');
      expect(data.getUint32(0), 0x52494646);
      expect(data.getUint32(8), 0x57415645);
      expect(data.getUint16(20, Endian.little), 1);
      expect(data.lengthInBytes, greaterThan(10000));
      expect(
        data.buffer
            .asUint8List(data.offsetInBytes + 44, data.lengthInBytes - 44)
            .any((x) => x != 0),
        isTrue,
      );
    }
  });

  for (final game in activities) {
    testWidgets(
      '${game.id} retries every distractor and completes once without an audio backend',
      (t) async {
        int done = 0;
        await t.pumpWidget(play(game, () => done++));
        for (int i = 0; i < game.rounds.length; i++) {
          final (q, choices, _) = game.rounds[i];
          final key = keys[game.id]![i];
          if (game.id == 'numeracy') {
            expect(find.byIcon(Icons.star_rounded), findsNWidgets(i + 2));
          } else {
            expect(find.text(q), findsOneWidget);
          }
          for (final wrong in choices.where((v) => v != key)) {
            await t.tap(find.text(wrong));
            await t.pump();
            expect(find.text('Try again'), findsOneWidget);
            expect(done, 0);
          }
          final answer = t
              .widget<FilledButton>(find.widgetWithText(FilledButton, key))
              .onPressed!;
          await t.tap(find.text(key));
          answer(); // A second callback from the same frame must be ignored.
          await t.pump();
          expect(find.text('Well done!'), findsOneWidget);
          expect(done, i == game.rounds.length - 1 ? 1 : 0);
        }
      },
    );
  }

  testWidgets('mute, replay, home and pending prompt cancellation', (t) async {
    int exits = 0;
    await t.pumpWidget(
      play(
        activities.first,
        () => fail('early completion'),
        home: () => exits++,
      ),
    );
    await t.tap(find.byTooltip('Mute'));
    await t.pump();
    expect(Cues.muted.value, isTrue);
    expect(
      t
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.replay_rounded),
          )
          .onPressed,
      isNull,
    );
    await t.tap(find.byTooltip('Unmute'));
    await t.pump();
    await t.tap(find.text('A'));
    await t.pump();
    await t.tap(find.byTooltip('Replay'));
    await t.pump();
    expect(find.text('Ball starts with…'), findsOneWidget);
    await t.tap(find.byTooltip('Home'));
    expect(exits, 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a fourth exercise plugs into the same player in tests only', (
    t,
  ) async {
    const demo = [
      ...activities,
      Exercise('shape', 'Pick a shape', [
        ('Find a circle', ['■', '●', '▲'], '●'),
      ]),
    ];
    int done = 0;
    await t.pumpWidget(play(demo.last, () => done++));
    await t.tap(find.text('■'));
    await t.pump();
    expect(done, 0);
    await t.tap(find.text('●'));
    await t.pump();
    expect(done, 1);
    expect(activities, hasLength(3));
  });
}
