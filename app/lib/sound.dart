import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Background music and small sound effects. All sounds are original files in assets/audio.
class Sound extends ChangeNotifier {
  Sound._();
  static final instance = Sound._();

  AudioPlayer? _music;
  final _effects = <AudioPlayer>[];
  int _next = 0;
  bool musicOn = true, effectsOn = true;
  bool _started = false;

  Future<void> load() async {
    final saved = await SharedPreferences.getInstance();
    musicOn = saved.getBool('music') ?? true;
    effectsOn = saved.getBool('effects') ?? true;
    await _quietly(() async {
      // Lets the effects play on top of the music instead of stopping it.
      await AudioPlayer.global.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build());
    });
    await _quietly(() async => _effects.addAll(List.generate(3, (_) => AudioPlayer())));
  }

  /// Call this from the first tap, because browsers only allow sound after one.
  Future<void> startMusic() async {
    if (_started || !musicOn) return;
    _started = true;
    await _quietly(() async {
      final player = _music ??= AudioPlayer();
      await player.setReleaseMode(ReleaseMode.loop);
      await player.play(AssetSource('audio/theme.mp3'), volume: .32);
    });
  }

  Future<void> setMusic(bool on) async {
    musicOn = on;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool('music', on);
    if (on) {
      _started = false;
      await startMusic();
    } else {
      _started = false;
      await _quietly(() async => _music?.stop());
    }
  }

  Future<void> setEffects(bool on) async {
    effectsOn = on;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool('effects', on);
  }

  // The music rests while the app is in the background.
  void pause() => _quietly(() async => _music?.pause());
  void resume() {
    if (musicOn && _started) _quietly(() async => _music?.resume());
  }

  void pop() => _effect('pop', .5);
  void swish() => _effect('swish', .35);
  void sparkle() => _effect('sparkle', .45);
  void success() => _effect('success', .8);
  void oops() => _effect('oops', .6);

  void _effect(String name, double volume) {
    if (!effectsOn || _effects.isEmpty) return;
    final player = _effects[_next++ % _effects.length];
    _quietly(() async {
      await player.stop();
      await player.play(AssetSource('audio/$name.mp3'), volume: volume);
    });
  }

  // A sound problem must never stop the app.
  Future<void> _quietly(Future<void> Function() work) async {
    try {
      await work();
    } catch (error) {
      debugPrint('Sound: $error');
    }
  }
}
