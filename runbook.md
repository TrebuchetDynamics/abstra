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
flutter test --concurrency=2 --dart-define=ABSTRA_SPANISH_PREVIEW=true test/l10n test/features/search
```

Open Settings → Language and select Español. To follow the device again, choose Ajustes → Idioma → Sistema. The preview changes the interface and search labels. Course content and the five legacy features remain in English. Without the flag or outside debug mode, only System and English appear, and both use English until phase 6.

## Run tests

```sh
flutter test --concurrency=2
```

Expected signal: the test runner reports that all tests passed. See `test-plan.md` for coverage and known limits. This command can resolve project dependencies as part of Flutter tooling when needed.

## Local data and recovery limits

The app stores `ergo_main.db` in the application documents directory by default. No supported backup, restore or database rollback command is documented. Do not delete this file as a troubleshooting step: it contains user learning data. Database migrations run when the app opens a database with an older schema version. Test migrations with disposable fixtures before any release; no rollback guarantee is established.

## Release and production operation

No deployment target, production service, monitoring setup, signing procedure or release pipeline is established by the inspected repository files. Do not infer one from the presence of Android build configuration or v1.0.0 release notes.