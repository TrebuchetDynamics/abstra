import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:ergo/core/audio/audio_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('initiates all preloads and contains asynchronous preload failures',
      () async {
    const globalChannel = MethodChannel('xyz.luan/audioplayers.global');
    const playerChannel = MethodChannel('xyz.luan/audioplayers');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(globalChannel, (_) async => null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(playerChannel, (_) async => null);
    final assets = <String>[];
    final failures = <Completer<void>>[];
    final service = AudioService(
      preloadSource: (_, source) {
        assets.add((source as AssetSource).path);
        final failure = Completer<void>();
        failures.add(failure);
        return failure.future;
      },
    );

    expect(assets, {
      'audio/correct-answer.mp3',
      'audio/wrong-answer.mp3',
      'audio/level-up.mp3',
      'audio/click.mp3',
      'audio/magical-streak.mp3',
    });
    expect(assets, hasLength(5));

    for (final failure in failures) {
      failure.completeError(StateError('preload failed'));
    }
    await Future<void>.delayed(Duration.zero);

    // The methods remain asynchronous and safe to call when audio is unavailable.
    expect(service.playCorrect(), completes);
    expect(service.playIncorrect(), completes);
    expect(service.playLevelUp(), completes);
    expect(service.playMagicalStreak(), completes);
    expect(service.playClick(), completes);
  });
}
