# BLOCKERS

Active entries need an owner decision. Resolved entries record the decision and the work it unlocks.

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

## Resolved

### BLK-20261005-002 — Confirm the active product objective and dirty feature baseline

- **Resolved on 2026-12-28 by the owner.** The concept-learning and content-pack implementation committed in [`8939b72`](https://github.com/TrebuchetDynamics/abstra/commit/8939b721aebd35cd74bcf6a41c5cef78d35353be) is the accepted baseline. The active objective is an offline bilingual mental gym for independent reasoning.
- Opened on 2026-10-05 because the release documents covered the quiz app and the status of the learning work was unknown. The owner's phase brief answers both questions and supersedes the earlier instruction to leave that work unqualified.
- [ABSTRA-001 and the phase plan](TODO.md) now follow the [product requirements](PRD.md#owner-decision). Phase 1 records the baseline and gates. Language implementation follows review of that PR.
- This decision covers product work only. BLK-20261005-001 stays open and `AGENTS.md` remains untouched.
