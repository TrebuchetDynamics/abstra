import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/audio/audio_service.dart';
import '../../core/drills/workout.dart';

class FeedbackSettings {
  const FeedbackSettings({this.haptics = true, this.sound = false});
  final bool haptics;
  final bool sound;

  static const _vibrateKey = 'abstra.haptics';
  static const _soundKey = 'abstra.sound';

  static Future<FeedbackSettings> read() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return FeedbackSettings(
          haptics: prefs.getBool(_vibrateKey) ?? true,
          sound: prefs.getBool(_soundKey) ?? false);
    } catch (_) {
      return const FeedbackSettings();
    }
  }
}

final initialFeedbackProvider = Provider((_) => const FeedbackSettings());
final feedbackProvider =
    StateNotifierProvider<FeedbackController, FeedbackSettings>((ref) {
  return FeedbackController(
      ref.watch(initialFeedbackProvider), () => ref.read(audioServiceProvider));
});

class FeedbackController extends StateNotifier<FeedbackSettings> {
  FeedbackController(super.initial, this._audio);
  final AudioService Function() _audio;

  Future<bool> set({bool? haptics, bool? sound}) async {
    final previous = state;
    state = FeedbackSettings(
        haptics: haptics ?? state.haptics, sound: sound ?? state.sound);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (await prefs.setBool(
          haptics != null
              ? FeedbackSettings._vibrateKey
              : FeedbackSettings._soundKey,
          haptics ?? sound!)) {
        return true;
      }
    } catch (_) {
      // Restore the visible choice if persistence was unavailable.
    }
    if (mounted) state = previous;
    return false;
  }

  void key() {
    if (state.haptics) unawaited(HapticFeedback.selectionClick());
  }

  void commit() {
    if (state.haptics) unawaited(HapticFeedback.lightImpact());
  }

  void result(RoundResult result) {
    if (state.haptics) {
      unawaited(result.passed
          ? HapticFeedback.mediumImpact()
          : HapticFeedback.heavyImpact());
    }
    if (!state.sound) return;
    final audio = _audio();
    unawaited(!result.passed
        ? audio.playIncorrect()
        : result.after > result.before
            ? audio.playLevelUp()
            : audio.playCorrect());
  }
}
