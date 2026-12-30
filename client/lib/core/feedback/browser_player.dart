import 'dart:js_interop';

/// Play the bundled WAV directly, without a separate Web Audio context per cue.
@JS('Audio')
extension type _Audio._(JSObject _) implements JSObject {
  external _Audio(String url);
  external set preload(String value);
  external set currentTime(double seconds);
  external void load();
  external void pause();
  external JSPromise<JSAny?> play();
  external void removeAttribute(String name);
}

class CuePlayer {
  late final _Audio _audio;
  Future<void> prepare(String name) async {
    _audio = _Audio('assets/assets/audio/$name.wav');
    _audio.preload = 'auto';
    _audio.load();
  }

  Future<void> resume() async {
    _audio.currentTime = 0;
    await _audio.play().toDart;
  }

  Future<void> stop() async {
    _audio.pause();
    _audio.currentTime = 0;
  }

  Future<void> dispose() async {
    _audio.pause();
    _audio.removeAttribute('src');
    _audio.load();
  }
}
