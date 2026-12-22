# Keep Moving Under Fire: review and merge

23 December 2026 · [Coordinator desk](README.md) · Merged in `9dedbdf` from `claude/movement_execution` at `3763ed8`

**Merged, unreleased.** Two things are open: [the hidden civilian](#the-hidden-civilian) that plans a route, to settle before a release, and [the suite on dev2](#the-suite-on-dev2), which fails by turns on master as well. Numbers and the landed revision are in the plan's [integration section](../plans/steady_travel.md#integration-on-master). The [study](../research/movement_execution.md) has what else was tried.

## What it does

When a new enemy appears, Arma plans a soldier's walk to cover anew and he stands upright in the open while it does. A direct hop moves him by animation, which the engine cannot hold, but could only go two straight legs and 12 m. A hop can now follow a route: the straight line where a man's width is clear, otherwise a path from `calculatePath`. The cover task uses it in two places. Under incoming fire the whole way to cover is one run, up to 60 m outdoors. And an engine walk that makes no headway for 1 s, or 0.6 s after the first step, is taken over. The choice of cover, admission and priorities are unchanged. Setting **Keep Moving Under Fire**, on by default.

## How it came in

1. **22 December.** An independent session delivered `7198291`. The coordinator reviewed it: sound, one fix wanted, the cleanup of a planning agent whose request gets no answer.
2. **22 December.** The maintainer played `7198291` in a hosted game with Zeus. Movement was very good and a lot smoother, timing and decisions well tuned. Soldiers seemed to be drawn at a low frame rate while they turned on a run.
3. **23 December.** The contributor delivered `3763ed8`: the turning fix for all direct hops, a soldier passing a squadmate by a point beside him, and the agent cleanup.
4. **23 December.** The maintainer told the coordinator to merge if the review was positive with nothing blocking, and later the same day not to hold the merge for the test suite. No second playtest. No release.

## The second review

All on dev2 at `3763ed8`. Each item has its figures in the [plan](../plans/steady_travel.md#integration-on-master).

- **The turning fix holds up.** `setDir` on every frame left a runner standing still on most drawn frames. He is now turned with `setVectorDir` once after each of his own simulation steps, found through `getUnitMovesInfo`. The coordinator repeated the contributor's drawn-motion probe on both builds: frozen frames while turning fell from 71% to none. It changes every direct hop, the 12 m ones that shipped in v1.28 too, and is not behind the setting. Ordinary hops are level against master in the benchmark.
- **The benchmark gains hold** against master on the new revision.
- **The agent cleanup works as far as it can.** An unanswered agent is deleted after 0.15 s and at least five frames and cannot be hurt. See below for what remains.
- **The suite** passed cleanly once in five runs. See below.

## The hidden civilian

`calculatePath` plans on a hidden `C_man_1` of side CIV. The class argument does not change that: `"B_Soldier_F"` gave the same agent. The first review had him standing on the cover. A closer probe shows the sequence:

1. He is created on the **starting point**, which is the soldier's own spot, and stands there while the route is planned, 2 to 4 frames at 62 frames a second. Moved away at once, he plans from where he was moved to, so he cannot wait elsewhere.
2. When the answer arrives he is on the **destination**. bCombat deletes him in that frame and a trigger on the cover saw nothing in 120 of 120 requests.
3. Without an answer he stays on the destination for 0.16 s now, where it used to be about 0.3 s.

What a mission sees: a trigger evaluated every frame catches him on the starting point every time (16 of 16). A trigger on the default half-second interval caught him 2 times in 32 there, and an unanswered one on the cover in 19 and 15 of 60. None of 120 requests went unanswered on this build. 2 of 30 did in the first probe.

**Why it was not held back.** An **Anybody present** trigger over a soldier is already on because of him. The exposed case is a **Civilian present** trigger over a place where soldiers fight, such as an escort's destination. That is narrow, the setting turns it off, the readme says so and nothing is being released. **It would hold up a release.** Mission tangentiality is the first principle and a mission maker cannot diagnose a civilian who exists for three frames.

**Untried.** Planning with an agent of the soldier's own class, made with `createAgent`, `setDestination` and a `PathCalculated` handler. Side-based triggers over the soldier would already count him. It might also allow one agent per machine instead of one per request, which would stop `EntityCreated` firing for each. Whether such an agent answers like the engine's own is not known.

## The suite on dev2

On 22 December the full suite passed at the first attempt on master twice and on `7198291` once. On 23 December it did not.

| Run | Merged build `3763ed8` | Master `72629aa` |
| --- | --- | --- |
| Full suite alone, three runs | Failed 2, 1 and 1 tests | Not run |
| Full suites side by side, master started first | Failed 2 | Passed 89 of 89 |
| Full suites side by side, branch started first | Passed 91 of 91 | Failed 2 |
| `test_fire_bearing` and `test_attack_codex` alone, 16 repeats | 16 of 16 | 16 of 16 |
| `test_attack_cover`, `test_cover_launch_waypoints` and `test_c3_hop_guards` alone, 20 repeats | 16 of 20 | 15 of 20 |

The failing tests were `test_attack_cover` (three full runs of the branch, cases K1 and K2), `test_attack_codex` (once on each build), `test_fire_bearing`, `test_initiative` and, on master, `test_hc_locality`. In both side-by-side rounds the build started second failed. The K1 failures end the same way on both builds: the walk under an `ATTACK` times out, which the test accepts neither as an arrival nor as being dragged off.

**Reading.** Timing sensitivity on that machine on both builds, not a regression from this merge. That is a judgement from few runs. The maintainer decided to merge without waiting and intends to have a subagent commissioned to look into it.

**For that investigation.** Why did the same machine pass at once a day earlier? Does a build started beside another get fewer boot slots or less CPU, and is that what fails it? Does `test_attack_cover` need a third accepted outcome for K1, or is the time-out a fault? When `test_fire_bearing` failed its first assertion, its later lines raised 111 script errors from undefined variables, which hides the real failure. The roadmap already lists [cover travel under ATTACK](../decision_roadmap.md#mission-compatibility-and-reliability) as intermittent.

## Findings that stand from the first review

- **`disableAI "MOVE"` during a run is not seen and is lifted at the end.** A run of 60 m makes the window several times longer than a 12 m hop. Nothing distinguishes the mission's lock from the hop's own. Mission makers are told to use `PATH`, which stops any hop and keeps its lock.
- **Changes that are not behind the setting.** `PATH` stays on during every direct hop. The vanilla pause to fire no longer applies to a soldier with a bCombat task. The turning fix applies to every hop. Turning the setting off does not give the previous master's exact behaviour.
- **Unseen.** The turns after the fix. Town clutter, slopes and a client's view on a dedicated server. The route is shortened in one unscheduled call whose cost in clutter is unmeasured.
- **Older, found by the contributor.** A soldier can slide 1.4 to 2.2 m in one frame as he stands up after a hop under an `ATTACK`, about 1 run in 20 of one test case on both builds.

## Where it fits

It is execution, not a new decision, and it closes the oldest open defect in the cover move. It leaves the [stalled advance during contact](positioning_playtest.md#recount-by-how-far-the-fight-had-got) alone, because those soldiers have no task. It does supply the carrier that a protected next position along the route would need: a run the engine cannot hold.

## Next

1. The maintainer watches the turns in ordinary play.
2. Commission the look into the suite when the maintainer opens it.
3. Before a release, try the own-class agent or accept the stated limit.

The coordinator's probes, traces, suite logs and benchmark reports are in the main checkout on dev2 under `tmp/coordinator_takeover_2f85167/movement_execution_review/`, the second review in `r2/`.
