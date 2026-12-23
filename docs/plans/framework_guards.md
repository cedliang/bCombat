# Leaving a claimed soldier to the mission

[Mission tangentiality in the charter](../../AGENTS.md#1-charter-what-bcombat-is-and-is-not) · Awaiting review, 23 December 2026 · Base `67a037c` (1.29) · Work `claude/framework_guards`

## Decision and scope

A mission or a framework owns its soldiers. A [reading of Antistasi, ACE, ZEN and CBA](../research/framework_compatibility.md) named two places where bCombat may take one back in the middle of a dash to cover: it can play its stop animation over a pose the mission has just given, and it can switch AI features back on that the mission has switched off in the meantime. It also asked what a change of machine does to that state.

Both conflicts are real. So is one of the two questions about machines. This record covers the reproduction, the fixes and what they leave open. There is no setting, since yielding to the mission is not optional. An ordinary dash, its brake and its hand-back stay as they were.

Left alone on purpose: the skill arithmetic on a suppressed soldier (conflict 2 of the reading) is being changed on `claude/skill_baseline_fix`.

## Evidence before implementation

All of it from VR on engine 2.22, with 1.29 and CBA. **No framework was loaded.** Scripted stand-ins make the same calls in the same order, among them the ones Antistasi's surrender makes.

**Confirmed** on `67a037c`:

| Case | bCombat 1.29 | Control |
| --- | --- | --- |
| Surrender during a dash: the hands-up pose is lost and the soldier kneels with the rifle | 12 of 12 | Without bCombat 0 of 16 lost. A bCombat soldier standing still: 0 of 4 lost |
| `MOVE`, `TARGET` and `AUTOTARGET` are back on under that surrender | 12 of 12 | 0 of 16 |
| A revive animation given in mid-dash (`ANIM` and four more features locked, not captive) is broken off after about 1.7 s | 8 of 8 | 0 of 4 |
| A soldier whose animation is locked is thrown prone under fire | 6 of 6. A revive animation is cut short, 3 of 3 | Captives never reach that step, 3 of 3 |
| A suppressed soldier goes from the server to a headless client and back: the prone or crouched stance stays although the suppression is gone | 3 of 3, still there 46 s later | |
| A soldier in a dash changes machine: features or speed cap left behind on either machine | None, in both directions | |

Runs `9edc2673` (surrender, revive, features), `4c60bca0` (prone, machines). The probes behind them were scratch missions. The two tests keep what they found.

**Engine facts** the design rests on, each from a probe of its own:

- A feature is one flag without an owner. A second `disableAI` changes nothing a script can read and raises no event. One `enableAI` clears both.
- Scripted animations ignore an `ANIM` lock. A standing soldier under it does not walk on `doMove` (3 of 3, 0 m in 10 s). A running one runs straight on (39 to 50 m in 10 s).
- The body takes up an animation order at its next update, 0.00 to 0.19 s later, and names it then in `AnimChanged` (36 of 36 for `playMoveNow`, `playActionNow` and the Surrender action, on the server and on a headless client). `animationState` follows 0.04 to 0.37 s after the order. Until that update nothing shows a pending order, and any immediate stop erases it (`playMoveNow`, `playActionNow` and `switchMove`: 0 of 40 poses survived one). `switchMove` raises no `AnimChanged`, but its state reads at once.
- `disableAI`, `forceSpeed` and `setUnitPosWeak` act on the machine that called them. The new owner finds features on, no cap and stance `Auto`. The old one still holds all three when the soldier comes back.

## Proposed change

**One predicate.** `bcombat_fnc_body_claimed` is true for a captive and for a soldier whose `ANIM` is switched off. bCombat never switches `ANIM` off, so the lock is always somebody else's.

| Situation | Result | Reason |
| --- | --- | --- |
| Claimed during a dash or while it brakes | The dash ends in that frame and plays nothing. Half a second later bCombat ends its own stride, if nothing else has started on the body | The pose is played once. Checking every 0.08 s or braking first would replace it. A stride left alone never ends |
| `ANIM` locked during any bCombat action | At its end `MOVE`, `TARGET`, `AUTOTARGET` and `FSM` are owed (`bcombat_owed_ai_state`) and given back once `ANIM` is free and no other action holds them. `FIREWEAPON` and the speed cap return as before | Scripts that pose a soldier lock those along with `ANIM`: ten of the eleven places read |
| `ANIM` locked before the action began | Everything returns at the end, as in 1.29 | The features were on, so the mission had left them on. Owing them would take a posed guard's targeting away for good |
| `ANIM` locked on an ordinary walk to cover | `can_reposition` is false. The task ends and gives no command. A hold keeps its place, as under a `PATH` lock | He would not walk anyway |
| Thrown prone by suppression | Not on a claimed body. The stance request stays | One condition in `suppression_step` |
| Back from another machine | Any weak stance bCombat held goes back to `AUTO`, if it still reads the same | 1.29 did this for a peek's stance only |

Ownership is in the [command inventory](../command_ownership.md#23-by-engine-resource). The hop still ends through `hop_end` alone. `settle_ai_state` runs with every snapshot, every restore and the maintenance tick, so an owed feature needs no timer.

**What each alternative gets wrong**

| Candidate | Why not |
| --- | --- |
| No animation on a claimed body, ever (the guard the reading proposed) | The run cycle does not end by itself. A captive nobody poses runs 17.6 m in 6 s and rests after about 20 m. Under an `ANIM` lock he is still running after 20 s and 59 m. 1.29 stops him within 1.3 m |
| Brake at once, as 1.29 | Erases the pose that came with the claim |
| Wait, then stop if `animationState` still shows the stride | Misses a pose that has been ordered and not yet taken up |
| Time the stop to the animation step | No gain |
| Stop with `switchMove`, or queue the stop with `playMove` | The first erases a pending pose like the others. The second waits out the run cycle, about 6 s |
| Give features back only if none of them has changed | Nothing changes, see the first engine fact |
| Hold them back while the soldier is captive | Misses the revive. A captive may also be left free to move on purpose |
| Use `FSM` or `PATH` as the witness instead of `ANIM` | bCombat switches `FSM` off itself. Surrenders do not lock `PATH` |

### The pose that comes late

The half second of waiting moves a blind spot, it does not remove it. A pose ordered less than about 0.2 s before bCombat's own stop is erased unseen. In 1.29 the stop came with the claim, and so does the pose of every framework read. Now the stop comes 0.5 s later. Ten soldiers per delay, `up` counts the poses that stood after 9 s:

| Pose sent after the claim | 1.29 (8 each) | Watching only the state | Listening for `AnimChanged` (chosen) |
| --- | ---: | ---: | ---: |
| 0 s | **0/8** | 10/10 | **10/10** |
| 0.1 s | 8/8 | 10/10 | 10/10 |
| 0.2 s | 8/8 | 9/10 | 10/10 |
| 0.25 s | not run | 9/10 | 10/10 |
| 0.3 s | 8/8 | 8/10 | 10/10 |
| 0.35 s | 8/8 | 6/10 | 9/10 |
| 0.4 s | 8/8 | 2/10 | 7/10 |
| 0.45 s | 8/8 | 2/10 | 4/10 |
| 0.5 s | 8/8 | 0/10 | 4/10 |
| 0.55 s and 0.6 s | 16/16 | 20/20 | 20/20 |

Runs `7584bf3d`, `29220c18` and `9907bd07`, about 30 frames a second. [Replay](../research/probes/framework_compatibility/README.md).

- **Which poses fall into it.** Of the framework code read, none: `playMoveNow` or `switchMove` comes in the same script as the claim. A scheduled script on a loaded server can put a few tenths of a second between the two, and then the pose can be lost. ACE's surrender and handcuffs would put theirs back.
- **Queued poses** (`playMove`, `playAction`) wait for the stride to end and are lost on both builds, 0 of 12. Antistasi's AI medic takes up a drag with `playAction "grabDrag"`. A medic would have to be claimed in mid-dash for it to matter.
- **Unposed soldiers** come to rest 2.4 to 3.0 m from the claim, against 0.6 to 1.2 m in 1.29.

## Implementation and verification

| Step | Functions | Check |
| --- | --- | --- |
| Body | `body_claimed`, `can_reposition`, `describe_ineligibility`, `hop_eligibility` (`predicates.sqf`); `hop_start`, `hop_tick`, `hop_may_brake`, `hop_let_go`, `hop_end` (`hop.sqf`); one condition in `suppression_step` | `test_framework_guards` F1 to F4, F6 to F8, F10 |
| Features | `save_ai_state`, `restore_ai_state`, `settle_ai_state` (`unit.sqf`); two calls in `maintenance.sqf` | F1, F4, F5, F9 |
| Machines | `on_unit_local` (`unit.sqf`) | `test_hc_framework_guards` L1 to L3 |

A soldier who does not get his pose, who keeps a feature locked after the framework has released him, or who runs on after a claim, would mean revising this. So would a dash that brakes or hands back differently from 1.29.

## Results and handoff

**Both conflicts are fixed as far as the engine allows, and the stance is released after a round trip.** As repeats `test_framework_guards` passes 10 of 10 (`546ca7dc`) and `test_hc_framework_guards` 10 of 10 (`c9105b53`). On 1.29 the first fails in every case but F10 (`dda0bfee`, one run with each failure listed). The second fails 5 of 5 (`2bc84202`), in L1 and L2 and never in L3.

| Check | Result |
| --- | --- |
| `hemtt check`, `hemtt build --no-bin`, `run_tests.py self-test` | Pass |
| Full suite with a headless client, `-j 4`, twice (`8848d656`, `93bfde29`) | 92 of 93 both times, no script errors. The one failure is `test_hc_locality`, below |
| `ab --base 67a037c --head .`, five benchmarks a hop can reach, 4 repeats (`ab1-0156e08f0286`, 548 trials a side) | Every dash, brake and hand-back measure agrees with 1.29. All walks arrive |

The comparison covers `bench_hop`, `bench_evasive_cover`, `bench_cover_launch`, `bench_launch_reaction` and `bench_steady_travel` at 30 frames a second. One scene stood out: a follower of a standing leader took his first step 0.30 s later on this build (0.21 s standard error, 16 walks a side). Repeated with 40 a side the difference was 0.09 ± 0.14 s (`ab1-9bfeb99de471`), against 0.00 ± 0.14 s for 1.29 against itself (`ab1-688c00923fa4`). A delay under about 0.2 s in that scene is not ruled out. Nothing in the change runs in it.

**`test_hc_locality`** failed in both full runs at one check, the walk after the group returns from the headless client. [That check is known to fail now and then](../research/suite_reliability.md#test_hc_locality-shared-ground-at-the-edge-start-a-late-hand-back-walk), and other branches show it in 10 of 60 full runs on the same day. It is not this change:

| | Alone, 10 copies | Its shard replayed in order, 5 copies | Full runs |
| --- | ---: | ---: | ---: |
| 1.29 | 8 passed (`e8db0000`) | 4 passed (`2bc84202`) | |
| This branch | 10 passed (`b81b553f`) | 5 passed (`1deaedf8`) | 0 of 2 passed |

The soldier in that scene has a mission stance and no bCombat one, so nothing here acts on him. What decides the result is how soon the group is back. When it came back 9.3 to 9.5 s after the test's clock started, the check failed 4 of 7 times on the two builds together. When it came back within 2 s it failed 1 of 25. The clock runs from the end of the cover hold and not from the return, so a late return leaves half the time and a start 10 m farther away. Starting it at the return would probably settle the check. That test is not changed here.

`test_cover_launch_waypoints` ran as an extra test at the end of the replayed shard and failed on both builds alike, 5 of 5 here and 4 of 5 on 1.29. It passed in both full runs.

**What was not checked**

- No framework was loaded and no player was present. The [server checklist](../research/framework_compatibility.md#checklist-for-a-server-with-the-frameworks) lists what to confirm.
- A lock without `ANIM` that arrives during an action is still lifted at its end. The engine offers nothing to tell it by.
- The native lean's exit can still animate a captive whose `ANIM` is free. The lean is off by default, and firing from cover is being changed elsewhere.
- The danger FSM's own pause sets `forceSpeed 0` for 4 to 8 s outside the save and restore. What a change of machine in that window leaves behind was read, not run.
- A strong `setUnitPos` given on the server read `Auto` after a round trip on both builds. That is the engine's or the test scene's doing and was not followed up.

**In play.** Take a position by assault and watch the moment its defenders give up: everyone's hands should go up, and nobody should keep turning to the fight. Watch medics work under fire. Then watch ordinary dashes to cover, which should look exactly as in 1.29. A soldier made captive without any animation now runs on for up to 3 m before he stops.

**Next action** — Coordinator review of `claude/framework_guards`. After the merge, run the server checklist with the real frameworks.
