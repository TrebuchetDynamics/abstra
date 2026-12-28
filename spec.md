# Abstra technical specification

## Playable gym

The owner’s PR 4 brief supersedes the old phases 3–8. The [router](lib/core/router/app_router.dart) opens the text-free splash only while reading onboarding state. New players get one screen and Start. Returning players see Today at `/`. Library, Progress and Settings are at `/library`, `/progress` and `/settings`. The full-screen `/workout` route takes an optional station for solo practice. It sits outside the tab shell. The old quiz, home, category, storefront, history and daily flows, including settings, have no routes. Their data and code remain.

The production session uses only [drills](lib/core/drills/). Of the existing 297 single-choice exercises, 173 have a correct first longest option. All 54 single-choice items whose choices are entirely concept IDs name the primary concept as the answer. The previous route printed that concept in advance. Library practice stays separate until curated items and a new answer flow are reviewed.

### Workout state and schema 10

The [schema 10 migration](lib/core/database/workout_schema_v10.dart) runs on fresh installs and after schema 9. The upgrade transaction leaves the old tables and foreign key setting intact. An error rolls back all added tables, indexes and seed rows.

| Table | Durable state |
| --- | --- |
| `workouts` | Local start day, start and completion timestamps, initial station levels and kind. A partial unique index allows one unfinished seven-round workout plus a separate open practice slot for each station. |
| `drill_attempts` | Unique workout and position, station, presented level, seed, item identity, draft, grade timestamp, outcome, levels before and after grading and Estimate error. |
| `station_levels` | One row per station, starting at level 2 in placement, plus a flag for one consecutive normal pass. |

[WorkoutRepository](lib/core/repositories/workout_repository.dart) accepts a local clock and a seed source. Create each puzzle when its round starts so a pass can affect the next occurrence. Use Estimate, Hold, Estimate, Break the claim, Hold, Estimate, Find the rule. Solo practice is one round and shares the station level. Existing daily count preferences remain untouched and inactive.

- [Drafts](lib/core/drills/round.dart) persist canonical digits, the current Hold position, claim trials, wheel values and editing state, tested triples and classification progress. Reconstruct from station, level and seed. Language and theme changes rebuild the display only.
- [The controller](lib/features/gym/workout_controller.dart) queues writes in input order and waits on close. Saving a draft cannot overwrite a grade. Grade, level change and final completion share a transaction, checked against the current attempt and its ungraded status. Repeated Next actions cannot advance a second round. Marking a Hold slip changes only that optional reflection.
- During placement a pass adds two. A miss ends placement, removes one and clears the pass flag. After placement every second consecutive pass adds one. Clamp at 1 and 10.
- Finish on grading the last round. Retain the start day even across midnight. Count distinct completed workout days back from today or yesterday, using civil calendar dates across daylight saving changes. Solo practice never counts. Extra workouts change levels and share the day’s streak credit. The final barbell reads the current station levels, including any solo practice during a break. The pass count includes only the seven workout rounds.

### Presentation

The launcher and native splash share the [Abstra mark](android/app/src/main/res/drawable/abstra_mark.xml). Android 8 and later use an adaptive icon with a monochrome layer for themed icons. On Android 12 and later the [activity](android/app/src/main/kotlin/io/github/dev_aatif/ergo/MainActivity.kt) removes the platform splash in place on the first frame. This avoids sliding the window under the system bar. Android route transitions take 180 ms, or zero with reduced motion.

Use the [shared theme](lib/core/ui/gym_theme.dart), Inter and tabular figures. Ink `#15130C` on yellow `#FFCB1F`, white on red `#D92B1C`, white on blue `#1B4FD1`, white on green `#0A7A43` and ink on outlined white meet the 4.5 to 1 text target. Dark mode uses a warm near-black surface. Apply system safe areas at the app boundary. The workout shows only Close and segmented progress above the active round. Scale 56–96 sp puzzle numbers into one line. Use at least 48 dp per action. Let large text wrap and scroll.

The keypad emits digits, a single decimal action for Estimate, and deletion. There is no system keyboard or free-form paste. [Regional display](lib/features/gym/drill_copy.dart) groups thousands while preserving fractional zeros, using `1,234.50` in Mexico and `1.234,50` in Spain. A language switch never reparses a saved number. Haptics default on. Sounds default off and play one existing cue for a miss, pass or level increase. Respect reduced motion. Ordinary transitions take up to 300 ms and reveals at most 700 ms with tap to skip.

## Verified baseline

Phase 1 inspected the accepted [`8939b72` snapshot](https://github.com/TrebuchetDynamics/abstra/commit/8939b721aebd35cd74bcf6a41c5cef78d35353be) on 2026-12-28. Local and remote `main` matched. This section describes that snapshot. Current behavior is described under [Playable gym](#playable-gym).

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

[LanguagePolicy](lib/l10n/language.dart) enables Spanish only in debug builds with `ABSTRA_SPANISH_PREVIEW=true`. System uses the primary device language, with Spanish for `es-*` in preview and English otherwise. Persist explicit choices under `abstra.language` and remove that preference for System. A locale change updates the existing router. Profile, release and default debug builds support only English, even on a Spanish device or with a stored Spanish choice. The Android 13+ [locale configuration](android/app/src/main/res/xml/locales_config.xml) lists only `en` while Spanish is in preview.

The [Flutter splash](lib/features/splash/splash_screen.dart) paints a text-free mark. About credits dev-Aatif, opens the full bundled [MIT notice](LICENSE) offline and links to Flutter’s package licenses. The Spanish preview identifies the translation as unofficial and keeps the original available. The five legacy feature directories listed in the [widget text check](test/l10n/hardcoded_text_test.dart) remain archived in English without routes or entry points.

### Active sessions

The archived daily planner still reflects current mastery in its tests. Opening Library practice captures the source exercises for that visit. The controller owns the question index, shuffled or reordered source choices, response, confidence and feedback state. A saved review can refresh the preview without replacing the active plan. The view requests text by exercise ID and checks the hash against the pinned source. A language change updates that view and preserves the editable field. The daily planner still breaks ties using the English source name.

### Pack updates and schema 9

The [migration](lib/core/database/content_schema_v9.dart) adds a `retired` flag to concepts and exercises. Existing rows start active. It adds `review_history.concept_name` and fills it from the existing concept before any pack update. New reviews capture the source name at save time. An orphan left by an older version can have a null name if its source was already deleted. Foreign keys remain disabled.

The installer retires a pack’s old rows, reactivates incoming IDs in place, updates relationships, replaces translations for the incoming items and records the version in one transaction. Retired IDs keep their rows, mastery and history. Active views exclude retired concepts, their graph edges and exercises that reference them, including through distractors. History queries keep earlier observations. Progress totals count only active content. A failed update keeps the previous installed version and can retry at startup. First-install errors surface.

### Spanish overlays

[Core Reasoning 0.20.1](assets/packs/core-reasoning/manifest.yaml) lists mirrored files under `overlays.es`. Each file in [i18n/es](assets/packs/core-reasoning/i18n/es/) uses the corresponding source list key. Declare each asset directory in `pubspec.yaml`. The pilot covers three concepts and one exercise for each of the 11 types. The English sources and their IDs remain authoritative.

Each row carries `id`, `source_hash`, `review` and translated text fields. [Source hashes](lib/core/content/content_overlay.dart) cover the full parsed English storage record, including its answers. The code decodes the payload, sorts map keys recursively, preserves list order and hashes the UTF-8 JSON with SHA-256. Use the [read-only hash tool](runbook.md#verify-a-translation) when checking changes. Ordered `choice_labels` and optional `choice_diagrams` correspond to the source choices by position. A translated concept name takes precedence for a concept-ID choice. Type, difficulty, answer keys and selection limits belong in the English source.

The `concept_translations` and `exercise_translations` tables use the item ID and locale as a composite key. Repositories return localized display values while the English model remains available for grading and persistence. The [pilot test](test/core/content_overlay_test.dart) pins required IDs independently of the manifest. Missing or stale translations fall back to English in debug preview and log the item ID. Bump the owning pack version for every overlay change, including review status.

**The Spanish content review** requires a glossary, full coverage and valid hashes. Enable Spanish in the app and add `es` to the Android locale list together. Mark machine drafts `review: pending` and list them in the PR. Only human reviewers may mark them reviewed.

## Stations

The [pure Dart generators and checkers](lib/core/drills/) depend on station, level and seed. Keep all words and accessibility announcements in the paired ARBs. Select unseen claims within one difficulty level, then the least recently presented in that pool. Rule selection uses a nearby slice of the ordered list below. Estimate and Hold avoid the last five puzzles when choosing a new seed. At levels 5–6 and 9–10, prefer the other Estimate method on the next turn so the same shortcut does not repeat.

| Station | Play and feedback |
| --- | --- |
| Estimate | Enter a number and commit. Pass when the absolute difference divided by the true value is within tolerance, inclusive. Show the guess first, then slide the exact mark onto a logarithmic line with a shaded pass zone. Mark zero separately. Include the exact value, absolute percentage error, a factor for a tenfold or larger ratio and a shortcut derived from the operands. |
| Hold | Show only the starting number, then one operation per tap and the step count. There are `4 + floor(level / 2)` steps. Every total is a positive integer and every division exact. Grade only the final total. Replay the chain as a column, with optional slip marking on a miss. |
| Break the claim | The [40 claims](lib/core/drills/claim.dart) each define a safe integer range and any parity or primality restriction. Show worked trials. A counterexample ends the round immediately. Repeats and invalid inputs consume no try. After six unsuccessful probes the player can still declare Always true or give up. Only a correct universal verdict or a counterexample passes. Explain in at most two sentences. |
| Find the rule | Show a seed-selected example and editable wheels from 0 through 99. The example fits both the rule and an alternative hypothesis. Allow up to eight distinct probes other than the given example. Nudge once on three initial fits. Start the exam on request. Use three positive and three negative triples excluding the example and probes. Classify one at a time. Withhold all results until the sixth response. Five correct pass. Reveal the rule, another idea fitting the example and whether each probe distinguishes them. |

| Estimate level | Puzzle and maximum percentage error |
| --- | --- |
| 1–2 | Two digits × two digits, 10% |
| 3–4 | Three digits × two digits, 10% |
| 5–6 | Square root, 5%, or five digits ÷ two digits, 10% |
| 7–8 | `a × b ÷ c`, 15% |
| 9–10 | 2ⁿ for n from 15 to 30, 15%, or compound growth, 25% |

Division shortcuts check a round quotient by multiplying back. For growth, use the rule of 72 to estimate the doubling period, then simple interest for any years left over. Every shortcut must land in the pass zone.

Order the initial triple rules from easy to hard. Start with strictly increasing, all even, last largest, all different and middle largest. Continue with endpoints at most five apart, even sum, at least two equal, exactly one even, and middle equal to the average of the others. Finish with the first two summing to the third, valid triangle sides, sum divisible by three and a shared factor above one. For example, 2, 4, 6 fits the increasing rule while also suggesting equal spacing.

## After PR 4 approval

**PR 5.** Add 24 paired Audit items in content packs, each marked `review: pending`. Show four to six numbered steps and ask for the first error or “No error”. Keep about one in four sound. Apply the [approved reveal and order](PRD.md#after-approval-of-pr-4).

Only exercises explicitly marked `workout: true` may enter the two concept slots. Exclude concept-name choices, two-option questions, correct longest sentence-length options and free text without checklists. Manually review the remaining candidates. Use mastery `m` averaged over recognition, discrimination, application and transfer. Target `clamp(1 + round(4 * m), 1, 5)`. Prefer nearest difficulty, least recent use and unused domains. Skip items seen in the last 14 days. Keep identifying details out of questions and semantics until the answer is committed.

In both Library and workouts, picking an option enables Guess, 50%, 75% and 95%. The confidence action commits. Record Guess as the chance probability for that question. Keep latency and confidence for analysis and remove both from mastery quality.

**Later reviews.** Backfill Brier loss `(confidence − outcome)²` for rated answers, skipping nulls and avoiding duplicate credit on multi-concept reviews. Require 20 ratings before showing a score. Lead Progress with ability, calibration, station levels and three trainable weak concepts. Translate the remaining course before the harder content pass.

## Recall and self-assessment

In the later content review, add `recall_first` only where the prompt stands alone. Keep the typed recall visible and grade the choice. Require every item-specific checklist point for self-assessed explanation and generation.

## Network boundary

The existing [storefront provider](lib/features/storefront/providers/storefront_provider.dart) uses HTTP for catalog and download requests. It has no entry point in the app. Its code and local data remain intact. The main manifest no longer requests internet access. Debug and profile manifests keep their Flutter tooling permissions. About hands links to an external app. Verify that the release APK omits the network permission and the gym completes onboarding and a workout with networking blocked. [Verification](test-plan.md) must cover that path independently of storefront tests.
