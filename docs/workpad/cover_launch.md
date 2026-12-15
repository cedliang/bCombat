# Cover launch decision pending movement research

[Back to the desk](README.md) · 15 December 2026 · Linux dedicated Arma 3 2.22.154089 · v1.26 `9ad144b` versus `23b407c`

**Keep protection against late orders as a requirement. Hold the implementation choice.** A mission Move or Stop can arrive while a soldier is checking the route to cover. The candidate checks again as it issues the first movement. It also changes when the soldier takes control of the move and applies movement overrides. Those timing changes are worth separating if the travel problem persists.

## What we know

The branch's controlled comparison interrupted a cover launch after the first permission check. The release started towards the stale destination in 24/24 cases and the candidate in 0/24. Both moved in 12/12 uninterrupted controls. Inspect the candidate's methods, playtest instructions and implementation without switching worktrees.

```sh
git show 23b407c:docs/plans/cover_launch_integrity.md
git diff 9ad144b 23b407c -- addons/main/lib
```

A follow-up investigation asked a different question. **When Arma already has the soldier executing ATTACK, does an accepted cover request reach its spot?** These counts measure cover arrivals. No trial measures completion of an attack objective.

| Follow-up sample | Release | Candidate |
| --- | ---: | ---: |
| Fixed spots, mostly stationary | 102/104 | 101/104 |
| Existing ATTACK destination over 20 m away, extra observation enabled | 63/102 | 59/102 |
| Same stress setup using only existing decision logs | 77/137 | 59/137 |
| Subset of those 137 pairs where both started with `moveTo` | 51/102 | 38/102 |
| Live damage-enabled cross-check, requests beginning under ATTACK | 33/52 | 35/53 |

The stress test supplied destinations directly and matched admitted requests by mission pair and lane. All 137 requests per build started. Median time to the travel log was 34 ms on each. The candidate had 15 additional moves abandoned after being pulled off course and three extra timeouts. The direction held with builds reversed. The same-release control gave 35/65 versus 34/65.

The controlled runs bypassed cover selection. Actors, headings and native plans could still differ. Extra observation and worker count changed together. The live sample includes deaths and cutoffs. These findings justify a focused check. They do not establish the cause or frequency in ordinary fights.

The numbers above preserve the local investigator's summary. The original checkout held `REPORT.md`, `MEASUREMENTS.md` and `REPLAY.md` under the ignored `tmp/attack_launch_investigation/tmp/`. The custom fixtures and raw records are local. If unavailable, use this as prior evidence and require a reproducible check before relying on a proposed mechanism.

## How to assess the research

1. **Order authority.** Compare a normal formation update, a personal Move or Stop and a later waypoint edit. Which signals are actually visible on the AI owner at the moment a command would be issued? Check how the evidence changes under ATTACK and after locality transfer. An indistinguishable pair is a useful result.
2. **Safe interruption.** Keep an interruption case and a no-interruption control for native travel and direct hops. Verify the first physical steps, release of reservations and posture, and whether a later waypoint edit still works. A saved coordinate cannot tell us who owns the next move.
3. **Uninterrupted travel.** Watch an already moving attacker turn correctly and then either continue to cover or depart from the route. If the loss repeats, compare the first native command and first progress sample while retaining the late-order check. Keep the [follower veto](../plans/perceived_evidence/movement.md#a-separate-loss-between-acceptance-and-travel) and [hidden replacement at release](../plans/perceived_evidence/release.md#attack-can-hide-a-later-order) distinct.
4. **Disposition.** Recommend the narrowest change supported by the evidence. Preserve the [formation behaviour accepted in P2](../plans/perceived_evidence.md) and leave the utility weights alone unless the choice itself is implicated. Transfer the conclusion to the launch plan and [roadmap](../decision_roadmap.md#cover-launch) once decided.

If the candidate lands, reconcile its `readme.md` change with the [rewritten v1.26 guide](../../readme.md) from `f1bbb53`. Replace the warning about orders missed at startup only to the extent supported by the final checks. Keep the separate warning about indistinguishable orders at a shared waypoint.
