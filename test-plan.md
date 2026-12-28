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
- Build a release APK with the preview define deliberately set. Confirm Android advertises only English. On a Spanish device verify English onboarding, library and Settings, with only System and English in the picker. When enabling Spanish in release, update the release expectations and Android configuration together.

## Phase 2b storage and practice checks

- [Session stability](test/features/practice/session_stability_test.dart) uses a disposable database with the real plan and controller providers. Answer the first question, refresh the source and advance. Check that the original second question appears and each answer is recorded once per primary concept.
- [Language switches](test/features/practice/practice_language_switch_test.dart) exercise the router, repositories and session providers together. Inspect typed text and the cursor, confidence, selected and ordered choices, graph labels, causal diagrams, feedback and multi-concept grading. Check System and explicit choices, including the release policy on an `es-MX` device.
- [Offline notices](test/features/settings/offline_license_test.dart) compare the license bytes against `LICENSE` and open the MIT notice and Flutter’s package license page in both languages.
- [Foreign keys](test/core/database_foreign_keys_test.dart) verifies the declarations and disabled enforcement. [Upgrade tests](test/core/schema_8_upgrade_test.dart) compare every original column across all 13 tables of an on-disk schema 8 fixture. Check old quiz and review data again after pack refresh, retirement, reactivation and reopening. One test deliberately aborts the name backfill and verifies rollback before retrying. Its SQLite diagnostic is expected.
- [Retirement tests](test/core/retired_content_test.dart) cover the library, planner, practice, search, graph, skill tree, prerequisites and progress. Historical names and mastery remain available after removal and reactivation.
- [Overlay validation](test/core/content_overlay_test.dart) requires every pilot ID, matching source hashes, distinct labels, unchanged answer identities and valid diagrams. [Installation tests](test/core/overlay_installation_test.dart) interrupt writes after source changes, check the previous version and retry. Test missing and stale fallback with logged IDs.
- For the historical PR 3 Android update check, answer one question on the schema 8 release and install the new APK over it on a disposable device. Verify the existing review and mastery. Start a new daily session, record the first two planned topics, answer once and wait for refresh. Check the explanation, then advance and verify the second topic and a single added review.

## Risk-based scenarios

| Existing coverage | Evidence in the suite |
| --- | --- |
| Quiz attempt survives database reopen and a version-3 upgrade | [Persistence](test/core/database_service_test.dart) and [migration fixture](test/core/database_migration_preserves_history_test.dart) |
| Bundled packs parse and install into SQLite | [Loader](test/core/bundled_content_pack_loader_test.dart), [bootstrapper](test/core/bundled_curriculum_bootstrapper_test.dart) and [installation](test/core/content_pack_installation_test.dart) |
| Reviews update mastery and schedule the next review | [Learning engine](test/core/learning_engine_test.dart) and [scheduler](test/core/mastery_scheduler_test.dart) |
| Archived daily session mix, settings and practice | [Daily](test/features/daily/) and [practice](test/features/practice/) |
| Search, graph, analytics, quiz and storefront behavior | [Feature tests](test/features/) including [failed downloads](test/features/storefront/storefront_failed_download_test.dart) |

## PR 4 playable gym

| Check | Evidence and expected behavior |
| --- | --- |
| Data retention | Run the [schema 8](test/core/schema_8_upgrade_test.dart) and [schema 9](test/core/schema_9_upgrade_test.dart) fixtures through schema 10. Reopen and compare populated tables, retired content, overlays, review names, mastery and quiz data. Force a late DDL failure, verify rollback and retry. |
| Generation | [2,000 seeds per station and level](test/core/drills/puzzles_test.dart) cover 80,000 cases. Recompute values and tolerance edges, check shortcuts and factors, validate every running total and exact division, and check varied starting examples and six distinct, balanced, unseen classifications. Exercise all 14 rules and [40 claims](#claim-fixtures). |
| Progress | [Repository and draft tests](test/core/drills/workout_repository_test.dart) cover placement, level bounds and pass resets, repeated opens, simultaneous Commit and Next, stale input, ordered resumption, incomplete answers, separate practice slots, claim rotation, all eight probes, a single strategy nudge, midnight and extra workouts. |
| Interaction | [Workout tests](test/features/workout/workout_test.dart) run the real app with a disposable SQLite database. Block outgoing HTTP, finish seven rounds in English and Spanish, and separately switch languages mid-answer. Repeat both workouts using only accessibility actions. Check fast keypad taps within a single frame and an immediate commitment. Check the welcome path, saved state, reveal order, screen reader labels, adjustable wheels, numeric editing, tap-to-skip and one completed workout. |
| Layout | Load the bundled Inter font at 360 × 640 dp with status and navigation insets. At default scale, no page scroll during a drill. At 200%, reach every control. Include the nine-operation replay, six worked trials, eight probes, dark mode and reduced motion. Check both navigation styles and absence of legacy routes. |
| Launch and motion | Sample the bottom tab and the workout action during launch and on return to Today. Both must stay above the navigation bar. Check the Android route durations in both directions, at most 300 ms or zero with reduced motion. On Android 12 and later, also sample the first visible tab bounds as the native splash leaves. |
| Feedback | [Regional and feedback tests](test/features/workout/feedback_and_numbers_test.dart) cover Mexico and Spain, preserved fractional zeros, contrast, persisted preferences, distinct haptics and exactly one optional result sound. Verify real-device output separately. |

## Checks after PR 4 approval

- **PR 5.** Verify all 24 bilingual Audit items, about one in four sound, one root error in each flawed answer, pending review and the corrected dependent-step reveal. Check the two curated concept slots, explicit opt-in, no metadata before commitment, Guess probability, the new Library flow, mastery-based selection and 14-day exclusion. Compare correct answers at 5 seconds and 5 minutes across confidence ratings.
- **Calibration and Progress.** Compare Brier backfill to new ratings, including missing and multi-concept ratings. A correct 75% answer contributes 0.0625 and a miss contributes 0.5625. Check 19 versus 20 answers, ability averages and the weakest-concept actions.
- **Spanish content and harder exercises.** Require every overlay, matching hashes, distinct choice labels and human review. Check the 40% longest-answer limit per language, new difficulty coverage, standalone recall and item-specific checklists.

## Claim fixtures

Each listed counterexample must pass the round for its claim. Use whole numbers unless the claim narrows the domain.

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
| 3n > n² for n ≥ 1 | 3 |
| n² has the same last digit as n | 2 |
| An even digit sum implies n is even | 11 |
| 2n + 1 is prime for n ≥ 1 | 4 |
| n² + 1 is prime for even n ≥ 2 | 8 |
| n² + 2 is prime for odd n | 5 |
| Odd n and n + 6 are coprime | 3 |
| For prime n ≥ 5, n + 2 or n + 4 is prime | 23 |
| 25 never divides n² + 1 | 7 |
| Reversing a two-digit number commutes with squaring | 14 |

Test each true claim over its supported range. Include n² + n being even, the sum of the first n odd numbers being a square, and squares never ending in 2, 3, 7 or 8. Verify that 6 divides n³ − n, that 6 dividing n² implies 6 divides n, and that the product of four consecutive whole numbers plus one is a square. Finally check that 24 divides p² − 1 for primes p ≥ 5 and 30 divides n⁵ − n.

The ten new true cases cover consecutive sums, digit sums modulo 3, coprime neighbors, even squares modulo 4, products between consecutive squares, odd squares modulo 8, odd powers of 2 modulo 3, fourth powers modulo 5, four consecutive factors modulo 24 and odd fourth powers modulo 16. Check each [proof and input range](lib/core/drills/claim.dart).

## Device and release checks

Install over a populated schema 9 fixture. Compare the original database rows after upgrade and after exercise. With three-button and gesture navigation, check that the entire primary button is in the safe area. Play three complete workouts as a strong player, a weak player and with interruptions. Record launch taps and seconds, minutes to completion, levels, friction and fixes. Distinguish automated input and emulation overhead from human thinking time.

Run the complete workout with TalkBack semantics enabled in each language. Check focus order, spoken labels, no early answer in the semantics tree, 48 dp touch targets, dark mode, reduced motion, and a 360 dp viewport at 200% text scale. Report observations in words. Verify an installed Android update keeps progress. Human reviewers must clear all pending Spanish items before final acceptance.

Phase 1 ran no device, TalkBack, bilingual workout or blocked-network session. The historical quiz and storefront tests cannot confirm those outcomes. Use disposable fixtures for migrations and preserve every user's `ergo_main.db`.
