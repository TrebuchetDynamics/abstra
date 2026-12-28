# Local operations runbook

## Scope

This runbook covers local development and test operation only. The repository provides a Flutter mobile application, but the inspected files do not define a production deployment, service health check, backup service or release pipeline. Do not use these steps as production procedures.

## Prerequisites

- Flutter SDK compatible with the Dart constraint in `pubspec.yaml` (`>=3.2.0 <4.0.0`).
- Android SDK for Android builds and device runs. The release notes identify Android API 21+ for the v1.0.0 APK.

## Run locally

From the repository root:

```sh
flutter pub get
flutter run
```

Expected signal: Flutter launches the app on the selected target. Startup initializes SQLite and installs bundled curriculum packs before the app UI starts (`lib/main.dart`). A startup failure can prevent the app from opening; the repository does not document an automatic recovery procedure.

## Preview the Spanish interface

`flutter pub get` generates the Dart bindings from both catalogs. Run `flutter gen-l10n` after editing an ARB file.

```sh
flutter run --debug --dart-define=ABSTRA_SPANISH_PREVIEW=true
flutter test --concurrency=2 --dart-define=ABSTRA_SPANISH_PREVIEW=true test/l10n test/features/search test/features/practice
```

Open Settings → Language and select Español. To follow the device again, choose Ajustes → Idioma → Sistema. The preview includes the interface, search labels, three translated concepts and 11 exercises. Open Abstracción to try the pilot. Untranslated content falls back to English and logs the item ID. The five legacy features remain in English. Without the flag or outside debug mode, only System and English appear, and both use English until phase 6.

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

Expected signal: the test runner reports that all tests passed. See `test-plan.md` for coverage and known limits. This command can resolve project dependencies as part of Flutter tooling when needed.

## Local data and recovery limits

The app stores `ergo_main.db` in the application documents directory by default. Keep this file intact. No manual backup, restore or downgrade procedure is provided. Database migrations run when the app opens an older schema. Use the [disposable schema 8 fixture](test/fixtures/schema_8.sql) to test upgrades and recovery. If a pack update rolls back, the app can keep using the installed version and retry on next launch. Check the pack version and validation errors before troubleshooting translation coverage.

## Release and production operation

No deployment target, production service, monitoring setup, signing procedure or release pipeline is established by the inspected repository files. Do not infer one from the presence of Android build configuration or v1.0.0 release notes.