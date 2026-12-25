# Moving starts

[Question, criteria and answer](../../moving_start.md) · Load the [testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md) first.

Two probes. The first watches shipped bCombat in fights, the second compares ways to take a moving soldier to cover, one man a lane. The [build](../../../plans/moving_start_build.md) added [two arms](#the-build-in-two-arms) to the first and measures its lanes with a [bench of the harness](#the-build-in-lanes). Both probes take their turn in the [host's queue](../../../../.agents/skills/arma-queue/SKILL.md) through the harness, run at normal speed, and change nothing under `addons/`. Raw logs stay in `.hemttout/`.

## Fights

[fights/run.py](fights/run.py) plays the ambush of the [first-contact arms](../first_contact/arms/arms.sqf) with a shipped squad in every field and follows each cover request frame by frame. [fight.sqf](fights/fight.sqf) names the records. The mission wraps `bcombat_fnc_owner_log` and `bcombat_fnc_hop_probe`, calls them as they are and reads what they return.

```sh
python3 docs/research/probes/moving_start/fights/run.py 16 --kind cover --range 80 --fps 60 --out OUT
python3 -I docs/research/probes/moving_start/fights/read.py OUT
```

The panel of the report is these runs, by first mission number:

| Scene | 60 frames a second | 30 frames a second |
| --- | --- | --- |
| Low barriers, 80 m | `--first 0` and `16`, 8 each | `--first 8` and `24`, 8 each |
| Low barriers, 200 m | `--first 100`, 8, and `108`, 4 | `--first 112`, 8, and `120`, 4 |
| High walls, 80 m | `--first 200`, 8 | `--first 208`, 8 |
| High walls, 200 m | `--first 300`, 8 | `--first 308`, 8 |
| No cover | `--kind open`: 80 m `--first 400`, 200 m `500`, 4 each | 80 m `404`, 200 m `504`, 4 each |
| From the side, `--bearing 100` | `--first 600`, 8 | `608`, 8 |
| On patrol, `--mood SAFE` | `--first 700`, 4 | `704`, 4 |

Missions 17 (low barriers, 80 m, 60 frames) and 215 (high walls, 80 m, 30 frames) had soldiers stuck in the drag pose, a [known fault of the test host](../../suite_reliability.md). The reader finds such missions and leaves them out. `--first 32` with one mission and `--first 216` with one mission took their places.

**Reach.** [reach.sqf](fights/reach.sqf) goes in front of the scene with the prototype's ground check. Wherever the shipped rule refuses a moving soldier, the check is asked too and its answer noted. Nobody acts on it.

```sh
python3 docs/research/probes/moving_start/fights/run.py 8 --kind cover --range 80 --fps 60 --extra \
  docs/research/probes/moving_start/start/arc.sqf docs/research/probes/moving_start/fights/reach.sqf --out REACH
```

The report's 44 missions are 8 a scene and frame rate at 80 m and 6 at 200 m with low barriers, and 4 each with high walls. 16 more, low barriers at 80 m, `--first 16` at 60 and `--first 24` at 30 frames a second, 8 each, also note whether a man stands just past the spot.

**The wider guard.** [reach_guard.sqf](fights/reach_guard.sqf) in the place of `reach.sqf` also notes whether 1.3 m and 0.8 m past the spot are free, the guard the report recommends for a build. [reach_guard.py](fights/reach_guard.py) counts both guards over the same requests. `read.py` does not read these logs. The review's count is four missions a scene at 60 frames a second: `--kind cover --range 80 --first 1100`, `cover` at 200 m from `1200`, `tall` at 80 m from `1300` and at 200 m from `1400`.

```sh
python3 docs/research/probes/moving_start/fights/run.py 4 --kind cover --range 80 --fps 60 --first 1100 --jobs 4 --extra \
  docs/research/probes/moving_start/start/arc.sqf docs/research/probes/moving_start/fights/reach_guard.sqf --out GUARD
python3 -I docs/research/probes/moving_start/fights/reach_guard.py GUARD
```

### The build, in two arms

[arms.sqf](fights/arms.sqf) goes in front of the scene with a build that has the moving start. The dev feature is on in every squad, but in every second one the rule that admits a soldier to the takeover answers no. In both arms the plan and the check of the ground are made once without use in the moment of the request, so whom the takeover would reach is known in both by the same procedure. [arms.py](fights/arms.py) compares those requests and follows the takeovers step by step. `--ref` has to name the build, since the default is the study's.

```sh
P=docs/research/probes/moving_start/fights
python3 $P/run.py 12 --kind cover --range 80 --fps 60 --first 2200 --jobs 12 --ref HEAD --extra $P/arms.sqf --out F60
python3 $P/run.py 12 --kind cover --range 80 --fps 30 --first 2212 --jobs 12 --ref HEAD --extra $P/arms.sqf --out F30
python3 -I $P/arms.py F60 F30
```

The dry run must not be made inside the cover task's thread. Done there, it held the thread up and the first order came 0.1 s later in both arms, in a quarter of the requests 0.2 to 0.45 s later.

### The upright start, in two arms

[upright_arms.sqf](fights/upright_arms.sqf) does the same for the [upright start](../../../plans/upright_start_build.md) of a soldier who stands, with `--halt` so that the squads stand when the ambush opens. [upright_arms.py](fights/upright_arms.py) compares the runs and counts hits for 20 s and deaths for 10 s after the request besides those on the way. The panel is 96 missions, `--first 5000` to `5072` in blocks of 24, the first 12 of each at 80 m and the others at 40 m.

```sh
P=docs/research/probes/moving_start/fights
python3 $P/run.py 12 --kind cover --range 80 --halt --fps 60 --first 5000 --jobs 12 --ref HEAD --extra $P/upright_arms.sqf --out UP
python3 $P/run.py 12 --kind cover --range 40 --halt --fps 60 --first 5012 --jobs 12 --ref HEAD --extra $P/upright_arms.sqf --out UP
python3 -I $P/upright_arms.py UP
```

### The soldier at his cover

[arrival_watch.sqf](fights/arrival_watch.sqf) watches the soldiers of either pair of arms four times a second from the request into the hold: stance, place, facing, what he fires, and from which enemies his head, his chest and his place are open. It changes nothing. Put it in front of the arms file. [arrival.py](fights/arrival.py) prints it second by second and the arrivals man by man. The panel of the [arrival at the cover](../../../plans/arrival_at_cover.md) is `--first 6000` to `6072` in the same blocks as above.

```bash
python3 $P/run.py 12 --kind cover --range 80 --halt --fps 60 --first 6000 --jobs 12 --ref HEAD --extra $P/arrival_watch.sqf $P/upright_arms.sqf --out AW
python3 -I $P/arrival.py AW
```

### Where any hop or walk leaves him

[landing.sqf](fights/landing.sqf) asks the mod's own cover test at every hold, at the soldier's place and at the spot, with nothing changed. It runs in front of the scene, or at the end of `XEH_postInit.sqf` in a scratch build for a fight of `run_tests.py ab`. [landing.py](fights/landing.py) reads both. [stop_arms.sqf](fights/stop_arms.sqf) adds the two arms for the last stride of an ordinary hop: both arms ask, every second squad obeys, and [stop_arms.py](fights/stop_arms.py) compares only the runs in which the answer was yes. The panel of the [landing](../../../plans/landing_of_hops.md) is `--first 8000`, `8030`, `8060` and `8090`, eight missions each of the halted squad at 80 m, the same at 40 m and the walking squad at 80 m, at offsets 0, 8 and 16.

```bash
python3 $P/run.py 8 --kind cover --range 40 --halt --fps 60 --first 9920 --jobs 8 --ref HEAD --extra $P/landing.sqf --out LAND
python3 -I $P/landing.py LAND
python3 $P/run.py 8 --kind cover --range 80 --fps 60 --first 8016 --jobs 8 --ref HEAD --extra $P/landing.sqf $P/stop_arms.sqf --out ARMS
python3 -I $P/stop_arms.py ARMS
```

### The last metre of a walk

[walk_watch.sqf](fights/walk_watch.sqf) follows the last 3 m of every walk to cover and the 10 s after its STOP, and changes nothing. [walk_arms.sqf](fights/walk_arms.sqf) holds the two arms: both ask whether Arma shall walk him past the spot, every second squad obeys. [walk_arms.py](fights/walk_arms.py) counts from the last metre and from the order. The panel of the [last metre](../../../plans/arrival_of_walks.md) is `--first 9500` to `9620` in steps of 30, eight missions each of the halted squad at 80 m, the same at 40 m and the walking squad at 80 m, at offsets 0, 8 and 16. The first panel (`--first 9100` to `9220`) belongs to the arms and the build of commit `b7b5f50e`.

```bash
python3 $P/run.py 8 --kind cover --range 80 --fps 60 --first 9970 --jobs 8 --ref 3309c45f --extra $P/walk_watch.sqf --out WATCH
python3 -I $P/walk_watch.py WATCH
python3 $P/run.py 8 --kind cover --range 80 --fps 60 --first 9516 --jobs 8 --ref HEAD --extra $P/landing.sqf $P/walk_arms.sqf --out ARMS
python3 -I $P/walk_arms.py ARMS
```

### Cover without a leader, in two arms

[leaderless_arms.sqf](fights/leaderless_arms.sqf) leaves the dev feature on everywhere and lets only every second squad have the [hold under a dead leader](../../../plans/leaderless_cover.md#in-the-dev-feature-body), with the takeover it admits there. [leaderless_arms.py](fights/leaderless_arms.py) counts how the runs end, what a squad's other five suffer in the 20 s after their leader fell, and how far the held men move. The panel is `--first 9700` to `9747` in blocks of 12, by turns at 60 and 30 frames a second, on `b8654fc6`.

```bash
python3 $P/run.py 12 --kind cover --range 80 --fps 60 --first 9700 --jobs 12 --ref b8654fc6 --extra $P/leaderless_arms.sqf --out ARMS
python3 -I $P/leaderless_arms.py ARMS
python3 -I $P/leaderless_seconds.py ARMS            # --known 5 counts only the first 5 s of a hold
```

[leaderless_seconds.py](fights/leaderless_seconds.py) reads the same logs and splits the seconds after the leader's fall by what each man is doing, with the rounds he fires in them ([result](../../../plans/leaderless_cover.md#where-the-lost-fire-goes)). The end of a hold, the posture in it and what the man can see are not in these logs.

[leaderless_sight.sqf](fights/leaderless_sight.sqf) adds them: five times a second for the first 10 s of every hold after the leader's fall, the man's posture, target, own last sight, fire task and rounds, and whether a line runs from his eye and shoulder to each enemy. [leaderless_sight.py](fights/leaderless_sight.py) says [what the silent ones lack](../../../plans/leaderless_cover.md#can-the-silent-men-see). The panel is `--first 9800` to `9847`, in the same blocks of 12, on `d36268d6`. [leaderless_duck.sqf](fights/leaderless_duck.sqf) notes which rule lays a man down, in `9790` to `9793`.

```bash
python3 $P/run.py 12 --kind cover --range 80 --fps 60 --first 9800 --jobs 12 --ref d36268d6 --extra $P/leaderless_arms.sqf $P/leaderless_sight.sqf --out SIGHT
python3 -I $P/leaderless_sight.py SIGHT
python3 $P/run.py 4 --kind cover --range 80 --fps 60 --first 9790 --jobs 4 --ref d36268d6 --extra $P/leaderless_arms.sqf $P/leaderless_sight.sqf $P/leaderless_duck.sqf --out DUCK
python3 -I $P/leaderless_sight.py --rules DUCK
```

How plain Arma ends a `doMove` is in [walk_end.sqf](start/walk_end.sqf), with orders in the last metre, and in [short_move.sqf](start/short_move.sqf), by the length of the move:

```bash
python3 docs/research/probes/moving_start/start/run.py docs/research/probes/moving_start/start/walk_end.sqf 2 --plain --fps 60 --out END
```

[blocked.py](fights/blocked.py) counts hops that end as `blocked` in fights with action records.

## Lanes

[start/run.py](start/run.py) runs [start.sqf](start/start.sqf), 96 lanes a wave. [plans.sqf](start/plans.sqf) lists the panels, [prototype.sqf](start/prototype.sqf) holds the methods and [arc.sqf](start/arc.sqf) the check of the ground they need. A panel is spread over the missions of one call.

```sh
P=docs/research/probes/moving_start/start
python3 $P/run.py $P/start.sqf 16 --fps 60 --jobs 2 --timeout 1500 --set 'MS_panel="main";MS_reps=18;' --out OUT
python3 $P/run.py $P/start.sqf 4 --fps 60 --plain --set 'MS_panel="main";MS_reps=18;' --out OUT
python3 $P/run.py $P/start.sqf 2 --fps 60 --set 'MS_panel="blocked";MS_reps=18;' --out OUT
python3 $P/run.py $P/start.sqf 2 --fps 60 --hc --set 'MS_panel="client";MS_reps=18;' --out OUT
python3 $P/run.py $P/start.sqf 4 --fps 60 --set 'MS_panel="raised";MS_reps=18;' --out OUT
python3 $P/run.py $P/start.sqf 2 --fps 60 --set 'MS_panel="lowered";MS_reps=18;' --out AGAIN
python3 $P/run.py $P/start.sqf 8 --fps 60 --jobs 2 --timeout 1500 --set 'MS_back=2.4;MS_panel="final";MS_reps=20;' --out OUT
python3 $P/run.py $P/start.sqf 2 --fps 60 --hc --set 'MS_back=2.4;MS_panel="finalclient";MS_reps=20;' --out OUT
python3 -I $P/read.py OUT --replace AGAIN --weights WEIGHTS --reach REACH_WEIGHTS --tsv results.tsv
```

The other panels are `corner` and `squad`. `raised` holds the crouched gaits with the rifle up, as crouched men run in the fights, and is run with `--plain` as well. `lowered` is the second run of the crouched gaits with the rifle down, after the check of the ground had been extended: `--replace` puts its cells in the place of the first ones and may be given more than once. `clear` holds the recommended method in every cell of the fights, `past` puts a man or a wall just past the spot. `past` was run twice, and the second run, after its check had learned to refuse walls, takes the place of the first. `final` is the panel the verdict rests on, *today* and *clear* in every scene with the cover's wall 2.4 m behind the spot, and `finalclient` its cells for a Headless Client. `--plain` is Arma without the mod and `--hc` puts the soldiers on a Headless Client, which holds about 50 frames a second whatever the server is told. `WEIGHTS` and `REACH_WEIGHTS` come from `fights/read.py --weights`. A single line of [results.tsv](results.tsv) replays with the command in its last column. Its column `on` tells the machine and the scene: `server far` and `client far` have the wall at 2.4 m, the others at 1.45 m.

**When he "stands at the cover".** From then on he moves less than 0.3 m for 1.5 s. He is within 2.2 m of the spot, at most 1.7 m to the side of it along the wall and at most 1.2 m beyond it towards the wall, and at least 1 s of his trace is left.

Two scripts were used to design the prototype and are kept because the report quotes them: [blend.sqf](start/blend.sqf) asks a running man for one stride or stop after another and times what his legs do, and [gaits.sqf](start/gaits.sqf) finds the caps and stances that hold each gait.

```sh
python3 $P/run.py $P/blend.sqf 1 --fps 60 --out OUT
python3 $P/run.py $P/gaits.sqf 1 --fps 60 --out OUT
```

### The build, in lanes

`bench_moving_start` asks soldiers in four gaits for cover at 45 to 180° and 3, 6 and 10 m, in the harness, and soldiers who stand, idle or are going down on a knee at 0 to 180°. [lanes.py](lanes.py) reads the rows of such a run. `WEIGHTS` is what `fights/read.py --weights` writes.

```sh
python3 tools/run_tests.py ab --base master --head . -k bench_moving_start --repeat 4 -j auto --idle-fps 60
python3 -I docs/research/probes/moving_start/lanes.py .hemttout/test/ab/<run_id>/rows.csv --weights WEIGHTS
```

### Two probes of the build

Both run with `start/run.py` against a build that has the moving start.

[gait_change.sqf](start/gait_change.sqf) asks for a takeover in the hard moments: just started, a cap put on or taken off, getting up, kneeling. It counts who leaves the checked ground, by scene and by the animation he was in.

```sh
P=docs/research/probes/moving_start/start
python3 $P/run.py $P/gait_change.sqf 12 --fps 60 --ref HEAD --jobs 12 --out GAIT
python3 -I $P/gait_change.py GAIT
```

[setback.sqf](start/setback.sqf) looks for the set-back after a hop that ends under an engine `ATTACK`. It needs nothing of the moving start. The [record](../../../plans/moving_start_build.md#open-engine-fact-the-set-back-after-a-hop-under-attack) counts 16 missions at 60 and 12 at 30 frames with the two arms, and 4 missions before the second arm was added.

```sh
python3 $P/run.py $P/setback.sqf 16 --fps 60 --ref 1c7637f1 --jobs 8 --out SET60
python3 $P/run.py $P/setback.sqf 12 --fps 30 --first 16 --ref 1c7637f1 --jobs 8 --out SET30
python3 -I $P/setback.py SET60 SET30
```

## The switch in whole fights

[switch_funnel.py](switch_funnel.py) reads finished `ab` runs of `bench_teamfight` and prints what became of every run to cover, by arm, side and wound, with the dead split by whether they were ever touched by the wounded hop. `--panel` prints the analyzer's measures in the same grouping.

```sh
A=.hemttout/test/ab
python3 docs/research/probes/moving_start/switch_funnel.py off=$A/<run>:base,$A/<control>:base,$A/<control>:head on=$A/<run>:head [--panel]
```

The one-sided panel compared two scratch builds of the branch. In front of `predicates.sqf` stood

```sqf
SCRATCH_side = { private _i = _this getVariable ["BTF_uid", -1]; _i >= 0 && { !isNil "BTF_uStats" } && { ((BTF_uStats select _i) get "isAtk") isEqualTo true } };
```

with `false` in the other build, and `bcombat_fnc_hop_wounded` and `bcombat_fnc_hop_takeover_wanted` read `bcombat_dev_body && { _unit call SCRATCH_side }` for the switch. Run with `--force-setting bcombat_dev_body=true`.
