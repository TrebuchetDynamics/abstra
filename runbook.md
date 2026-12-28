# Local operations runbook

## Scope

This runbook covers local development and test operation only. The repository provides a Flutter mobile application, but the inspected files do not define a production deployment, service health check, backup service or release pipeline. Do not use these steps as production procedures.

## Prerequisites

- Flutter SDK compatible with the Dart constraint in `pubspec.yaml` (`>=3.2.0 <4.0.0`).
- Android SDK for device runs. The PR 4 APK targets API 36 and requires API 24 or higher. The API 21 figure in the historical release notes applied to the original APK.

## Run locally

Run these commands from the repository root.

```sh
flutter pub get
flutter run
```

The app opens the single welcome screen on first launch and Today on subsequent launches. [Startup](lib/main.dart) opens SQLite and checks the bundled packs first. If startup fails, keep the database intact and inspect the launch log.

## Preview the Spanish interface

`flutter pub get` generates the Dart bindings from both catalogs. Run `flutter gen-l10n` after editing an ARB file.

```sh
flutter run --debug --dart-define=ABSTRA_SPANISH_PREVIEW=true
flutter test --concurrency=2 --dart-define=ABSTRA_SPANISH_PREVIEW=true test/l10n test/features/search test/features/practice test/features/workout
```

Open Settings → Language and select Español. To follow the device again, choose Ajustes → Idioma → Sistema. The preview includes the complete seven-round workout, interface, search labels, three translated concepts and 11 exercises. Open Biblioteca and select Abstracción to try the pilot. Untranslated content falls back to English and logs the item ID. The retired screens have no routes. Without the flag or outside debug mode, only System and English appear, and both use English until full Spanish coverage.

## Verify a translation

From the repository root, print the fingerprints of the parsed English source records. Omit the IDs to print the whole pack.

```sh
dart run tool/overlay_hashes.dart assets/packs/core-reasoning abstraction abstraction_software_001
flutter test --concurrency=2 test/core/content_overlay_test.dart test/core/overlay_installation_test.dart
```

The command only reads the source. Compare the current English record and its Spanish text, choice order, diagrams and answer before updating `source_hash`. Place the overlay in the [mirrored file](spec.md#spanish-overlays) and list the file in the manifest. Include its directory in `pubspec.yaml` and bump the pack version. Mark machine drafts `review: pending` until a person reviews them. A matching hash verifies which source was used. It cannot establish translation quality.

## Run tests

```sh
flutter test --concurrency=2
```

Check for a zero exit status and the final test count. See the [test plan](test-plan.md) for coverage and known limits. Flutter can resolve project dependencies during this command.

## Android update check

Use a disposable emulator or test phone with the same signing key and build variant as the installed copy. For a 64-bit ARM phone, build and install the matching split APK.

```sh
flutter build apk --release --target-platform android-arm64 --split-per-abi
adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

Choose the appropriate serial with `adb -s SERIAL` when more than one device is connected. A signature or version mismatch requires a compatible build. Keep the installed app and database intact.

## Local data and recovery limits

The app stores `ergo_main.db` in the application documents directory by default. Keep this file intact. No manual backup, restore or downgrade procedure is provided. Database migrations run when the app opens an older schema. The [schema 8 fixture](test/fixtures/schema_8.sql) and [schema 9 additions](test/fixtures/schema_9_delta.sql) are disposable inputs for testing the upgrade to schema 10 and rollback. If a pack update rolls back, the app can keep using the installed version and retry on next launch. Check the pack version and validation errors before troubleshooting translation coverage.

## Release and production operation

No deployment target, production service, monitoring setup, signing procedure or release pipeline is established by the inspected repository files. Do not infer one from the presence of Android build configuration or v1.0.0 release notes.