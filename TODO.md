# TODO

## Blocked / Needs decision

- [ ] **ABSTRA-001 — Confirm the active product objective and feature baseline.** State the current product/release objective and confirm whether the existing uncommitted concept-learning/content-pack work is the authorized baseline, or link an accepted plan/task that defines both. Scope: selecting an implementation or acceptance task for that work; preserve all current changes. Acceptance: an authoritative objective and baseline are recorded, then the next missing acceptance check is selected after ownership is refreshed. Blocker: [BLK-20261005-002](BLOCKERS.md#blk-20261005-002--confirm-the-active-product-objective-and-dirty-feature-baseline).

## Now

- [ ] **V1Q-01 — Prove released quiz modes in a user-flow test.** Goal: `V1-QUIZ`. Payoff: confirm released quiz modes work as users encounter them. Source: [PRD](PRD.md#released-product-goals), `lib/features/quiz/`, `test/features/quiz/`. Scope: add or run an app-level user flow for the released quiz modes; do not qualify unrelated uncommitted learning features. Acceptance: the user-flow check observes quiz setup, answer submission and a completed result. Ownership: unclaimed. Dependencies: none.
- [ ] **V1D-01 — Prove quiz progress persists across app restart.** Goal: `V1-LOCAL-DATA`. Payoff: protect user learning data in local storage. Source: [PRD](PRD.md#released-product-goals), `lib/core/database/database_service.dart`, `test/core/database_service_test.dart`. Scope: verify persisted quiz data across database reopen with a focused integration check. Acceptance: a saved attempt can be read after reopening the database. Ownership: unclaimed. Dependencies: none.
- [ ] **V1P-01 — Prove catalog browsing and pack download in a user-flow test.** Goal: `V1-PACKS`. Payoff: verify the released catalog-to-install path. Source: [PRD](PRD.md#released-product-goals), `lib/features/storefront/`, `test/features/storefront/`. Scope: add or run an app-level flow with a controlled catalog response; do not contact a live service. Acceptance: a catalog item becomes installed and available locally. Ownership: unclaimed. Dependencies: none.

- [ ] **V1A-01 — Prove quiz activity appears in analytics after a session.** Goal: `V1-ANALYTICS`. Payoff: ensure users can inspect activity after learning. Source: [PRD](PRD.md#released-product-goals), `lib/features/history/`, `test/features/history/`. Scope: verify a completed quiz appears in the analytics view. Acceptance: the view shows the persisted activity for the created attempt. Ownership: unclaimed. Dependencies: none.

## Next

- [ ] **V1Q-02 — Verify quiz timeout and offline behavior in an app-level check.** Goal: `V1-QUIZ`. Payoff: verify quiz use does not depend on network access. Source: [PRD](PRD.md#released-product-goals), [test plan](test-plan.md#risk-based-scenarios). Scope: test the quiz timeout and local-content path without a live network. Acceptance: timeout has the expected result and an installed quiz remains usable offline. Ownership: unclaimed. Dependencies: V1Q-01.

- [ ] **V1P-02 — Verify download failure leaves installed pack data intact.** Goal: `V1-PACKS`. Payoff: preserve local learning content when a download fails. Source: [spec](spec.md#network-boundary), `lib/features/storefront/`, [test plan](test-plan.md#risk-based-scenarios). Scope: simulate a failed catalog/download request without network access. Acceptance: previously installed content remains queryable and failure state is observable. Ownership: unclaimed. Dependencies: V1P-01.
- [ ] **V1A-02 — Verify analytics empty and filtered states in an app-level check.** Goal: `V1-ANALYTICS`. Payoff: ensure analytics remains understandable with no matching history. Source: [PRD](PRD.md#released-product-goals), `lib/features/history/`, [test plan](test-plan.md#risk-based-scenarios). Scope: check empty and category-filtered user states. Acceptance: no-data and filtered views match their observable expected states. Ownership: unclaimed. Dependencies: V1A-01.

## Done


- [x] **V1D-02 — Verify upgrade preserves existing quiz history.** Goal: `V1-LOCAL-DATA`. Completed with `test/core/database_migration_preserves_history_test.dart`; the test upgrades a version 3 fixture and confirms the stored attempt values remain queryable.

## Goal coverage

<!-- goals:coverage:begin -->

Generated from `goals.json` by `goals.py render`. `met` requires an executed, passing check.

| Goal | Status | Evidence | Task |
| --- | --- | --- | --- |
| V1-QUIZ: Provide the released multiple-choice quiz modes | met | executed `flutter test --concurrency=2` → pass; executed `flutter test --no-pub --concurrency=2` → pass; executed `flutter test --no-pub test/features/quiz/quiz_screen_test.dart` → pass; executed `git diff --check` → pass | — |
| V1-LOCAL-DATA: Keep learning data available in local SQLite storage | met | executed `dart format test/core/database_migration_preserves_history_test.dart` → pass; executed `flutter test --concurrency=2` → pass; executed `flutter test --no-pub --concurrency=2` → pass; executed `flutter test --no-pub test/core/database_migration_preserves_history_test.dart` → pass; executed `flutter test test/core/database_service_test.dart` → pass; executed `git diff --check` → pass | — |
| V1-PACKS: Browse and download quiz packs from a catalog | met | executed `dart format test/features/storefront/storefront_failed_download_test.dart` → pass; executed `flutter test --concurrency=2` → pass; executed `flutter test --no-pub --concurrency=2` → pass; executed `flutter test --no-pub test/features/storefront/storefront_failed_download_test.dart` → pass; executed `flutter test --no-pub test/features/storefront/storefront_screen_test.dart` → pass; executed `git diff --check` → pass; executed `python ~/.hermes/shared-skills/repo-docs/scripts/goals.py validate /home/xel/git/trebuchet-dynamics/abstra` → pass | — |
| V1-ANALYTICS: Present learning activity, performance and streak analytics | met | executed `dart format test/features/history/history_empty_filtered_persisted_flow_test.dart` → pass; executed `flutter test --concurrency=2` → pass; executed `flutter test --no-pub --concurrency=1 test/features/history/history_persisted_flow_test.dart` → fail; executed `flutter test --no-pub --concurrency=2` → pass; executed `flutter test --no-pub test/features/history/history_empty_filtered_persisted_flow_test.dart` → pass; executed `flutter test --no-pub test/features/history/history_persisted_flow_test.dart` → pass; executed `flutter test --no-pub test/features/history/history_screen_test.dart && flutter test --no-pub test/features/history/providers/history_provider_test.dart` → pass; executed `git diff --check` → pass; executed `python ~/.hermes/shared-skills/repo-docs/scripts/goals.py validate /home/xel/git/trebuchet-dynamics/abstra` → pass | — |

<!-- goals:coverage:end -->
