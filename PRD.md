# Product requirements

## Product

Ergo is an offline-first mobile learning application. The v1.0.0 release notes describe multiple-choice quizzes, local SQLite storage, downloadable quiz packs, analytics, audio feedback, onboarding and system dark mode. This record captures that released scope. It does not approve the uncommitted concept-learning work in the current worktree.

## Users and problem

The release materials position the app for people who want to learn without a continuous internet connection. They do not define user segments or a research-backed problem statement.

Open question: What is the active product objective after v1.0.0, and is the uncommitted concept-learning/content-pack work an accepted baseline? (default: preserve that work and do not treat it as approved scope.) See [BLK-20261005-002](BLOCKERS.md#blk-20261005-002--confirm-the-active-product-objective-and-dirty-feature-baseline).

## Released product goals

The following goals are evidenced by `RELEASE_NOTES.md` for v1.0.0. They describe release scope, not a new roadmap:

- Provide multiple-choice quizzes with three difficulty modes and three speed modes.
- Keep learning data in local SQLite storage. Internet access is needed to download quiz packs.
- Let users browse and download quiz packs from a catalog.
- Present activity, performance, category and streak analytics.
- Provide audio feedback, first-launch onboarding and system-following dark mode.

## Constraints and boundaries

- The README identifies Flutter, Riverpod, SQLite (`sqflite`) and GoRouter.
- The current app initializes a local database before starting the Flutter UI (`lib/main.dart`).
- The current release record says Android API 21+ for the downloadable APK.
- The active product objective beyond v1.0.0 is unknown. Do not infer approval from implementation alone.

## Acceptance and verification

The v1.0.0 release notes report 60 automated tests. That historical count is not a current test result. The current repository test suite was executed during the documentation pass; see `test-plan.md` for its scope and limitation. This does not establish product acceptance for uncommitted work.

## Non-goals

No post-v1.0.0 feature roadmap, user research, success metric, service operation, or approval of the uncommitted learning features is established by the available release record.