# BLOCKERS

This file contains only hard blockers that require user action.

## Active

### BLK-20261005-001 — Approve the protected root agent-instruction update

- Status: ACTIVE
- Category: USER_DECISION
- Impact: ADMIN_BLOCKING
- Owner: user
- Task/Card: N/A (fleet hard-blocker policy rollout)
- Blocked scope: Adding the requested Hard blockers rule to this repository's root AGENTS.md; project implementation is not blocked by this entry.
- Why blocked: The protected-file approval prompt timed out. The tool explicitly refused consent and prohibited retrying or writing the same edit through another path. The fleet policy request does not override this tool-enforced gate.
- Evidence: Fleet governor session 20261003_172735_35d392; write_file refusal for /home/xel/git/trebuchet-dynamics/abstra/AGENTS.md: approval prompt timed out without a user response. AGENTS.md remains absent. The installed hard-blockers skill contains the policy; this is not permission to bypass the refused write.
- User action required: Authorize a retry of this AGENTS.md update and approve the protected-file prompt when it appears, or decline the repository-instruction update.
- Resume condition: Retry is authorized and the protected-file approval succeeds; alternatively, an explicit decline closes this rollout scope without creating AGENTS.md. Verify the file effect before resolving the entry.
- Created: 2026-10-05T11:59:52Z
- Last checked: 2026-10-05T12:57:35Z
- Reconciliation: Verified AGENTS.md remains absent; the explicit protected-file refusal still forbids retry or another write path without new consent. Current reconciliation authorizes blocker maintenance, not that protected write. Installed always-loaded profile policy still covers product work, so impact is administrative only.

### BLK-20261005-002 — Confirm the active product objective and dirty feature baseline

- Status: ACTIVE
- Category: USER_DECISION
- Impact: ADMIN_BLOCKING
- Owner: user
- Task/Card: N/A (previous card `t_598ed84e` is done and review run 637 is approved; no active task owns this question)
- Blocked scope: Selecting an implementation or acceptance task that continues or qualifies the concept-learning/content-pack work.
- Why blocked: The current README and release notes describe the shipped quiz-era product. Extensive uncommitted concept-learning, content-pack, scheduling and feature work is present, but repository docs, Git history and the current board do not establish that work as an accepted milestone or authorize this session to own it.
- Evidence: `README.md`; `RELEASE_NOTES.md`; `git status --short`; `git log -5 --oneline`; exact card readback for `t_598ed84e` and review run 637 (approved); active-profile board query shows no runnable, active, or review card.
- User action required: State the current product/release objective and confirm whether the existing uncommitted concept-learning/content-pack work is the authorized baseline to continue, or link an accepted plan/task that defines both.
- Default if no answer: Do not modify, test for acceptance, or claim ownership of the uncommitted feature work; preserve it and select no overlapping implementation task.
- Proceeding with: This default is applied. The shipped-app test-count documentation is corrected, and the learning/content/scheduling files remain untouched.
- Asked: Interactive clarify attempted on 2026-10-06; outcome was undelivered because no user was available to answer.
- Resume condition: The objective and work authorization are established by the user or an authoritative accepted plan/task; then refresh ownership and identify a specific missing acceptance check.
- Created: 2026-10-05T14:54:49Z
- Last checked: 2026-10-07T15:54:25-06:00
- Reconciliation: Rechecked `PRD.md`, `TODO.md`, `goals.json`, `goals.py next`, validation, native assignee board, prior V1A-02 completion/review report, and Git status. All four accepted v1.0.0 goals remain met and `goals.py next` returns `[]`; the latest analytics task is done and review-approved. `PRD.md` establishes no post-v1.0.0 objective and says the uncommitted learning work is not approved. TODO's old V1 task checkboxes disagree with its generated goal coverage and are delegated to repo-docs cron `ba5c141d6165`. The learning/content/scheduling implementation and its source/test seams remain dirty or untracked. No disjoint accepted implementation gap is established. Preserve and exclude that work under the existing default. See profile-local work-search receipt `~/.hermes/profiles/abstra/autogoal/receipts/work_search_2026-10-07-after-v1a02-next.json`.

## Resolved

None.
