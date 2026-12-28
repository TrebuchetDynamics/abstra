import 'package:shared_preferences/shared_preferences.dart';

import 'daily_session_planner.dart';

class DailySessionPreferences {
  static const _prefix = 'abstra.daily.';

  final SharedPreferences storage;

  const DailySessionPreferences(this.storage);

  Future<DailySessionConfig> load() async {
    const defaults = DailySessionConfig();
    return DailySessionConfig(
      newConcepts: _read('new_concepts', defaults.newConcepts, 10),
      reviews: _read('reviews', defaults.reviews, 20),
      transfer: _read('transfer', defaults.transfer, 10),
      contrast: _read('contrast', defaults.contrast, 10),
      synthesis: _read('synthesis', defaults.synthesis, 5),
    );
  }

  Future<void> save(DailySessionConfig config) async {
    await Future.wait([
      storage.setInt('${_prefix}new_concepts', config.newConcepts),
      storage.setInt('${_prefix}reviews', config.reviews),
      storage.setInt('${_prefix}transfer', config.transfer),
      storage.setInt('${_prefix}contrast', config.contrast),
      storage.setInt('${_prefix}synthesis', config.synthesis),
    ]);
  }

  Future<void> reset() async {
    await Future.wait([
      storage.remove('${_prefix}new_concepts'),
      storage.remove('${_prefix}reviews'),
      storage.remove('${_prefix}transfer'),
      storage.remove('${_prefix}contrast'),
      storage.remove('${_prefix}synthesis'),
    ]);
  }

  int _read(String key, int fallback, int maximum) {
    return (storage.getInt('$_prefix$key') ?? fallback).clamp(0, maximum);
  }
}
