import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final audioServiceProvider = Provider<AudioService>((ref) {
  return AudioService();
});

class AudioService {
  AudioService({Future<void> Function(AudioPlayer, Source)? preloadSource})
      : _preloadSource = preloadSource ?? _setSource {
    _initPlayers();
  }

  final Future<void> Function(AudioPlayer, Source) _preloadSource;

  late final AudioPlayer _correctPlayer;
  late final AudioPlayer _incorrectPlayer;
  late final AudioPlayer _fanfarePlayer;
  late final AudioPlayer _clickPlayer;
  late final AudioPlayer _streakPlayer;

  void _initPlayers() {
    _correctPlayer = AudioPlayer(playerId: 'correct')
      ..setReleaseMode(ReleaseMode.stop);
    _incorrectPlayer = AudioPlayer(playerId: 'incorrect')
      ..setReleaseMode(ReleaseMode.stop);
    _fanfarePlayer = AudioPlayer(playerId: 'fanfare')
      ..setReleaseMode(ReleaseMode.stop);
    _clickPlayer = AudioPlayer(playerId: 'click')
      ..setReleaseMode(ReleaseMode.stop);
    _streakPlayer = AudioPlayer(playerId: 'streak')
      ..setReleaseMode(ReleaseMode.stop);

    // Preload sources for instant playback
    _preload(_correctPlayer, AssetSource('audio/correct-answer.mp3'));
    _preload(_incorrectPlayer, AssetSource('audio/wrong-answer.mp3'));
    _preload(_fanfarePlayer, AssetSource('audio/level-up.mp3'));
    _preload(_clickPlayer, AssetSource('audio/click.mp3'));
    _preload(_streakPlayer, AssetSource('audio/magical-streak.mp3'));
  }

  static Future<void> _setSource(AudioPlayer player, Source source) =>
      player.setSource(source);

  void _preload(AudioPlayer player, Source source) {
    unawaited(_containPreloadFailure(player, source));
  }

  Future<void> _containPreloadFailure(AudioPlayer player, Source source) async {
    try {
      await _preloadSource(player, source);
    } catch (_) {
      // Preloading is optional; never surface an asynchronous startup failure.
    }
  }

  Future<void> _playFromStart(AudioPlayer player) async {
    try {
      await player.seek(Duration.zero).timeout(
            const Duration(milliseconds: 500),
            onTimeout: () {}, // Silently ignore if seek times out
          );
      await player.resume();
    } catch (_) {
      // Silently ignore audio errors — never block the UI
    }
  }

  Future<void> playCorrect() async => _playFromStart(_correctPlayer);
  Future<void> playIncorrect() async => _playFromStart(_incorrectPlayer);
  Future<void> playLevelUp() async => _playFromStart(_fanfarePlayer);
  Future<void> playMagicalStreak() async => _playFromStart(_streakPlayer);
  Future<void> playClick() async => _playFromStart(_clickPlayer);
}
