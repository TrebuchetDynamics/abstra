# Abstra roadmap

The [bilingual mental gym](PRD.md) is the active objective. Use one branch and one PR per phase, run the [three gates](test-plan.md#every-pull-request) and stop for review. Never push to `main` or merge your own PR. Report UI states in text only.

## Phase 1 — Baseline

- [x] **ABSTRA-001** Record the owner's acceptance of the concept-learning and content-pack baseline at `8939b72`. Resolve [BLK-20261005-002](BLOCKERS.md#blk-20261005-002--confirm-the-active-product-objective-and-dirty-feature-baseline). Leave BLK-20261005-001 open and `AGENTS.md` untouched.
- [x] Verify the [eight findings and content counts](spec.md#verified-baseline). Record [test, format and analysis results](test-plan.md#phase-1-baseline), including existing failures.
- [ ] Review the baseline PR before beginning phase 2.

## Next after review

### Phase 2 — Language foundation

- [ ] Add `gen-l10n`, paired English and Spanish ARBs, localized labels and a check for hardcoded user-facing text. Include errors, semantics, date and chart labels, native resources and image text. All new interface text needs both languages from this phase onward.
- [ ] Support immediate System, English and Español changes, Android per-app languages, regional numeric input and accent-insensitive search. Keep Spanish debug-only through phase 5.
- [ ] Migrate a populated schema-8 fixture without losing progress. Load versioned, hashed translation overlays using the same source IDs and choice identities. Test pack upgrades, language changes, localized display and stable grading.

## Later phases in order

- [ ] **3. Real training.** Rank by mastery and history, enforce the 14-day preference and first-day rules, and test deterministic seven-round planning. Remove speed and confidence effects on mastery. Migrate existing rated reviews to Brier scores and test the 20-answer threshold.
- [ ] **4. The gym.** Open on Today. Add four-tab navigation, 5/7/10 sizes, preference migration, immediate round saves, same-day resume, a finite finish and completion-based streaks. Hide legacy quiz and store entry points while preserving their code and data.
- [ ] **5. Stations.** Add Estimate, Hold, Find the rule, Break the claim and Audit in that order. Include individual practice, level changes, dedicated drill records, seeded tests and an authored Audit pack with at least 40 items.
- [ ] **6. Spanish content.** Write `docs/glossary-es.md` first, then translate concepts and exercises in batches of about 50. Adapt Controlled Language, include Audit, validate every overlay and list pending reviews in the PR. Enable Spanish at 100% coverage. From here on, ship content changes in both languages.
- [ ] **7. Heavier weight.** Improve distractors and explanations, enforce the 40% length limit per language, add 60+ level-4 and 30+ level-5 exercises across 30+ concepts, and test specific checklists and `recall_first`.
- [ ] **8. Progress and polish.** Lead with abilities, calibration, levels and three trainable weak concepts. Finish onboarding, offline and bilingual workout tests, TalkBack and layout checks. Verify human review of all Spanish items. Update the README, PRD, spec, test plan and release notes.

## Done

These historical quiz tasks follow the statuses in [`goals.json`](goals.json). They belong to the [v1 scope](PRD.md#released-product-goals). The checks for the gym are tracked separately above.

- [x] **V1A-01** Prove quiz activity appears in analytics after a session.
- [x] **V1A-02** Verify analytics empty and filtered states in an app-level check.
- [x] **V1D-01** Prove quiz progress persists across app restart.
- [x] **V1D-02** Verify upgrade preserves existing quiz history.
- [x] **V1P-01** Prove catalog browsing and pack download in a user-flow test.
- [x] **V1P-02** Verify download failure leaves installed pack data intact.
- [x] **V1Q-01** Prove released quiz modes in a user-flow test.
- [x] **V1Q-02** Verify quiz timeout and offline behavior in an app-level check.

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
