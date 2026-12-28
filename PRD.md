# Abstra product requirements

## Owner decision

On 2026-12-28 the owner accepted the concept-learning and content-pack work at [`8939b72`](https://github.com/TrebuchetDynamics/abstra/commit/8939b721aebd35cd74bcf6a41c5cef78d35353be) as the baseline and made the bilingual mental gym the active objective. This resolves [BLK-20261005-002](BLOCKERS.md#blk-20261005-002--confirm-the-active-product-objective-and-dirty-feature-baseline).

At that baseline, Abstra opens on an English concept library after onboarding. It has local practice, scheduled reviews, analytics and two bundled English packs. The [technical baseline](spec.md#verified-baseline) records that starting point. The workout below is the target for the next release.

Phase 2b keeps the plan fixed during active practice. Saving an answer leaves the explanation on screen until the learner advances. A pack update can retire an item without erasing progress or locking its dependents. The Spanish preview includes three concepts and one exercise of each current type. The rest of the curriculum falls back to English during preview. Same-day resume after leaving the workout belongs to phase 4.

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

The four destinations are **Today**, **Library**, **Progress** and **Settings**. Today opens at `/` and offers the daily workout, the option to resume, and individual practice at any station. A Standard workout takes about 6–8 minutes. There is no countdown or reward for answering quickly.

| Round | Standard workout |
| --- | --- |
| 1 | **Estimate** a quantity and commit a number. |
| 2 | **Hold** a running total while advancing one operation at a time. |
| 3 | Review a due concept, or meet a new one if none is due. |
| 4 | Alternate **Find the rule** and **Break the claim** by day. |
| 5 | **Audit** a short answer written for practice. Pick the first wrong step or “No error”, then rate confidence. |
| 6 | Contrast or transfer the weakest concept already encountered. Start with an introductory exercise on day one. |
| 7 | Explain in your own words or combine several concepts. |

- Keep the workout finite. Substitute a suitable round if a type is unavailable. Offer Short (5), Standard (7, default) and Long (10). Map an existing saved session size to the nearest option.
- Show the current round and total. Save each completed round immediately. Leaving, restarting or changing languages on the same day keeps the workout and position.
- End with a clear completion message, passes, level changes and one calibration line. Count a streak day only after a finished workout. A missed day gets neutral wording. Avoid attendance rewards, confetti and guilt.

## What makes practice useful

- Require a committed response before showing an answer, hint or explanation. Where the prompt stands alone, an optional recall step accepts text or “I don't know” before choices appear. Keep the text visible and ungraded.
- Let difficulty rise and fall with performance. Rotate recent material and use previously encountered concepts for contrast and transfer. Allow time to think. Confidence informs calibration only.
- Give a reason for the right answer and address the most tempting mistake. Use plausible alternatives without length or grammatical clues. For explanations and generation, require all two or three item-specific checks for a pass.
- Include at least 40 self-contained Audit items per language across arithmetic, probability, causation, logic, units and overreaching conclusions. About a quarter are sound. Each flawed item has one root error. Label all as practice writing and avoid real people, products and outside facts.
- Add at least 60 level-4 and 30 level-5 exercises covering at least 30 concepts in both languages. Limit correct longest choices to 40% of sentence-length single-choice items in each language.

## Progress

Lead with recognition, discrimination, application and transfer averaged over concepts the person has met. Show how often answers at a stated confidence were correct. Below 20 rated answers, show “Not enough data yet” and no score. Follow with station levels and a training action for each of the three weakest concepts. Place the heatmap and totals below ability. Never present time spent as an achievement.

## Two languages, one learning record

- Offer System, English and Español. System chooses Spanish for every `es-*` locale and English otherwise. Apply changes immediately, including during practice. Preserve mastery, reviews, levels and streaks across languages.
- Localize the complete experience, including onboarding, errors, charts, dates, accessibility labels, drills and content. Only language names may appear in another language. Respect regional number conventions, ask again about ambiguous input and make search ignore case and accents.
- Use natural Latin American Spanish appropriate for Mexico, consistent **tú**, sentence case, accents and Spanish punctuation. Adapt language exercises to Spanish ambiguity, voice and word choice. Check the intended answer and distractors in context.
- Start the glossary before bulk translation. Keep machine drafts pending until a person reviews them. Until phase 6, release builds offer System and English, use English on Spanish devices and advertise only English to Android. The [debug preview](runbook.md#preview-the-spanish-interface) exposes Español for interface and pilot content testing. Enable Spanish in the app and in Android settings together at complete coverage in phase 6. Release requires human review of every Spanish item.

## Product boundaries

- Run offline, privately and without an account or tracking. Keep progress on the device. Use deterministic code and human-authored or human-reviewed material. No AI calls, generated hints or AI tutor.
- Use calm adult language, text labels for actions and feedback that works without color. Support TalkBack, touch targets of at least 48 dp, 200% text at 360 dp width, dark mode and reduced motion. Avoid mascots, coins and hype.
- Describe the skills practiced. Make no claims about IQ, preventing decline or treating a condition.
- Leave the quiz, storefront, history, home and category feature folders untranslated. Remove every route and entry point to those legacy screens in phase 4. Keep their implementation and stored data. Exclude new store features, payments, advertising, leaderboards, sync, accounts, iOS, Rust and framework changes.
- Protect installed users. Preserve the app identity, signing setup, database, history, MIT license and dev-Aatif copyright as specified in [the compatibility requirements](spec.md#compatibility-and-data-preservation).

## Acceptance and review

A new user must be able to onboard and finish seven rounds with networking blocked in either language. An existing user must keep all progress through upgrade and language changes. Verify both languages, accessibility and content review, pass all [release checks](test-plan.md), and bring the README, requirements, specification, test plan and release notes up to date. Follow the [phase order](TODO.md) with a separate branch and PR for each phase, splitting the interface (2a) and translation storage (2b) into separate reviews. Stop for review after every PR.

## Released product goals

The [v1.0.0 release record](RELEASE_NOTES.md) describes Ergo's multiple-choice quizzes, difficulty and speed modes, local SQLite storage, downloadable packs, activity analytics, audio, onboarding and system dark mode. The v1 entries in `goals.json` track that historical scope. Their test counts describe earlier snapshots.
