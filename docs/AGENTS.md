# AGENTS.md — `docs/` (roadmaps)

The roadmaps are the project's working memory. Agents implement from them and must leave them accurate.

## What each document is

| Document | Role |
| --- | --- |
| `refactor_roadmap.md` | **Historical, complete** (R1–R15). Still authoritative for its locked-in decisions (§1) and the manual release matrix (§2). Do not add new work here |
| `tactical_roadmap.md` | **T1–T12.** The charter (§1) still governs. T1–T6, T8 and T9 are done; T7 is opt-in experimental. Remaining items were re-dispositioned by the checkpoint roadmap |
| `checkpoint_roadmap_2026_12.md` | **Current menu** (themes A–H plus W and untriaged U items). Items are candidates. Each one gets an implementation-planning pass before code. §0.1 is the status table; keep it current |
| `command_ownership.md` | **Reference inventory** of every command bCombat issues to a unit, who issues it, what undoes it, and which records keep engine state after a task ends. Input for B3a. Update it when you add, move or remove such a command |
| `gameplay_modernisation_roadmap.md` | A separately authored alternative roadmap, **reconciled and now historical** (December 2026, checkpoint roadmap §9). Read it for reasoning and test scenes; do not plan from it or update it |

## When implementing a roadmap item

1. Before planning, audit the item against the current code. Items describe the code when they were written, and later work often closes part of one in passing (A2 in December 2026: most of it had landed through T9, the evasive-cover work, A1, A3 and A8 before it was started). Check each claim and file reference in the item, `changelog.txt` and the item's row in §0.1, and write down what is already done before you scope what is left.
2. Before coding, write a short plan covering the problem, approach, guards, test plan, the *verify* engine facts you resolved and how. Put it in the PR description or as a sub-section under the item.
3. After merging, update the item in place:
   - set a status marker (✅ Done / ⚠️ Opt-in experimental / ⏳ Pending / ❌ Dropped)
   - name the tests that cover it
   - add a short **Implemented** list describing what was *actually* built, including deviations and anything deferred
   - leave the original proposal text readable or summarised, so the reasoning stays visible
4. Update the summary or checkpoint tables (including §0.1) and any sequencing notes that the change invalidates.
5. When an item is dropped or superseded, say why and point to its replacement. Do not delete it silently.

## Writing style for roadmap items

- Write for the next agent:
  - problem with file and line references
  - proposal
  - native engine hooks
  - feasibility and risks
  - size, impact and confidence
  - dependencies
  - how to verify it
- Keep three kinds of statement visibly distinct: facts confirmed in code or engine, expectations, and engine claims marked *verify*.
- Be candid about trade-offs and about where an approach failed in play. "Mixed results in playtest" is useful information.
- Respect the charter and anti-goals in `tactical_roadmap.md` §1 and `checkpoint_roadmap_2026_12.md` §3/§6. Proposals that cross them must say so explicitly.
