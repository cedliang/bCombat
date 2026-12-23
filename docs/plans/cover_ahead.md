# Cover ahead for a soldier with somewhere to go

[Roadmap: the advance that stalls during contact](../decision_roadmap.md#movement-fluidity) · Measurement and opt-in prototype, 23 December 2026, not merged · Base `c1302e7` (`claude/suite_reliability`) · Work `claude/cover_ahead`

## Decision and scope

A squad ordered to advance that meets the enemy should keep going from cover to cover, each soldier by his own decision. Last night's bound along the route (`git show claude/advance_under_contact:docs/plans/advance_under_contact.md`) was chosen about once per squad per fight and did not move the squad. Its diagnosis: about 40% of a leader's time belongs to bCombat's reactive cover, and the cover moves reportedly go sideways. Nobody had measured the direction.

This record answers, with denominators, where reactive cover moves of soldiers with a route duty go, what the other candidates were, how long the holds last and what ends them, and whether the search is blind ahead. It also tests one change, built alongside the measurement so both could share one machine slot: progress along the route as a term in the existing cover comparison, behind **Experimental: Cover Ahead on the Route** (off by default).

Unchanged: who may take cover, when, how the move runs and how the hold ends. No new command, owner, claim or unit variable.

**Outcome: negative for this lever.** The prototype works as designed, but the measurement does not support it, and squads advanced no farther with it.

- **Sideways or back, because nothing is near ahead.** In the bench's sparse scenes (a belt of cover every 40 m), the nearest object ahead of a sideways or backward move was a median 40 m away. A forward spot that protected as well reached the comparison in 6 of 136 such moves. The full search found one in 37, but it lost by a median 75 points, and only 2 came within 20. When something lay within 25 m ahead, the move already went forward: 53 forward against 24 sideways or back.
- **Even with dense cover, forward spots do not lose narrowly.** With a belt every 20 m, forward cover was usually available (43 of 80 sideways or backward moves had one in the comparison). It lost by a median 32 points, mostly to the penalty for moving closer to the threat and to the extra travel. Only 4 of 80 came within 10 points.
- **Holds are short and end by themselves.** Leaders held for a median 7.2 s after a reactive move. Most were released "order resumed" once the quiet window passed. Holds took about 10% of a leader's time in the sparse scenes and 17% in the dense one.
- **Where a leader's time goes.**
  - **With damage on:** mostly standing on his MOVE with no bCombat claim, Arma's own stop-and-go (0.52 of his samples), against 0.09 in bCombat's cover cycle.
  - **With damage off:** the cycle (move plus hold) takes 0.30–0.35 and standing on MOVE 0.26.

  The holds sit near their floor and the direction barely matters. What is left of the cycle is how often a route soldier takes cover at all, which this work did not test.
- **The prototype shifts choices but not the advance.** It moves followers' cover forward (sparse 25% → 47%, dense 19% → 50%), and the forward share of cover moves in `contact_sustained` rose in all 4 repeats. Squad advance stayed within the run-to-run spread of the same build. The leaders' advance was, if anything, lower.

**Recommendation.** Do not merge the prototype; its setting is off by default. Keep the trace benchmark and its reader for the next attempt. It should target the leader's stop-and-go in the assault, or how often a route leader takes reactive cover under sustained fire.

## Measurement

**Method.** [`bench_cover_ahead`](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_ahead.sqf) runs the scenes of [`bench_advance_contact`](../../tools/test_harness/bcombat_test.VR/bench/bench_advance_contact.sqf) on the same fixture (`bench/advance_contact_body.sqf`). It logs every cover decision of a west soldier through [`bench/cover_trace.sqf`](../../tools/test_harness/bcombat_test.VR/bench/cover_trace.sqf):

- `dec`: the inputs (duty, waypoint, formation place, reach, motion, drive, pressure) and the winner;
- `opt`: each option scored, with its terms;
- `sh`: a shadow of the same candidate search with every protection base raised by 1000. It shows the candidates an ordinary search drops for scoring at or below zero;
- `log`: every owner-log entry;
- `obj`: every fixture object.

The trace wraps `bcombat_fnc_cover_choose` and only reads, so the decision is unchanged. The shadow costs one more search per decision, so behaviour metrics come from the untraced benchmark. `trace_dense` adds a copy of the first three belts 11 m east and 21 m north, so a belt lies about every 20 m.

**Definitions.**

- **Route duty**, as the brief defines it: the leader of a squad on a live MOVE waypoint, or a follower whose formation place is at least 1 m nearer the waypoint than he is. This is looser than the prototype's duty.
- **Forward, sideways, back**: within 45° of the direction from the soldier to the waypoint, 45–135°, or beyond 135°.
- **Equal protection**: hard full ≥ hard low ≥ soft.
- **Score gap**: the winner minus the best equal-protection forward spot. Both scores are taken before the path and engagement terms, which only finalists get.

**Runs.** Each run is `python3 tools/run_tests.py ab --base c1302e7 --head <ref> -k bench_cover_ahead -j 8`:

- `ab1-640d235e5545`: `--repeat 2`, head `a798cf2`, sparse scenes only;
- `ab1-eec132e99dc2`: `--repeat 4`, head `639888b`, sparse and dense scenes.

Each scene has two trials per repeat. The sparse numbers below pool the master side of both runs: 12 trials each of `trace_assault` and `trace_sustained`. The dense numbers come from 8 trials of `trace_dense`. Every container finished with no fixture failure and no script error. To read a run:

```sh
python3 -I docs/research/probes/cover_ahead/read.py .hemttout/test/ab/<run> [more runs] --side base --scenario trace_assault,trace_sustained
```

**1. Where reactive cover moves go (master).** Most reactive decisions with a route duty ended in *press*, which declines cover and carries on: 840 of 1,144 in the sparse scenes and 290 of 468 in the dense one.

| Scenes | Soldier | Cover moves with a duty | Forward | Sideways | Back | Mean gain along the route |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Sparse | leaders | 131 | 31% | 42% | 27% | +1.9 m |
| Sparse | followers | 61 | 25% | 56% | 20% | +2.5 m |
| Dense | leaders | 62 | 27% | 55% | 18% | +2.9 m |
| Dense | followers | 43 | 19% | 74% | 7% | +3.4 m |

Forward moves gained 14–17 m. Sideways moves gained about nothing. Backward moves lost 6–10 m. The benchmark's own `coverFwd` counts every cover request, with or without a duty, as a mean of per-trial shares. On master it read 0.30–0.60 across the 16 sparse scene cells of the five runs in this work. The two sides of one A/A run differed by up to 0.19.

**2. Was forward cover available when the move went sideways or back? (master)**

| Scenes | Sideways or back moves | Equal-protection forward spot in the comparison | … in the full (shadow) search | Gap, median (quartiles) | Within 10 points | Within 20 points | Nearest object ahead, median |
| --- | ---: | ---: | ---: | --- | ---: | ---: | --- |
| Sparse | 136 | 6 | 37 | 75 (43–101), shadow | 0 | 2 | 40 m; nothing ahead within reach in 81 |
| Dense | 80 | 43 | 63 | 32 (16–46) compared, 41 (21–55) shadow | 4 | 13 | 22 m; nothing ahead within reach in 10 |

- **Sparse scenes.** The best forward spot lay about 35 m away. Against the winner it paid about −35 for travel, −31 for exposure beyond 14 m and −34 for moving closer to the threat.
- **Dense scenes.** The best forward spot lay about 20 m away and paid −20, −10 and −20 to −24 for the same terms.
- **What won, by the nearest object ahead** (sparse, all 1,144 decisions with a duty):
  - **Within 25 m (207 decisions):** forward cover 53, sideways 22, back 2. The rest pressed on or stayed in cover they already had.
  - **Beyond 25 m (937 decisions):** press 748, sideways 67, back 45, forward 3.
- **Conclusion.** Where forward cover was near, master already took it. In the dense scenes it was near but lost. With 4 of 80 within 10 points, "often available and narrowly losing" does not hold in either layout.

**3. Holds after a reactive cover move (master).**

| Scenes | Soldier | Moves ended | Held | Median hold | Total held | Share of leader time | Ends |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| Sparse | leaders | 110 | 79 | 7.2 s | 667 s | about 10% of about 6,500 leader-seconds | order resumed 48, arrived without a hold (nothing to return to) 21, threat lost 16, max hold 8, timed out 6, resume duty 5, other 6 |
| Dense | leaders | 52 | 39 | 7.5 s | 324 s | about 17% of 1,920 | order resumed 26, nothing to return to 13, threat lost 7, max hold 3, other 3 |
| Sparse | followers | 145 | 129 | 8.2 s | 1,424 s | | threat lost 84, outside held position 20, order replaced 10, order resumed 9, max hold 8, other 14 |

- **Leader time.** It is counted as 300 s per leader in the assault and 240 s in the other scenes. A dead leader's successor counts too, so this is an estimate.
- **Hold length.** Holds sit near their floor. The quiet window is 5 s, and only 8 of 79 reached the maximum.
- **Loosening holds.** Releasing every leader 2 s earlier would return 2–4% of his time, and he would leave cover under fire sooner. That is not the lever.

Leader time shares from the benchmark (master side of `ab1-eec132e99dc2`, 8 trials per scene):

| Share of a leader's samples | `trace_assault` | `trace_sustained` | `trace_dense` |
| --- | ---: | ---: | ---: |
| In a bCombat cover move (`leadTask`) | 0.04 | 0.12 | 0.13 |
| Holding bCombat's movement claim, move included (`leadHeld`) | 0.09 | 0.30 | 0.35 |
| Standing on MOVE with no bCombat claim (`standMoveLead`) | 0.52 | 0.26 | 0.26 |

The untraced A/A run `ab1-dfc98fe69cad` agrees. In the assault, `leadHeld` read 0.14 and 0.15 and `standMoveLead` 0.45 and 0.38. In the sustained scene they read 0.29 and 0.32, and 0.27 and 0.23. bCombat's reactive cover cycle takes 9–38% of a leader's time, about half of it in the hold.

- **With damage off**, the cycle and standing on MOVE take about equal time. That is close to last night's diagnosis on `claude/advance_under_contact` (about 40% for the cycle, in the damage-off scene).
- **With damage on**, standing on MOVE (Arma's own stop-and-go) takes three to six times as long as the cycle.

**4. Is the search blind ahead?** Not by radius or count. Effectively yes by score, in the sparse layout.

- **Radius.** 85% of leaders' decisions (388 of 457) were taken standing, so they searched the full 40 m. The moving reach (about 20 m) applied to the rest.
- **Count.** At most 7 fixture objects (sparse) or 11 (dense) lay within reach, never above the 16-object limit.
- **Score.** The search is not directional, but every candidate scoring zero or below is dropped before the comparison. In the sparse scenes that removes nearly every forward spot: 37 were in the full search and only 6 reached the comparison.

The fixture is only VR barriers. Town or forest cover could cross the 16-object limit and change these counts. That is not checked.

## Proposed change

**Where it acts.** Only in the reactive cover comparison (`bcombat_fnc_evasive_cover` → `cover_situation` → `cover_choose`), only for a soldier under incoming fire or hit, only when he has a **route duty** (`bcombat_fnc_cover_route_duty`, [movement.sqf](../../addons/main/lib/movement.sqf)):

- His squad is AI-led and its current waypoint is an unfinished MOVE.
- The leader is local, alive, his own command is MOVE and Arma plans his leg to that waypoint (`expectedDestination` LEADER PLANNED within 3 m of it). A mission `doMove`, `doStop`, HOLD, GUARD or SENTRY point, a bCombat hold of the leader or a player's order gives no duty, for him or his men.
- **The leader** is bound to the head of his squad: a point `bcombat_cover_route_lead` (20 m) from the middle of his men toward the waypoint. Cover ahead cannot carry him away from them, and a leader already 20 m ahead is pulled back, not forward.
- **A member** following his formation (`in_formation`) is bound to his formation place, and only while that place lies nearer the waypoint than he does.

**The term** ([cover.sqf](../../addons/main/lib/cover.sqf) `cover_score`, named `route` in the decision log). With *g* the metres a candidate brings him nearer his duty point and *w* = `bcombat_cover_route_weight` × (1 − ½ × pressure):

- *g* > 0 earns *w* × min(*g*, `bcombat_cover_route_cap` = 15).
- *g* < 0 costs *w* × 1.5 × |*g*|, the existing back weight.
- The "closer to the threat" penalty (2 points per metre, scaled by 1 − drive) is charged only on the approach that is not progress along the duty. Closing on the enemy along the way he has to go is his order, not a risk he chooses.
- The heading credit (drive × 1 point per metre along his planned leg, at most 10 m) is dropped when a duty exists, so the same ground is not paid twice.

**What stays decisive.** An incoming move still needs hard cover at the spot (`cover_destination_protected` with the close probe), so an exposed or soft spot never becomes a candidate. Full against low height, travel (1 point per metre), exposure beyond 14 m (1.5 per metre), the path term, the slot cost and the engagement bonus are untouched. Stay and Continue get no route term, as they get no progress or slot term today.

**Bound.** `cover_move_bound`, the upper bound that lets a protected Stay skip the search, now adds (*w* + path shelter − 1) × route cap for a soldier with a duty, in place of the heading's drive × forward weight × forward cap. The gain cannot exceed the travel, so the bound still holds.

| Situation | Expected result | Reason |
| --- | --- | --- |
| Leader walking north under light fire, a wall 12 m to his side, another 13 m ahead | Wall ahead (setting off: wall to the side) | 13 route points and no closer penalty against −6.6 for the side wall (test C1) |
| The same, nothing protected ahead | Wall to the side | No candidate ahead exists: protection is a hard filter |
| A soft spot ahead, hard cover to the side | Hard cover | Base 18 against 45 (test R2) |
| Low cover 4 m ahead, full cover 3 m to the side | Full cover | 10 points of height outweigh 4 route points (test R2) |
| HOLD waypoint, `doStop`, leader holding cover, waypoint deleted, setting off | Today's choice | No duty (test G1) |
| A member level with or ahead of his formation place | Today's choice | No duty: he is not pulled ahead of his squad (test G1) |
| Waypoint moved after he reached cover | He follows the moved waypoint | Ordinary hand-back by the cover task (test E1) |

**Ownership.** No new command site, claim, cooldown or unit variable. The duty lives in the decision snapshot only, so there is nothing to clear on locality change. The existing `task_move_to_cover` issues the move, the arrival `doStop` and the hold, and `task_rejoin` hands him back. The [command inventory](../command_ownership.md) is unchanged.

**Rejected.**

- *Widening the search for a soldier in motion.* A walking soldier searches 14 + 26 × drive metres, about 20 m. The measurement shows that most decisions are taken standing, with the full 40 m, so this would change little.
- *A bonus without the penalty waiver.* With the enemy ahead every metre of progress is also a metre closer to him, so a route credit below 2 points per metre cannot overcome the closer penalty, and one above it would pull a soldier ahead of every flanking wall too.
- *Binding the leader to the waypoint itself.* Nothing then stops him outrunning his squad one cover at a time.
- *A larger route weight or cap.* The forward candidates that lost were about 35 m away and lost by about 75 points (below). Closing that gap would mean paying a soldier to run 35 m toward the enemy under fire, which is what the travel and exposure terms exist to prevent.

## Implementation and verification

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| Benchmark for the stalled advance | `bench_advance_contact` (cherry-picked from `ad66029`); fixture moved to `bench/advance_contact_body.sqf`. New metrics: `leadTask`, `leadHeld`, and the direction and length of cover moves (`coverFwd`, `coverSide`, `coverBack`, `coverGain`, `coverLen`) | Same scenes and metrics as before, plus the new ones. A/A runs `ab1-34cd92bdece7`, `ab1-dfc98fe69cad` |
| Decision trace | `bench_cover_ahead`, `bench/cover_trace.sqf`, `docs/research/probes/cover_ahead/read.py` | Every container clean. The reader answers questions 1–4 above |
| Route duty | `bcombat_fnc_cover_route_duty` (movement.sqf), `cover_situation` and `cover_route_ctx` (utility.sqf) | `test_cover_ahead` G1: leader head point, follower slot, and no duty with the setting off, on a HOLD waypoint, after `doStop`, at the slot or once the waypoint is gone |
| Route term | `cover_score` (cover.sqf), `cover_pool` and `cover_move_bound` (utility.sqf) | R1: arithmetic, cap, terms sum, and the closer penalty kept for an approach off the duty's direction. R2: protection decides. C1: on a walking leader, side wall with the setting off, wall ahead with it on |
| Hand-back | none: existing `task_move_to_cover`, `task_rejoin` | E1: the real task carries the leader to the wall ahead (2.1 m from the target), holds him, and he follows the moved waypoint with no STOP left |
| Setting | `bcombat_allow_cover_ahead`, off by default | `test_settings_init`: 87 settings, default off |

**Rejected or abandoned.** The plan was to keep the prototype only if forward cover was often available and narrowly lost. Neither held, so it stays off. E1 reads the arrival from the owner log rather than polling for STOP. The first version of E1 polled for STOP and failed once: the leader was 76 m past the wall with no STOP. Its cause was not established, because the message did not include the owner log. The rewritten check logs the owner log and passed twice (alone and in the full suite).

## Results and handoff

**Prototype against master.** `ab1-4bbf44b90a88` is `python3 tools/run_tests.py ab --base c1302e7 --head 639888b -k bench_advance_contact --repeat 4 -j 8`. That gives 8 trials per scene and side. `639888b` has the setting on by default and is otherwise the tip. The same-build control `ab1-dfc98fe69cad` (c1302e7 against itself) used the same mission. Both were reviewed with `tools/analyze_benchmarks.py --noise`. Every container finished with no fixture failure and no script error.

| `contact_assault`, damage on, 150 s | Master | Prototype | Δ, repeats | Same-build Δ, repeats |
| --- | ---: | ---: | --- | --- |
| Mean gain, m | 78.6 | 88.4 | +9.8; 3 up, 1 down (−30 to +53) | −21.0; 2 up, 2 down (−75 to +4) |
| Leader's gain, m | 104.7 | 82.9 | −21.8; 3 down | −20.5 |
| Slowest man's gain, m | 31.3 | 42.1 | +10.8 | −29.5 |
| West alive of 12 | 11.25 | 10.62 | −0.62; 3 down, 1 level | −0.38 |
| East alive of 6 | 1.25 | 1.12 | −0.12 | +0.75 |
| Exposed share | 0.36 | 0.29 | −0.07; 3 down | −0.00 |
| Stops of 10 s or more per man | 2.59 | 2.26 | −0.34; 4 of 4 down | +0.05 |
| Cover moves per man | 0.75 | 0.43 | −0.32 | −0.03 |
| Forward share of cover moves | 0.40 | 0.51 (7 of 8 trials had one) | +0.12 | +0.13 |

| `contact_sustained`, damage off, waypoints moved at 75 s | Master | Prototype | Δ, repeats | Same-build Δ |
| --- | ---: | ---: | --- | --- |
| Mean gain by 75 s, m | 31.5 | 32.3 | +0.9 | +3.3 |
| Leader's gain, m | 50.8 | 51.5 | +0.7 | +3.3 |
| Forward share of cover moves | 0.41 | 0.58 | +0.18; 4 of 4 up | −0.07 |
| Backward share | 0.26 | 0.09 | −0.17 | −0.08 |
| Metres gained per cover move | 5.2 | 9.5 | +4.3; 4 of 4 up | +1.1 |
| Leader holding bCombat's claim | 0.27 | 0.33 | +0.06 | +0.02 |
| East gain after the waypoint edit, m | −0.3 | 5.3 | +5.6 | +0.2 |
| Leaders' east gain, m | −2.7 | 10.5 | +13.2 | +0.9 |

In the traced scenes (`ab1-eec132e99dc2`, 8 trials each), the mean gain was:

- `trace_assault`: 98.7 → 103.2;
- `trace_sustained`: 30.4 → 30.5;
- `trace_dense`: 46.6 → 48.3.

The leaders' gain went 103.6 → 104.7, 50.3 → 44.5 and 65.1 → 58.4.

**What the term changed in the choice** (trace, prototype side; the master side is in the measurement section):

| Scenes | Soldier | Cover moves with a duty | Forward | Sideways | Back | Mean gain along the route |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Sparse | leaders | 122 | 30% | 43% | 28% | +2.1 m |
| Sparse | followers | 86 | 47% | 40% | 14% | +8.7 m |
| Dense | leaders | 65 | 40% | 42% | 18% | +4.0 m |
| Dense | followers | 46 | 50% | 43% | 7% | +10.7 m |

**Regressions.** `ab1-8a10b2ba7670` is `ab --base c1302e7 --head 639888b -k bench_steady_travel,bench_cover_launch,bench_cover_waypoint,bench_cover_route,bench_evasive_cover,bench_advance --repeat 2 -j 8`. The filter also matched `bench_advance_contact`. All containers were clean. There was no change in obeying or following orders:

- `route_edit`, `route_unchanged` and `route_returns` all obeyed at the same rates;
- `launch_*` started the same;
- `travel_*` all arrived.

The analyzer shortlist held only live-fight measures and one timing:

- **`return_shelter`:** first step walk 6 → 9 of 18;
- **`advance_normal`:** leader advance +23 m (2 of 2 up);
- **`live_duel_40m`:** idle +3 s (2 of 2 up);
- **`sheltered_fight_burst`:** 0.29 → 0.35 ms per cover decision (2 of 2 up). The soldier has no route duty there, and `sheltered_burst` moved 0.36 → 0.37. This was not checked against an A/A.

**Evidence for.**

- The term does what it says. Followers take cover nearer their place, and the forward share in `contact_sustained` rose in 4 of 4 repeats against a falling A/A.
- Following a moved waypoint was not hurt (east gain, test E1).
- Exposure and long stops were lower in the assault.

**Evidence against.**

- No difference in squad gain beyond the same build's spread (±21 m in the A/A, 78.6 to 107.0 m on master alone across two runs).
- The leaders' gain was lower in 3 of 4 repeats in the assault, and lower in the sustained and dense trace scenes. Each fell within the same build's spread, but none favours the change.
- West losses were slightly higher (10.62 against 11.25 alive), within the A/A.
- The premise failed: forward cover is rarely near in the sparse layout and loses widely in the dense one. Even a perfect bias acts on about one cover move per man per fight.

**What is confirmed and what is inferred.**

- **Confirmed (automated, this branch):**
  - the measurements above;
  - the guards G1, R1, R2, C1 and E1;
  - no fixture failure or script error in any benchmark container;
  - no change in order-following in the cover waypoint and launch benchmarks.
- **Inferred:**
  - That standing on MOVE in the assault is Arma's COMBAT stop-and-go, and that it is the leader's main brake there. This rests on time shares. Nothing was switched off to prove it. Why a leader waits between legs is not probed (*verify*).
  - That a follower who goes farther forward gains nothing for the squad because he is held, then returns to his place. The trace shows the longer forward moves, but not what the squad did next.
- **Not checked:**
  - a human playtest;
  - the 24v24 teamfight harness;
  - towns, forests and other dense object fields, where the 16-object limit could bind;
  - player-led squads in play (the guard is code-reviewed and tested only through `cover_route_duty`).

**Playtest.** Not worth the maintainer's time for this prototype: it does not move the squad. If it is tried anyway, use an AI squad on a Move waypoint through scattered walls toward known defenders, with the setting on and then off.

- **What should happen:** members who take cover pick the wall ahead toward their place more often than one to the side.
- **Signs of failure:**
  - a leader who runs ahead of his men;
  - a member who runs 20 m or more toward the enemy and is hit on the way;
  - a STOP left behind;
  - anything at all in a player-led squad.

**Verification of the tip.** The guards and the full suite ran on `478f038`. Its addon and mission are those of `e403a3a`. Every benchmark above used the same mission with the `639888b` addon (setting on). Later commits change only documentation and the reader.

- **Tier 1.** `hemtt check` and `hemtt build --no-bin` pass.
- **Tier 2.** `python3 tools/run_tests.py self-test` passes.
- **Tier 3.** `python3 tools/run_tests.py --hc -j 4` passes 92 of 92, with no script errors or warnings and `test_hc_locality` passed.
- **Guards.** Also run alone: `-k test_cover_ahead,test_cover_decide,test_settings_init`, 3 of 3.

The earlier guard run on `59fc99a` had two failures:

- **`test_cover_decide`.** A hand-built situation without the incoming flag left the route context undefined. Fixed in `44ab2b0`.
- **`test_cover_ahead` E1.** See the verification notes above.

**Next action.** The tip has the setting off by default. Do not merge the prototype commits:

- `a798cf2`: route duty, route term and setting;
- `44ab2b0`: bound fix;
- `e403a3a`: default off.

The measurement commits can be merged on their own if wanted:

- `cebcd39`, `0ff95e1`, `d7171a8`: benchmark, trace and reader;
- `c96d1e8`, `478f038`: dense scene and reader additions.

They register their own benchmarks and run on master: the master side of every trace run was clean. The guard tests (`59fc99a`, `639888b`) belong with the prototype.

Measured from here, two levers remain:

1. **The leader's stop-and-go on MOVE in the assault** (`standMoveLead` 0.52). This is Arma's COMBAT pace. It is the roadmap's second next step: whether bCombat should give its COMBAT order back.
2. **Under sustained fire, how often a leader on a live route takes reactive cover at all** (`leadHeld` 0.30–0.35). Where the cover lies and how the hold ends were measured here and are not the problem.

`bench_cover_ahead` with `leadTask`, `leadHeld` and `standMoveLead` can measure either.
