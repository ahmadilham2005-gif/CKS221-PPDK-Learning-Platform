import 'package:audioplayers/audioplayers.dart';
import 'package:ppdk_learning/core/feedback/cues.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import '../test/tablet_test.dart' show exerciseTablet;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android tablet learner journey', (t) async {
    for (var i = 0;
        i < const int.fromEnvironment('TRIALS', defaultValue: 1);
        i++) {
      await exerciseTablet(t, audio: true);
    }
  });
  testWidgets('Android finishes every bundled audio clip', (t) async {
    final player = AudioPlayer();
    try {
      await player.setReleaseMode(ReleaseMode.stop);
      final names = {
        'correct',
        'retry',
        ...Cues.prompts.values.expand((v) => v)
      };
      expect(names, hasLength(9));
      for (final name in names) {
        await player.setSource(AssetSource('audio/$name.wav'));
        final done = player.onPlayerComplete.first;
        await player.resume();
        await done.timeout(const Duration(seconds: 10));
        // ignore: avoid_print
        print('Playback completed: $name');
      }
    } finally {
      await player.dispose();
    }
  });
}
