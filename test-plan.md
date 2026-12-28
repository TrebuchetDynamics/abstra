# Abstra test plan

## Every pull request

Run all three commands from the repository root. Capture each exit status and its full output in the PR, including any failures. A nonzero result from one command must not skip the next command.

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test --concurrency=2
```

From phase 2a onward, all three commands must exit 0 on every PR. The phase 1 diagnostics below are historical.

## Phase 1 baseline

The run on 2026-12-28 started from a clean `8939b72` checkout on Linux with Flutter 3.47.9 (framework `c197ca5199`) and Dart 3.13.7. The earlier 135-test record describes a different snapshot.

| Command | Exit | Observed result |
| --- | ---: | --- |
| `dart format --output=none --set-exit-if-changed lib test` | 1 | `Changed lib/features/history/providers/history_provider.dart` followed by `Formatted 117 files (1 changed) in 0.18 seconds.` |
| `flutter analyze` | 1 | One warning and one info item. `2 issues found. (ran in 3.9s)` |
| `flutter test --concurrency=2` | 0 | `00:18 +144: All tests passed!` |

The formatter reported a difference without writing the file. Both analyzer diagnostics concern pre-existing tests.

```text
warning • The '!' will have no effect because the receiver can't be null. Try removing the '!' operator • test/features/history/history_empty_filtered_persisted_flow_test.dart:70:51 • unnecessary_non_null_assertion
   info • Use 'const' with the constructor to improve performance. Try adding the 'const' keyword to the constructor invocation • test/features/storefront/storefront_failed_download_test.dart:29:7 • prefer_const_constructors
```

During analysis Flutter added exclusions to `analysis_options.yaml` and resolved four transitive packages in `pubspec.lock` (`matcher`, `meta`, `test_api`, `vector_math`). Tests ran with that resolution. Both files were restored after the run. No dependency, configuration or application change is included in phase 1.

The [technical audit](spec.md#verified-baseline) also examined both packs and exercised the planner, scheduler and calibration logic with fixed inputs. Those probes are separate from the 144 tests.

## Phase 2a interface checks

The [first cleanup commit](https://github.com/TrebuchetDynamics/abstra/commit/b864b1cd57e884904a4442dd012c31b14d9052c4) cleared the three findings. Formatting reported 117 files with 0 changes, analysis found no issues and all 144 baseline tests passed.

- Run the [catalog tests](test/l10n/catalog_test.dart) against both ARBs and both pack manifests. Missing keys, mismatched ICU arguments or unmapped terms fail the suite. The [widget guard](test/l10n/hardcoded_text_test.dart) checks literals including interpolation, accessibility text and indirect messages. It skips generated localization code and five legacy feature directories.
- Check [System and explicit language choices](test/l10n/language_test.dart), saved preferences, live changes on the same route, accent-insensitive search and a [text-free launch](test/features/splash/splash_screen_test.dart). Repeat with the [preview flag](runbook.md#preview-the-spanish-interface).
- Check [13 Spanish routes](test/l10n/spanish_layout_test.dart) with disposable fixtures, dark mode, reduced motion, a 360 dp width and 200% text size. This tests layout and controls. Full workout semantics and human review remain later gates.
- Build a release APK with the preview define deliberately set. Confirm Android advertises only English. On a Spanish device verify English onboarding, library and Settings, with only System and English in the picker. In phase 6 update the release expectations and Android configuration together.

## Phase 2b storage and practice checks

- [Session stability](test/features/practice/session_stability_test.dart) uses a disposable database with the real plan and controller providers. Answer the first question, refresh the source and advance. Check that the original second question appears and each answer is recorded once per primary concept.
- [Language switches](test/features/practice/practice_language_switch_test.dart) exercise the router, repositories and session providers together. Inspect typed text and the cursor, confidence, selected and ordered choices, graph labels, causal diagrams, feedback and multi-concept grading. Check System and explicit choices, including the release policy on an `es-MX` device.
- [Offline notices](test/features/settings/offline_license_test.dart) compare the license bytes against `LICENSE` and open the MIT notice and Flutter’s package license page in both languages.
- [Foreign keys](test/core/database_foreign_keys_test.dart) verifies the declarations and disabled enforcement. [Upgrade tests](test/core/schema_8_upgrade_test.dart) compare every original column across all 13 tables of an on-disk schema 8 fixture. Check old quiz and review data again after pack refresh, retirement, reactivation and reopening. One test deliberately aborts the name backfill and verifies rollback before retrying. Its SQLite diagnostic is expected.
- [Retirement tests](test/core/retired_content_test.dart) cover the library, planner, practice, search, graph, skill tree, prerequisites and progress. Historical names and mastery remain available after removal and reactivation.
- [Overlay validation](test/core/content_overlay_test.dart) requires every pilot ID, matching source hashes, distinct labels, unchanged answer identities and valid diagrams. [Installation tests](test/core/overlay_installation_test.dart) interrupt writes after source changes, check the previous version and retry. Test missing and stale fallback with logged IDs.
- For an Android update check, answer one question on the schema 8 release and install the new APK over it on a disposable device. Verify the existing review and mastery. Start a new daily session, record the first two planned topics, answer once and wait for refresh. Check the explanation, then advance and verify the second topic and a single added review.

## Risk-based scenarios

| Existing coverage | Evidence in the suite |
| --- | --- |
| Quiz attempt survives database reopen and a version-3 upgrade | [Persistence](test/core/database_service_test.dart) and [migration fixture](test/core/database_migration_preserves_history_test.dart) |
| Bundled packs parse and install into SQLite | [Loader](test/core/bundled_content_pack_loader_test.dart), [bootstrapper](test/core/bundled_curriculum_bootstrapper_test.dart) and [installation](test/core/content_pack_installation_test.dart) |
| Reviews update mastery and schedule the next review | [Learning engine](test/core/learning_engine_test.dart) and [scheduler](test/core/mastery_scheduler_test.dart) |
| Current daily session mix, settings and practice | [Daily](test/features/daily/) and [practice](test/features/practice/) |
| Search, graph, analytics, quiz and storefront behavior | [Feature tests](test/features/) including [failed downloads](test/features/storefront/storefront_failed_download_test.dart) |

## Required coverage for later phases

These are acceptance checks to add or perform. The baseline run does not establish them.

| Phase | Checks and expected results |
| --- | --- |
| 3–5 · Upgrades | Exercise each subsequent migration from the populated schema 8 fixture and the previous version. Also test a fresh install, pack refresh, rollback and reopening. |
| 6 · Overlays | Expand the required pilot IDs to every source record in every pack. List pending reviews and verify that adapted language exercises retain the intended answer and plausible distractors. |
| 3 · Selection | With a fixed clock and seed, confirm rising and falling difficulty, 14-day exclusion with fallback, least recent use and domain tie-breaking. Check the weakest exposed concept, a fresh profile, limited choices, deterministic plans and seven Standard rounds. |
| 3 · Scores | Compare correct answers at 5 seconds and 5 minutes, including typed explanations. Vary confidence on both passes and misses. Mastery must be identical. Compare Brier backfill with new ratings, skipping nulls. A correct 75% rating contributes 0.0625 and a miss contributes 0.5625. Check 19 versus 20 rated answers and multi-concept submissions. |
| 4 · Workout | Verify 5/7/10 migration, round order and fallback, same-day restart, exactly one save per completed round, no premature reveal, completion and streak behavior. Confirm legacy navigation is gone and old data remains readable. |
| 5 · Stations | Test Mexican and Spanish number formats and the retry on ambiguous input. Check thousands of seeds per level, repeatability, level bounds and pass/miss transitions. Verify [estimate tolerances](spec.md#stations), exact positive Hold totals, unseen balanced triples, [claim fixtures](#claim-fixtures) and free retries outside the domain. Validate Audit counts, domains, first errors and sound answers. |
| 7 · Content | Enforce the [length audit](spec.md#pack-audit) at ≤40% separately per language. Check difficulty additions and concept coverage. Exercise recall text and “I don't know”, every checklist combination, and delayed feedback. Review distractors for meaning and agreement clues. |
| 8 · Full experience | Exercise onboarding and a complete seven-round workout in each language with networking blocked. Include a mid-workout switch and verify position, saved progress and language consistency. Check ability averages, calibration, station levels and three weakest-concept actions. |

## Claim fixtures

In phase 5 each listed counterexample must pass the round for its claim. Use whole numbers unless the claim narrows the domain.

| False claim | Counterexample |
| --- | ---: |
| n² > n | 0 and 1 |
| Doubling raises the digit sum | 5 |
| n! + 1 is prime for n ≥ 1 | 4 |
| A digit sum divisible by 7 implies n is divisible by 7 | 16 |
| n² − n + 11 is prime for n ≥ 1 | 11 |
| If 12 divides n², then 12 divides n | 6 |
| Every n ≥ 1 is the sum of three squares, allowing 0² | 7 |
| At least one of 6n − 1 and 6n + 1 is prime for n ≥ 1 | 20 |
| For prime n, 2ⁿ − 1 is prime | 11 |
| For prime n, 3ⁿ − 2ⁿ is prime | 7 |
| n² + n + 41 is prime for n ≥ 0 | 40 |
| The square of a number made of n ones is a palindrome | 10 |

Test each true claim over its supported range. Include n² + n being even, the sum of the first n odd numbers being a square, and squares never ending in 2, 3, 7 or 8. Verify that 6 divides n³ − n, that 6 dividing n² implies 6 divides n, and that the product of four consecutive whole numbers plus one is a square. Finally check that 24 divides p² − 1 for primes p ≥ 5 and 30 divides n⁵ − n.

## Device and release checks

Run the complete workout with TalkBack semantics enabled in each language. Check focus order, spoken labels, no early answer in the semantics tree, 48 dp touch targets, dark mode, reduced motion, and a 360 dp viewport at 200% text scale. Report observations in words. Verify an installed Android update keeps progress. Human reviewers must clear all pending Spanish items before final acceptance.

Phase 1 ran no device, TalkBack, bilingual workout or blocked-network session. The historical quiz and storefront tests cannot confirm those outcomes. Use disposable fixtures for migrations and preserve every user's `ergo_main.db`.
