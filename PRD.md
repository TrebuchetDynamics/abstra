# Abstra product requirements

## Owner decision

On 2026-12-28 the owner accepted the concept-learning and content-pack work at [`8939b72`](https://github.com/TrebuchetDynamics/abstra/commit/8939b721aebd35cd74bcf6a41c5cef78d35353be) as the baseline and made the bilingual mental gym the active objective. This resolves [BLK-20261005-002](BLOCKERS.md#blk-20261005-002--confirm-the-active-product-objective-and-dirty-feature-baseline).

The [technical baseline](spec.md#verified-baseline) records the previous concept course. The owner’s playable-gym brief replaces the previous phase 3–8 sequence. PR 4 delivers four drills first. Concept practice stays in Library. PR 5 requires separate approval.

## Who it serves

A reader can get a fluent answer from a chatbot in seconds. They still need to decide whether a number is plausible, hold an argument in mind and pick out a step to challenge. Abstra gives them a few minutes each day to practice making those judgments themselves.

| Skill | What the person practices |
| --- | --- |
| Number sense | Spot a result that is off by a factor of ten. |
| Working memory | Keep a running total through several operations. |
| Induction | Test a possible rule against examples that could disprove it. |
| Proof and doubt | Find a counterexample or defend a universal claim. |
| Auditing | Locate the first faulty step in a convincing explanation, including the possibility that every step is sound. |
| Transfer | Recognize a familiar structure in a new field. |
| Calibration | Compare stated confidence with observed accuracy. |

## The daily workout

Today opens at `/`. The other destinations are Library, Progress and Settings. The native and Flutter splash screens share a text-free mark and have no minimum delay. The first launch explains the workout on one screen. Start opens the first puzzle directly. Returning players can reach a puzzle in one tap from Today.

Today shows a barbell with a numbered pair of plates for each station. Their heights and numbers reflect the saved levels. It offers **Start workout**, **Resume** or **Train again**, individual station practice and any current streak. The questions stay hidden until their rounds begin.

| Round | Station | What the player does |
| --- | --- | --- |
| 1, 3, 6 | Estimate | Enter a number on a regional keypad. Compare the estimate with the exact value and learn a shortcut. |
| 2, 5 | Hold | Advance through mental arithmetic one operation at a time. Enter the final total, then trace the running totals. |
| 4 | Break the claim | Try up to six numbers. Supply a counterexample, declare the claim always true or admit being stuck. |
| 7 | Find the rule | Test up to eight triples. Classify six new ones and compare the tests with a competing explanation. |

Aim for five to eight minutes. There is no countdown, speed bonus, confidence prompt or concept exercise in this workout. The top bar shows Close and round progress. Keep the expression, response and action together at ordinary text size.

- Save each entry and round. Closing or changing language preserves the current puzzle, entries and any revealed answer. Resume an unfinished workout across midnight. Count the local start date when the final round is graded.
- Show passes, changes on the barbell, one specific highlight and Done. Extra workouts and solo practice change levels. Each completed workout day counts once, solo practice earns no streak and a gap needs no warning.
- Start each station at level 2. Each pass raises it by two until the first miss. A miss always lowers it by one and resets the pass count. After placement, two consecutive passes raise it by one. Stay within levels 1–10.
- Keep the original daily session and count preferences in storage. They have no route or effect on the seven-round workout.

## What makes practice useful

Players produce answers and commit before seeing the result. A claim trial or rule probe gives feedback on that input only. No hint names the rule. The six classifications reveal their score together so the last answer cannot be inferred from earlier verdicts. The [station specification](spec.md#stations) defines tolerances, examples and feedback.

Use flat fields, large tabular numbers, ink, yellow and white. Estimate is red, Hold blue, Break the claim green and Find the rule white with an ink outline. Every action has a label and every outcome has text. Respect system insets, dark mode, reduced motion and 200% text. Haptics can be disabled. Result sounds start off.

## Progress

Show the four station levels first. Keep the existing Library practice analytics below them. Library practice still uses the existing selection, confidence and mastery behavior until the next review.

## After approval of PR 4

PR 5 adds two curated concept rounds and Audit. The order becomes Estimate, Hold, a concept, Break the claim or Find the rule on alternate days, Audit, another concept, Estimate. Before a concept answer, display the problem and its controls without the field, concept, type or level. Picking a choice then tapping Guess, 50%, 75% or 95% commits the answer. Apply the same interaction to Library practice. Remove the effects of latency and confidence on mastery.

Audit will use 24 self-contained practice answers in both languages, each four to six steps. About a quarter will be sound. Each flawed answer has one root error. Ask for the first error or “No error”. After commitment, strike the faulty line, show its correction and dim the later steps that depend on it. Mark all 24 pairs pending human review.

Calibration and the rest of Progress follow PR 5, then Spanish content, then harder exercises. The [roadmap](TODO.md) records the later gates.

## Two languages, one learning record

- Offer System, English and Español. System chooses Spanish for every `es-*` locale and English otherwise. Apply changes immediately, including during practice. Preserve mastery, reviews, levels and streaks across languages.
- Localize the complete experience, including onboarding, errors, charts, dates, accessibility labels, drills and content. Only language names may appear in another language. Respect regional number conventions, ask again about ambiguous input and make search ignore case and accents.
- Use natural Latin American Spanish appropriate for Mexico, consistent **tú**, sentence case, accents and Spanish punctuation. Adapt language exercises to Spanish ambiguity, voice and word choice. Check the intended answer and distractors in context.
- Start the glossary before bulk translation. Keep machine drafts pending until a person reviews them. During the preview, release builds offer System and English, use English on Spanish devices and advertise only English to Android. The [debug preview](runbook.md#preview-the-spanish-interface) exposes Español for interface and pilot content testing. Enable Spanish in the app and in Android settings together at complete content coverage. Release requires human review of every Spanish item.

## Product boundaries

- Run offline, privately and without an account or tracking. Keep progress on the device. Use deterministic code and human-authored or human-reviewed material. No AI calls, generated hints or AI tutor.
- Use calm adult language, text labels for actions and feedback that works without color. Support TalkBack, touch targets of at least 48 dp, 200% text at 360 dp width, dark mode and reduced motion. Avoid mascots, coins and hype.
- Describe the skills practiced. Make no claims about IQ, preventing decline or treating a condition.
- Leave the quiz, storefront, history, home and category feature folders untranslated. Keep all routes and entry points to these features and the former daily session removed. Keep their implementation and stored data. Exclude new store features, payments, advertising, leaderboards, sync, accounts, iOS, Rust and framework changes.
- Protect installed users. Preserve the app identity, signing setup, database, history, MIT license and dev-Aatif copyright as specified in [the compatibility requirements](spec.md#compatibility-and-data-preservation).

## Acceptance and review

A new user must be able to onboard and finish seven rounds with networking blocked in either language. An existing user must keep all progress through upgrade and language changes. Verify both languages, accessibility and content review, pass all [release checks](test-plan.md), and bring the README, requirements, specification, test plan and release notes up to date. Use one branch and PR per step in the [roadmap](TODO.md). Stop for review after every PR.

## Released product goals

The [v1.0.0 release record](RELEASE_NOTES.md) describes Ergo's multiple-choice quizzes, difficulty and speed modes, local SQLite storage, downloadable packs, activity analytics, audio, onboarding and system dark mode. The v1 entries in `goals.json` track that historical scope. Their test counts describe earlier snapshots.
