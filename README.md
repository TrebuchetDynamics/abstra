# Abstra

Abstra is an offline mental gym for Android. A workout has seven rounds, with no countdown. You estimate quantities, keep a running total in your head, challenge a claim and test a hidden rule. The app waits for your answer before explaining it.

## Playing

On your first visit, tap **Start**. On later visits, **Today** shows a barbell with your current station levels. Start a workout, resume one you left, or practice a single station. Difficulty starts at level 2, rises quickly until your first miss and then follows your recent answers. Extra workouts change your levels and count once per day for your streak.

**Library** contains the existing offline concept course. **Progress** starts with your four station levels. **Settings** controls language, vibration and optional result sounds. You can read the full license offline in About.

Abstra uses no AI, accounts or tracking. Progress stays in the local SQLite database. The previous quiz modes, pack store and daily-session screens are no longer in navigation. Existing progress is retained.

## Running locally

Use Flutter with a compatible Dart SDK and an Android device or emulator. The app uses Riverpod, sqflite, GoRouter and bundled Inter fonts.

```sh
flutter pub get
flutter run
```

Release builds use English. The Spanish interface and all four stations are available in the [debug preview](runbook.md#preview-the-spanish-interface). The Library translation pilot includes three concepts and eleven exercises. Other course material falls back to English during preview.

```sh
flutter run --dart-define=ABSTRA_SPANISH_PREVIEW=true
```

## Verification

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test --concurrency=2
```

See the [test plan](test-plan.md) for database upgrades, the four [drill generators](lib/core/drills/), offline workout tests and Android playtests. The [runbook](runbook.md) covers installation and translation checks. The [product requirements](PRD.md), [specification](spec.md) and [roadmap](TODO.md) distinguish the playable gym from later work. The [release notes](RELEASE_NOTES.md) record the original Ergo release.

## License

Abstra builds on Ergo by dev-Aatif. The [MIT license](LICENSE) and original copyright notice are preserved.
