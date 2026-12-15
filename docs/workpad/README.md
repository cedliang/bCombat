# On the coordinator's desk

**Handover · 15 December 2026** · [How to take over](../coordinator.md) · [Decision roadmap](../decision_roadmap.md)

Last checked `origin/master` at **v1.26, `9ad144b`**. The maintainer playtested and accepted the smoke, hop and perceived-evidence changes in that release. Recheck the refs below before resuming. This page records what still needs a coordinator's attention.

## The next decision

**Wait for Movement Authority before deciding whether to integrate the cover launch guard.** The maintainer wants to preserve both responsive individual movement and control of the mission route. An AI leader can change a soldier's immediate destination while the group still has the same objective. Can we distinguish that from a new personal order well enough to act safely?

- **Research in progress** on a separate host. Expect `codex/movement_authority_research` on origin when the investigator finishes. No published tip was visible at the last check. Look for the report and probe revisions before commissioning a repeat.
- **Candidate on hold** at `origin/codex/cover_launch_integrity` (`23b407c`). Read [why the order fix and the arrival results need separate checks](cover_launch.md). The branch's playtest checklist predates the wider investigation. Human acceptance is outstanding.
- **After delivery**, compare the findings with the candidate's actual order checks. Recommend keeping, revising or replacing the guard and identify the smallest remaining playtest. Resolve the launch decision before pinning the [P3 experiment](../decision_roadmap.md#p3).

## Independent work

| Delivery | Where to look | Next action |
| --- | --- | --- |
| Offline benchmark analysis | `origin/codex/benchmark_analysis` at `373f357`, starting with `tools/benchmark_analysis.md` on that branch | Ready for coordinator review. Check reversed build order, unhealthy runs, missing observations and the separation of A/A variation from a gameplay verdict. The author reports offline verification only. |
| Public documentation | `codex/public_docs_refresh` at `f1bbb53` for the public files | The player guide, examples and launcher text describe v1.26. If the launch branch lands, reconcile its README claim against the actual merged behaviour. |
| [Settings audit](settings_1_26.md) | Optional snapshot of all 82 controls on `9ad144b` | Revisit player-led Halt Cover when scoping [halt decisions](../decision_roadmap.md#p4). The setting exists but normal maintenance skips player-led groups. Fixing it would change gameplay. |

## Maintaining this directory

Only the designated coordinator edits this workpad. Replace the summary when the next decision changes. Link a short note for an unresolved comparison or a longer inventory that would be expensive to reconstruct. Keep settled work in the [project records](../AGENTS.md#where-information-belongs) and let Git preserve earlier versions. A successor should be able to start from this page and skip unrelated files.
