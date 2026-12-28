# Technical specification

## Current application boundary

The project is a Flutter mobile application. `lib/main.dart` initializes `DatabaseService`, installs bundled curriculum packs, and then starts the Riverpod application. `lib/core/router/app_router.dart` defines navigation. The README lists Riverpod, SQLite (`sqflite`) and GoRouter as core technologies.

## Local data and startup

`DatabaseService` opens `ergo_main.db` in the application documents directory unless a path is supplied. Its schema version is 8. The database contains quiz-era tables and learning tables for concepts, relationships, exercises, mastery, review history and installed content-pack metadata. Upgrade steps are conditional on the prior schema version. Keep migrations additive and preserve existing user data; no rollback procedure is evidenced.

On startup, `BundledCurriculumBootstrapper` loads the Core Reasoning and Controlled Language packs. It installs a pack when its installed version differs from the bundled manifest version. `installContentPack` applies content changes in a SQLite transaction. This describes the inspected worktree, which contains uncommitted implementation; it does not establish release or approval status for those features.

## Learning state

The current code records a review and its updated concept mastery in one database transaction (`DatabaseService.recordReview`). `LearningEngine.submitReview` obtains current mastery, applies `MasteryScheduler`, and saves both values. Exercise/concept links support selecting exercises for a concept. These are observed implementation details, not approved product requirements.

## Network boundary

The release notes state that internet access is only needed to download quiz packs. The storefront provider uses an injected HTTP client for catalog access. Offline behavior of all current screens and failure behavior during downloads require runtime coverage; see `test-plan.md`.

## Compatibility and failure behavior

- Database upgrades are implemented in `DatabaseService._onUpgrade`; migration tests should cover supported historical versions and preserve existing quiz data.
- Pack installation validates that content items belong to the manifest pack and then writes within a transaction.
- Review recording rejects a response whose concept ID does not match the supplied mastery record.
- A failed startup, migration or pack installation has no documented user-facing recovery or data-restore process.

## Planned design

No accepted future design or rollout plan was found in the inspected repository. The uncommitted learning and content work remains outside declared approved scope until the open question in `PRD.md` is resolved.