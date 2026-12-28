import 'package:ergo/features/daily/daily_session_planner.dart';
import 'package:ergo/features/daily/daily_session_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('persists a custom daily mix and restores defaults', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = await SharedPreferences.getInstance();
    final preferences = DailySessionPreferences(storage);

    expect(await preferences.load(), const DailySessionConfig());

    const custom = DailySessionConfig(
      newConcepts: 1,
      reviews: 5,
      transfer: 2,
      contrast: 3,
      synthesis: 0,
    );
    await preferences.save(custom);
    expect(await DailySessionPreferences(storage).load(), custom);

    await preferences.reset();
    expect(await preferences.load(), const DailySessionConfig());
  });
}
