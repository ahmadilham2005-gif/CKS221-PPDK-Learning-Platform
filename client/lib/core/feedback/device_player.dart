import 'package:audioplayers/audioplayers.dart';

class CuePlayer {
  final _player = AudioPlayer();

  Future<void> prepare(String name) async {
    await _player.setReleaseMode(ReleaseMode.stop);
    await _player.setSource(AssetSource('audio/$name.wav'));
  }

  Future<void> resume() => _player.resume();
  Future<void> stop() => _player.stop();
  Future<void> dispose() => _player.dispose();
}
