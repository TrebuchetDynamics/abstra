# Abstra technical specification

## Verified baseline

Phase 1 inspected the accepted [`8939b72` snapshot](https://github.com/TrebuchetDynamics/abstra/commit/8939b721aebd35cd74bcf6a41c5cef78d35353be) on 2026-12-28. Local and remote `main` matched. This section describes that snapshot. The remaining sections specify the [approved changes](PRD.md) for later phases.

### Runtime and storage

[`main.dart`](lib/main.dart) opens the local database, installs bundled curriculum and starts the Riverpod app. [GoRouter](lib/core/router/app_router.dart) starts at `/splash`, sends new users through onboarding and maps `/` to `ConceptLibraryScreen`. The [navigation bar](lib/core/ui/main_layout.dart) offers Concepts, Packs, Analytics and Settings. Legacy routes include `/quiz-library`, `/category/:id`, `/quiz/:subjectId` and `/storefront`.

[`DatabaseService`](lib/core/database/database_service.dart) opens `ergo_main.db` in the application documents directory by default. SQLite schema 8 contains quiz data, concepts, relationships, exercises, concept links, mastery, review history and pack metadata. [`LearningEngine`](lib/core/learning/learning_engine.dart) applies the scheduler. `recordReview` writes a review and its matching concept mastery in one transaction. [Practice](lib/features/practice/practice_session_controller.dart) submits one review per distinct primary concept. A multi-concept answer can therefore create several history rows.

[`BundledCurriculumBootstrapper`](lib/core/content/bundled_curriculum_bootstrapper.dart) loads both manifests and compares installed versions. `installContentPack` validates pack ownership, updates rows by ID, inserts missing rows, refreshes links and removes stale pack items in a transaction. A second translation pack with the same IDs would overwrite source data. Separate translated IDs would split progress.

### Findings at the baseline

| Finding | Evidence at the baseline |
| --- | --- |
| 1. Exercise difficulty | [`DailySessionPlanner.choose`](lib/features/daily/daily_session_planner.dart) sorts by unused first domain, ascending difficulty, then ID. Exposure and due date affect eligibility. The four skill scores do not affect the chosen difficulty. With only Abstraction due, mean scores of 0 and 1 both selected `abstraction_software_001` at level 1. |
| 2. Repetition | `addSpecial` selects transfer, contrast and synthesis by type. `selectedIds` prevents duplicates within the plan. The [provider](lib/features/daily/daily_session_providers.dart) supplies no review history. Six of seven special items repeated in the next-day simulation below. |
| 3. Answer length | The first longest source option was correct in 117 of 153 sentence-length items (76.5%). The [pack audit](#pack-audit) defines the sample and tie handling. |
| 4. Latency | [`MasteryScheduler`](lib/core/scheduling/mastery_scheduler.dart) reduces the quality multiplier after 5 seconds to a floor of 0.55 at 120 seconds. A correct level-2 explanation from zero mastery at 75% confidence received 0.216 application credit at 5 seconds and 0.1188 at both 120 and 300 seconds. |
| 5. Confidence | Both the scheduler and [analytics](lib/features/analytics/learning_analytics.dart) average absolute errors. A single correct 75% rating produces 0.25. Confidence increases correct-answer quality and the difficulty penalty after a miss. The [screen](lib/features/analytics/learning_analytics_screen.dart) has no 20-rating threshold. |
| 6. Entry and duration | The library leads to a daily plan. Default counts of 3 new, 8 due, 4 transfer, 2 contrast and 1 synthesis request 18 activities and estimate 19 minutes. With no history, the actual plan contained 10 activities and estimated 13 minutes. |
| 7. Difficulty range | The 412 exercises span levels 1–4. Only 25 are level 4. None are level 5. |
| 8. Language | A static scan found literal text or labels in 20 UI files and six screens defining `_label`. There is no ARB catalog, app locale configuration or Android locale list. Both pack manifests declare `en`. [Search normalization](lib/features/search/universal_search_engine.dart) strips accented letters. |

The simulations called the existing Dart planner and scheduler without modifying a user database. The first plan used both packs, default settings and empty mastery at noon UTC on 2026-12-28. For the next day each primary concept from that plan had one exposure and a review date on December 30. The minutes above are planner estimates.

The [splash screen](lib/features/splash/splash_screen.dart) loads `assets/images/home-screen.png`. Text recognition found “developed by dev-Aatif” embedded in the bitmap. Move that credit to a localized label while retaining attribution. The other logo and launcher images yielded a single “E”.

### Pack audit

The [pack parser](lib/core/content/content_pack_parser.dart) loaded every exercise file referenced by the two schema-1 manifests.

| Pack | Version | Concepts | Exercises | Level 1 | Level 2 | Level 3 | Level 4 | Level 5 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [Core Reasoning](assets/packs/core-reasoning/manifest.yaml) | 0.20.0 | 50 | 352 | 14 | 142 | 174 | 22 | 0 |
| [Controlled Language](assets/packs/controlled-language/manifest.yaml) | 0.1.0 | 10 | 60 | 9 | 32 | 16 | 3 | 0 |
| Both | | 60 | 412 | 23 | 174 | 190 | 25 | 0 |

Of 297 single-choice exercises, 153 averaged at least six whitespace-delimited words per choice. Count characters in the source strings and choose the first maximum in file order for ties. This reproduces 117 correct longest choices, including 110 unique maxima. Practice shuffles the displayed choices. Uniform guessing averages 34.4% across 143 three-choice and 10 two-choice items. These figures measure the options alone.

All choices are concept IDs in 57 exercises. Exercise `domains` and `transfer_domains` contain 196 distinct slugs. Adding concept `domains` and `applications` brings the union to 212. Concept tags add a separate vocabulary of 125 distinct tags.

## Compatibility and data preservation

- Keep Flutter, Riverpod, sqflite, GoRouter, Dart package `ergo`, Android application ID `io.github.dev_aatif.ergo`, the signing setup and the MIT license with dev-Aatif's copyright. Explain any proposed dependency in its PR before adding it, including why existing packages and the SDK are insufficient.
- Never rename, delete or reset `ergo_main.db`. Use tested versioned migrations. Check both fresh installs and upgrades from populated schema 8 through each intervening version. Preserve mastery, review history, quiz attempts and answer logs across database and pack upgrades.
- Keep source IDs stable. The schema declares cascading foreign keys from history to content. A pack refresh must preserve content referenced by a learner's records. Test version changes with existing progress and verify the result after reopening.

## Language and content architecture

**Phase 2a** uses Flutter `gen-l10n` with [English](lib/l10n/app_en.arb) and [Spanish](lib/l10n/app_es.arb) ARBs. Generate the ignored Dart bindings with `flutter pub get`. Use complete ICU messages for labels, plurals, errors, semantics and tooltips. Resolve exercise and relationship types and the [domain and tag vocabulary](lib/l10n/terms.dart) through the catalog. Search folds accents and case and includes localized metadata. Display concept names for concept-ID choices and keep the original values for grading.

[LanguagePolicy](lib/l10n/language.dart) enables Spanish only in debug builds with `ABSTRA_SPANISH_PREVIEW=true`. System uses the primary device language, with Spanish for `es-*` in preview and English otherwise. Persist explicit choices under `abstra.language` and remove that preference for System. A locale change updates the existing router. Profile, release and default debug builds support only English, even on a Spanish device or with a stored Spanish choice. The Android 13+ [locale configuration](android/app/src/main/res/xml/locales_config.xml) lists only `en` until phase 6.

The [Flutter splash](lib/features/splash/splash_screen.dart) paints a text-free mark. About credits dev-Aatif, opens the full bundled [MIT notice](LICENSE) offline and links to Flutter’s package licenses. The Spanish preview identifies the translation as unofficial and keeps the original available. The five legacy feature directories listed in the [widget text check](test/l10n/hardcoded_text_test.dart) remain in English until phase 4 removes their routes and entry points.

### Active sessions

During phase 2b the daily preview continues to reflect current mastery. Opening daily or single-concept practice captures the source exercises for that visit. The controller owns the question index, shuffled or reordered source choices, response, confidence and feedback state. A saved review can refresh the preview without replacing the active plan. The view requests text by exercise ID and checks the hash against the pinned source. A language change updates that view and preserves the editable field. The daily planner still breaks ties using the English source name.

### Pack updates and schema 9

The [migration](lib/core/database/content_schema_v9.dart) adds a `retired` flag to concepts and exercises. Existing rows start active. It adds `review_history.concept_name` and fills it from the existing concept before any pack update. New reviews capture the source name at save time. An orphan left by an older version can have a null name if its source was already deleted. Foreign keys remain disabled.

The installer retires a pack’s old rows, reactivates incoming IDs in place, updates relationships, replaces translations for the incoming items and records the version in one transaction. Retired IDs keep their rows, mastery and history. Active views exclude retired concepts, their graph edges and exercises that reference them, including through distractors. History queries keep earlier observations. Progress totals count only active content. A failed update keeps the previous installed version and can retry at startup. First-install errors surface.

### Spanish overlays

[Core Reasoning 0.20.1](assets/packs/core-reasoning/manifest.yaml) lists mirrored files under `overlays.es`. Each file in [i18n/es](assets/packs/core-reasoning/i18n/es/) uses the corresponding source list key. Declare each asset directory in `pubspec.yaml`. The pilot covers three concepts and one exercise for each of the 11 types. The English sources and their IDs remain authoritative.

Each row carries `id`, `source_hash`, `review` and translated text fields. [Source hashes](lib/core/content/content_overlay.dart) cover the full parsed English storage record, including its answers. The code decodes the payload, sorts map keys recursively, preserves list order and hashes the UTF-8 JSON with SHA-256. Use the [read-only hash tool](runbook.md#verify-a-translation) when checking changes. Ordered `choice_labels` and optional `choice_diagrams` correspond to the source choices by position. A translated concept name takes precedence for a concept-ID choice. Type, difficulty, answer keys and selection limits belong in the English source.

The `concept_translations` and `exercise_translations` tables use the item ID and locale as a composite key. Repositories return localized display values while the English model remains available for grading and persistence. The [pilot test](test/core/content_overlay_test.dart) pins required IDs independently of the manifest. Missing or stale translations fall back to English in debug preview and log the item ID. Bump the owning pack version for every overlay change, including review status.

**Phase 6** requires a glossary, full coverage and valid hashes. Enable Spanish in the app and add `es` to the Android locale list together. Mark machine drafts `review: pending` and list them in the PR. Only human reviewers may mark them reviewed.

## Adaptive training and workout state

**Phase 3** uses `ConceptMastery.overallScore` (the mean of recognition, discrimination, application and transfer) as `m`. Target `clamp(1 + round(4 * m), 1, 5)`. Exclude exercises seen in `review_history` in the last 14 days when alternatives fit. Rank by target distance, least recent use, then unused domain. Supply the clock and seed so identical dated inputs produce the same plan. Require exposure for contrast and transfer and provide an introductory fallback.

Keep latency in history. Remove latency and confidence from mastery and scheduling. Compute mean Brier loss over rated answers using `(confidence - outcome)²` with outcomes 0 or 1. Backfill from rated history, skip null confidence and preserve existing skill scores. Count a single rated answer once in aggregate calibration even if it covers several concepts. Show no score below 20 ratings.

**Phase 4** moves the [workout](PRD.md#the-daily-workout) to Today. Persist the dated plan, stable item identities, seeds, position and completed results so a restart or language switch cannot replan or double-credit a round. Save a round on completion and count each finished workout day once. Migrate the total of existing [session preferences](lib/features/daily/daily_session_preferences.dart) to the nearest of 5, 7 and 10. Default to 7 when no preferences exist.

## Stations

**Phase 5** introduces regional numeric input. Parse and format `1,234.5` in Mexico and `1.234,5` in Spain. Ask again without consuming a try when input is ambiguous.

Put deterministic generators and checkers in `lib/core/drills/` without Flutter imports. Key puzzles by station, level and seed. Levels range from 1 to 10. Two consecutive passes raise the level by one and a miss lowers it by one. Keep drill history and progress in dedicated tables because `review_history` requires a concept.

| Station | Interaction and scoring |
| --- | --- |
| Estimate | Accept a number. After commitment show the exact value, percentage miss and a useful shortcut. Use the tolerances below. |
| Hold | Show a start number, then one operation at a time. Advance only on request, without going back. Use `4 + floor(level / 2)` operations. Every intermediate value must be a positive integer and every division exact. Check the final total. |
| Find the rule | Show a fitting triple that also suggests a plausible wrong rule. Allow eight probes, then present six fresh triples, three accepted and three rejected. Exclude tested triples. Five correct classifications pass. Reveal the rule after submission. |
| Break the claim | Allow six tries or a commitment to “Always true” or “False, but I'm stuck”. Pass a valid counterexample or a correct “Always true”. Bound each domain to keep arithmetic exact and fast. An out-of-domain value consumes no try. Explain the result after commitment. |
| Audit | Add an authored `audit` pack type with 4–6 numbered steps. Ask for the first wrong step or “No error” followed by confidence. Grade the step and explain the root error or why the reasoning holds. Follow the [content requirements](PRD.md#what-makes-practice-useful). |

| Estimate level | Puzzle and maximum percentage error |
| --- | --- |
| 1–2 | Two digits × two digits, 10% |
| 3–4 | Three digits × two digits, 10% |
| 5–6 | Square root, 5%, or five digits ÷ two digits, 10% |
| 7–8 | `a × b ÷ c`, 15% |
| 9–10 | 2ⁿ for n from 15 to 30, 15%, or compound growth, 25% |

Order the initial triple rules from easy to hard. Start with strictly increasing, all even, last largest, all different and middle largest. Continue with endpoints at most five apart, even sum, at least two equal, exactly one even, and middle equal to the average of the others. Finish with the first two summing to the third, valid triangle sides, sum divisible by three and a shared factor above one. For example, 2, 4, 6 fits the increasing rule while also suggesting equal spacing.

## Recall and self-assessment

**Phase 7** adds the optional `recall_first` payload only for standalone prompts. Keep the typed recall visible through choice selection and grade the choice. Require every item-specific checklist point for self-assessed explanation and generation.

## Network boundary

The existing [storefront provider](lib/features/storefront/providers/storefront_provider.dart) uses HTTP for catalog and download requests. Keep its code and local data while retiring entry points. The gym must complete onboarding and the full workout with networking blocked. [Verification](test-plan.md) must cover that path independently of storefront tests.
