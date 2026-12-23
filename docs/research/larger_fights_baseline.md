# Larger fights on current master: does the advance still stall?

[Research queue](README.md) · Last updated 2026-12-23 · Tested refs master `c95a855`, v1.25 `527e4d9`, control `5f6d839`, hand-back `28bd50b`, advance under contact `707a734`, formation-refresh control `5e0656f` · Fixture: the teamfight harness on `claude/teamfight_harness` (`944039d`, then `6f3fa60`) · [Replay kit](probes/larger_fights_baseline/README.md) · [Harness record](../plans/teamfight_benchmarks.md)

## Answer

**Yes. Current master still stands still more than v1.25 in a 24 against 24 assault, by the same margin as the playtest build did a week ago, and the extra stillness is late in the fight, carried by squad leaders standing on their MOVE route without a bCombat task.**

- **Sustained stops** (living attackers below 0.3 m/s for eight samples running, nominally 4 s, about 5 s at this host's frame rate): 0.29 on v1.25 and 0.39 on master, higher on master in **10 of 10** mirrored mission pairs. Paired 95% interval +0.08 to +0.12. The same-build control on master moved 0.38 to 0.39 (6 lower, 1 equal, 3 higher). The playtest build `a08a80d` showed +0.09 in 10 of 10 on 22 December.
- **When.** With 13 or more defenders alive master stands still a little more (0.79 against 0.73 of samples), and the whole difference is soldiers in a recorded cover hold (0.30 against 0.15). With six or fewer defenders left master stands still 0.68 against 0.56, higher in **8 of 8** pairs that reached that phase, and the extra is soldiers on MOVE with no task (0.57 against 0.46). After 90 s, fewer attackers move at walking pace on master in **10 of 10** pairs (0.30 against 0.40).
- **Who.** Leaders first. With six or fewer defenders left, a leader stands on MOVE without a task in 0.54 of its samples against 0.39 (8 of 8 pairs), a follower 0.57 against 0.47 (7 of 8). Leaders free and still for 10 s or more with their destination over 25 m away: 40 episodes and 769 s across ten missions against 17 and 232 s, more stall time in **10 of 10** pairs. No one squad carries it. The leader who stands is not pinned (suppressed no more often than one walking), knows where an enemy is, mostly sees none, is screened and is ahead of its squad.
- **What else moved.** In master's favour: cover moves that make progress (0.82 against 0.68 of moves, 10 of 10), screened landings, fewer abandoned cover moves (11 against 34 a mission, 10 of 10), more rounds and hits from protected positions with a confirmed sighting (8 of 10 each), less exposed idling (7 of 10) and fewer stragglers (6 of 10). Against it: more blind stationary time (0.17 against 0.10, 8 of 10; soldiers in a blind stretch of 12 s or more 0.14 against 0.04, 9 of 10), fewer squads with four soldiers advancing at once (8 of 10), and defenders who survive the 150 s (0.18 against 0.09 of them, 8 of 10). Gain toward the objective fell from 81 to 67 m in 7 of 10 pairs, inside the same-build spread. Attacker losses did not change.
- **Since when.** Before this week. `5f6d839`, master on 22 December before voluntary positioning, long strides and Keep Moving Under Fire, reads 0.39 against master's 0.41 in the same panel (+0.02, higher on master in 8 of 10, interval −0.01 to +0.04). This week's merges did not reduce the stall. Master's leaders may stand a little more late in the fight than on `5f6d839` (7 of 8 pairs, about twice the same-build swing), which ten pairs do not settle. The week's clearest gain is more hits from protected positions with a confirmed sighting (10 of 10).
- **Under Arma's alarm.** In every mission that logged it (16 on master, 10 on `5f6d839`, 6 on the hand-back branch), Arma's alarm came up 4 to 11 s into the fight and never lapsed for any squad: 0 lapses in 192 squad-fights. It was up in every leader second after 20 s and through every leader stall. The COMBAT hand-back of `claude/combat_handback` waits for the alarm to lapse, so it never acted: no order given back in 36 squad-fights over six pairs. Its differences from master there have no mechanism, since the branch issued no order master did not.

- **Follow-up, two prototypes** ([below](#follow-up-prototypes-that-aim-at-the-late-stall)). Advance under contact `707a734` rarely acts here (19 bounds in ten fights, 6 of 36 leader stalls ended by one) and leaves the late rows within the same-build spread. The formation-refresh control `5e0656f` cuts sustained stops (0.40 to 0.36, 5 of 6 pairs) through the followers, while its leaders stand more. Both ran on a shared machine.

**Limits.** One scene (broken ground on VR, three squads a side, 150 s, objective 166 m away), dedicated server only, 30 fps, ten mission pairs per comparison (six for the hand-back). "No task" is the observer's reading of bCombat's task and hold records. It does not exclude a formation wait, an engine plan or a transient action between samples. The leader is approximated as the lowest living soldier of its squad. Everything here is automated, none of it a playtest.

**Implication.** Nothing merged this week reaches the soldier who stalls, and nothing on the hand-back branch does either. The recount points at the leader in COMBAT, under Arma's alarm, on a live MOVE route without a task, late in the assault, as the coordinator's recount of the playtest build did. Long strides and the hand-back both wait for the alarm to lapse, which in a continuous assault it never does. A fix has to act on that leader while the alarm is up.

## Question and scope

The first item of the roadmap's "What to do next" is the advance that stalls during contact. On 22 December, ten mirrored assaults showed the playtest build standing still more than v1.25 in all ten pairs, mostly soldiers on their route with a MOVE command and no task, leaders above all ([workpad note](../workpad/positioning_playtest.md#the-direct-comparison-with-v125)). Since then master gained voluntary positioning and long strides (`8b239cc`) and Keep Moving Under Fire (`9dedbdf`). Long strides cannot act while Arma's alarm is up. Keep Moving Under Fire acts only on a soldier with a cover task. The expectation was that the stall remains.

Questions: does current master still stand still more than v1.25 during contact, in which phase, and who carries it? Has anything else moved? Does the control build without the week's movement changes (`5f6d839`) differ from master? How often does the hand-back of `claude/combat_handback` act during a continuous assault?

Out of scope: any change under `addons/`, other scenes of the panel, Altis, human play.

## Prior evidence

- The direct comparison and the coordinator's recount: [workpad](../workpad/positioning_playtest.md#recount-by-how-far-the-fight-had-got), frozen logs of `ab1-e1a6bc5cdf23` under the main checkout's `tmp/field_handoff_9c64f6f/`. The [baseline recount](probes/larger_fights_baseline/recount.py) reproduces that recount exactly on those logs.
- [Long strides](../plans/long_strides.md): cannot act while Arma's alarm is up. [Keep Moving Under Fire](../plans/steady_travel.md): acts on a soldier with a cover task.
- How long Arma's alarm lasts, `git show claude/combat_handback:docs/research/combat_alarm.md`: `combatBehaviour group` reads the alarm, `combatBehaviour unit` the order.

## Reproduction

Host dev2 (32 logical CPUs, 31 GB), Arma 3 server 2.22.154089, CBA 3.20.0.261124, HEMTT 1.22.0. Docker dedicated servers, no Headless Client, every soldier local to the server. Each run went through the shared queue (`tmp/overnight/arma_run.sh big`) with the machine to itself. `-j 4`: two mission pairs, four servers, at a time. Every mission is a fresh server (`--fresh-missions`). The order of pairs and of the two builds within a pair is shuffled from the recorded seed.

The scene is `bench_teamfight` `broken_ground_24v24_w` and `_e`: three eight-man squads attack north across 166 m of VR ground with low barriers, tall blind fences and sheds against three defending squads, damage on, fleeing off, normal perception, every tactical setting at its default, distance degradation off. The observer samples every soldier every 0.5 s and writes a one-second replay frame. Its definitions are in the [harness record](../plans/teamfight_benchmarks.md#observables-proxies-and-separation-of-truth).

```sh
# From a checkout of claude/teamfight_harness (944039d for the first two runs, 6f3fa60 for the rest)
SC=broken_ground_24v24_w,broken_ground_24v24_e
python3 tools/run_tests.py ab --base 527e4d9 --head c95a855 -k bench_teamfight --scenario $SC \
  --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed 20261223     # ab1-f6a503c2a9af
python3 tools/run_tests.py ab --base c95a855 --head c95a855 -k bench_teamfight --scenario $SC \
  --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed 20261224     # ab1-56e41edb9bf2
python3 tools/run_tests.py ab --base c95a855 --head 28bd50b -k bench_teamfight --scenario $SC \
  --repeat 3 -j 4 --fresh-missions --randomize-order --order-seed 20261225     # ab1-cde2b6ef98fa
python3 tools/run_tests.py ab --base 5f6d839 --head c95a855 -k bench_teamfight --scenario $SC \
  --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed 20261226     # ab1-c5369f37c142
python3 tools/run_tests.py ab --base c95a855 --head 707a734 -k bench_teamfight --scenario $SC \
  --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed 20261227     # ab1-cfaf130d8e2b, follow-up
python3 tools/run_tests.py ab --base c95a855 --head 5e0656f -k bench_teamfight --scenario $SC \
  --repeat 3 -j 4 --fresh-missions --randomize-order --order-seed 20261228     # ab1-6011643155d6, follow-up

# Readers, for each run directory
python3 tools/analyze_benchmarks.py .hemttout/test/ab/<run_id>
python3 tools/teamfight_analysis.py .hemttout/test/ab/<run_id> --report <paired>.md --json <paired>.json
python3 -I docs/research/probes/larger_fights_baseline/recount.py .hemttout/test/ab/<run_id> --json <recount>.json
python3 -I docs/research/probes/larger_fights_baseline/bounds.py .hemttout/test/ab/<run_id> --list late   # follow-up runs
```

Raw run directories, kept in the study's worktree `/home/ced/Projects/bCombat/.claude/worktrees/agent-a35d4d84388214fc2` and ignored by Git:

- `.hemttout/test/ab/ab1-f6a503c2a9af` (v1.25 against master) and `.hemttout/test/ab/ab1-56e41edb9bf2` (same-build control), run from the worktree at `944039d`.
- `tmp/runner/.hemttout/test/ab/ab1-cde2b6ef98fa` (hand-back) and `tmp/runner/.hemttout/test/ab/ab1-c5369f37c142` (`5f6d839`), run from a detached checkout of `6f3fa60` at `tmp/runner`, so that commits in the worktree could not touch a run in progress. The follow-up runs `tmp/runner/.hemttout/test/ab/ab1-cfaf130d8e2b` (advance under contact) and `tmp/runner/.hemttout/test/ab/ab1-6011643155d6` (formation-refresh control) came from the same checkout, as `heavy` runs that shared the machine.

The second pair of runs used `6f3fa60`, whose observer also writes the squad line `BTF_SQBEH` (Arma's alarm, the leader's order, members ordered COMBAT, the hand-back record). Its other outputs are unchanged, but the mission digest differs, so the first two runs and the last two are separate fixtures for `analyze_benchmarks.py`.

All 72 missions (36 pairs) finished: no timeout, no fixture failure, no script error, simulation at real time (`simWall` 1.00), mean server frame rate 30.1, frame time 42 ms at the 95th percentile (50 ms in one master mission of the control run), every soldier local to the server. The observer writes a frame every eight of its 0.125 s steps, which on this host is about every 1.25 s of mission time: 113 to 127 frames per 150 s fight on every build alike.

## Results

### v1.25 against master, with a same-build control

Ten mission pairs each, five per orientation. "Pairs" counts head lower / equal / higher than base. The interval is the paired bootstrap 95% interval over mission pairs from `tools/teamfight_analysis.py`.

| Measure | v1.25 | Master | Δ | 95% interval | Pairs | Control Δ | Control pairs |
| --- | ---: | ---: | ---: | ---: | :---: | ---: | :---: |
| Sustained stops, share of living attacker samples | 0.29 | 0.39 | +0.10 | +0.08 to +0.12 | 0/0/10 | +0.00 | 6/1/3 |
| Attacker gain along the axis, m | 81.1 | 66.8 | −14.3 | −31.7 to +0.9 | 7/0/3 | −3.3 | 4/0/6 |
| Slowest surviving member's gain, m | 58.5 | 54.9 | −3.6 | −18.0 to +9.3 | 6/0/4 | −6.9 | 6/0/4 |
| Four or more of a squad advancing at once | 0.14 | 0.09 | −0.05 | −0.08 to −0.02 | 8/0/2 | −0.01 | 5/1/4 |
| Stragglers, share of living attacker samples | 0.13 | 0.07 | −0.06 | −0.11 to −0.01 | 6/1/3 | −0.02 | 3/2/5 |
| Attackers within 35 m of their objective | 0.15 | 0.06 | −0.09 | −0.22 to +0.01 | 5/2/3 | −0.03 | 6/3/1 |
| Attackers alive at 150 s | 0.86 | 0.85 | −0.01 | −0.13 to +0.09 | 4/0/6 | −0.05 | 5/0/5 |
| Defenders alive at 150 s | 0.09 | 0.18 | +0.09 | +0.03 to +0.15 | 1/1/8 | +0.06 | 3/2/5 |
| Exposed idle, all soldiers | 0.13 | 0.11 | −0.02 | −0.04 to −0.00 | 7/1/2 | −0.01 | 5/3/2 |
| Protected with a confirmed sighting | 0.02 | 0.04 | +0.02 | +0.01 to +0.03 | 1/1/8 | −0.00 | 5/1/4 |
| Rounds from protected positions with a confirmed sighting, per soldier | 9.9 | 12.1 | +2.2 | +0.9 to +3.7 | 1/1/8 | −0.3 | 5/0/5 |
| Hits from those positions, per soldier | 0.76 | 0.91 | +0.15 | +0.04 to +0.26 | 1/1/8 | −0.00 | 6/0/4 |
| Blind stationary behind cover | 0.10 | 0.17 | +0.08 | +0.02 to +0.13 | 2/0/8 | −0.01 | 5/0/5 |
| Soldiers with a blind stretch of 12 s or more | 0.04 | 0.14 | +0.10 | +0.04 to +0.17 | 1/0/9 | −0.03 | 5/1/4 |
| Cover moves with 2 m of progress in 4 s | 0.68 | 0.82 | +0.14 | +0.11 to +0.16 | 0/0/10 | −0.02 | 6/1/3 |
| Cover landings screened from the threat | 0.79 | 0.87 | +0.08 | +0.04 to +0.12 | 1/0/9 | +0.01 | 4/2/4 |
| Cover moves abandoned, per mission | 33.8 | 11.4 | −22.4 | −27.9 to −17.4 | 10/0/0 | −2.4 | 6/2/2 |

Per pair, v1.25 / master. "Still, late" is the share of living attacker samples below 0.3 m/s with six or fewer defenders alive, `na` where the mission never got there. "Leader stall" is the seconds leaders spent free, still for 10 s or more, with their planned destination over 25 m away.

| Pair | Attacking | Sustained stops | Gain, m | Defenders alive | Still, late | Leader stall, s |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| s1 | West | 0.26 / 0.38 | 107.1 / 80.5 | 0.00 / 0.04 | 0.55 / 0.68 | 32 / 94 |
| s2 | East | 0.31 / 0.44 | 48.7 / 63.5 | 0.17 / 0.21 | 0.53 / 0.73 | 20 / 67 |
| s3 | West | 0.31 / 0.41 | 62.0 / 50.2 | 0.17 / 0.38 | 0.56 / na | 24 / 57 |
| s4 | East | 0.28 / 0.43 | 92.2 / 38.0 | 0.08 / 0.33 | 0.56 / na | 12 / 33 |
| s5 | West | 0.27 / 0.36 | 84.1 / 80.0 | 0.04 / 0.08 | 0.57 / 0.71 | 27 / 125 |
| s6 | East | 0.31 / 0.39 | 66.2 / 65.0 | 0.08 / 0.17 | 0.59 / 0.70 | 0 / 42 |
| s7 | West | 0.27 / 0.33 | 97.8 / 102.7 | 0.04 / 0.04 | 0.56 / 0.65 | 10 / 127 |
| s8 | East | 0.32 / 0.42 | 62.2 / 53.6 | 0.25 / 0.17 | 0.51 / 0.70 | 46 / 60 |
| s9 | West | 0.26 / 0.39 | 121.7 / 54.4 | 0.04 / 0.25 | 0.56 / 0.69 | 0 / 49 |
| s10 | East | 0.32 / 0.38 | 69.2 / 80.1 | 0.00 / 0.08 | 0.60 / 0.68 | 61 / 115 |

**Against the 22 December panel.** The same harness, scene and v1.25 build gave sustained stops 0.30 then and 0.29 now. The playtest build then and master now both read 0.39. v1.25 gained 63 m then and 81 m now, and the playtest build 62 m against master's 67 m: the gain is the noisiest measure, and its same-build spread here is ±15 m. The earlier panel ran ten servers at once (95th-percentile frame time 49 ms), this one four (42 ms).

### By how far the fight had got

Attackers only, after 20 s, pooled over the ten missions of each build, from the [recount](probes/larger_fights_baseline/recount.py). Shares of living attacker samples. The control column pools both sides of the same-build run (twenty master missions).

| Defenders alive | Forward m/s, v1.25 | Master | Control | Still, v1.25 | Master | Control | In a cover hold, v1.25 | Master | Control | Still on MOVE, no task, v1.25 | Master | Control |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 13 or more | 0.28 | 0.19 | 0.17 | 0.73 | 0.79 | 0.79 | 0.15 | 0.30 | 0.28 | 0.37 | 0.28 | 0.29 |
| 7 to 12 | 0.32 | 0.26 | 0.23 | 0.65 | 0.71 | 0.72 | 0.11 | 0.16 | 0.19 | 0.39 | 0.38 | 0.39 |
| 3 to 6 | 0.57 | 0.43 | 0.49 | 0.59 | 0.70 | 0.69 | 0.05 | 0.07 | 0.07 | 0.44 | 0.54 | 0.52 |
| 0 to 2 | 1.06 | 0.72 | 0.75 | 0.54 | 0.65 | 0.63 | 0.01 | 0.01 | 0.04 | 0.49 | 0.60 | 0.54 |

| By time | Moving ≥0.8 m/s, v1.25 | Master | Control | Still on MOVE, no task, v1.25 | Master | Control |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| First 30 s | 0.37 | 0.39 | 0.39 | 0.25 | 0.24 | 0.22 |
| 30 to 90 s | 0.28 | 0.23 | 0.22 | 0.40 | 0.35 | 0.35 |
| After 90 s | 0.40 | 0.30 | 0.31 | 0.43 | 0.52 | 0.50 |

- **Early contact is cover doing its job.** With 13 or more defenders alive the extra stillness on master is all in recorded holds (0.30 against 0.15 of samples). Standing on the route without a task is lower (0.28 against 0.37). This matches what the cover changes since v1.25 intend: more moves that arrive, fewer abandoned.
- **The late phase is the stall.** With six or fewer defenders, master stands on MOVE without a task in 0.57 of attacker samples against 0.46 (7 of 8 pairs higher) while holds stay near 0.04. After 90 s fewer attackers move in 10 of 10 pairs. The phase mix does not explain it. Both builds spent about the same attacker time with six or fewer defenders left (10,100 against 10,300 soldier-seconds), and master's rates at v1.25's mix of phases give master's own overall share of standing on MOVE without a task (0.43, against 0.41 on v1.25). On 22 December about two fifths of the rise in blind standing came from a longer late phase; here none does.
- **The same-build control repeats master's profile** in every row: master's numbers are not a fluke of one run.

### Who carries it

| Attackers | v1.25 | Master | Pairs | Control, side 1 / side 2 |
| --- | ---: | ---: | :---: | ---: |
| Leader still on MOVE without a task, six or fewer defenders alive | 0.39 | 0.54 | 0/0/8 | 0.54 / 0.51 |
| Follower still on MOVE without a task, six or fewer defenders alive | 0.47 | 0.57 | 1/0/7 | 0.52 / 0.52 |
| Leader still on MOVE without a task, after 90 s | 0.39 | 0.51 | 1/0/9 | 0.52 / 0.49 |
| Leader stall episodes of 10 s or more, after 20 s, ten missions | 17 (232 s) | 40 (769 s) | 0/0/10 by seconds | 33 (574 s) / 34 (554 s) |
| Followers moving while their leader stands, after 90 s | 0.37 | 0.29 | | 0.31 / 0.30 |
| Followers moving while their leader moves, after 90 s | 0.42 | 0.31 | | 0.31 / 0.29 |

- In all 40 of master's stall episodes the leader's planned destination was one of the squad's own waypoints, 27 to 138 m away. At the start of 20 the leader was screened with no confirmed sighting (observer state 6) and in 7 exposed and idle. On v1.25 that was 3 and 4 of 17. Example: `ab1-f6a503c2a9af` `head-s10.log`, squad A1, leader uid 0, still from 115 to 143 s at 96 m along the axis with the waypoint 86 m ahead and two defenders alive. Inspect it in the replay next to a good restart.
- Followers move less late in the fight whether their leader stands or walks, so the leader is not the whole story. But the leader's share rises most, and the stall episodes are the leaders'.
- No squad carries it: standing on MOVE without a task over the whole fight is level for each of A1 (5/0/5), A2 (5/0/5) and A3 (4/0/6).

**What the still leader looks like.** Leader samples on MOVE without a task, six or fewer defenders alive, after 20 s, from [leader_profile.py](probes/larger_fights_baseline/leader_profile.py). Master pools all 46 master missions of the four runs (both sides of the same-build run).

| Leader on MOVE, no task | Master still | Master moving | v1.25 still | v1.25 moving |
| --- | ---: | ---: | ---: | ---: |
| Samples | 2,919 | 1,587 | 482 | 519 |
| Crouched / prone | 0.64 / 0.27 | 0.50 / 0.02 | 0.70 / 0.22 | 0.59 / 0.03 |
| Suppressed (above 0.1) | 0.10 | 0.12 | 0.14 | 0.12 |
| Knows an enemy position | 0.98 | 0.96 | 0.98 | 0.98 |
| Confirmed sighting | 0.17 | 0.11 | 0.23 | 0.09 |
| Screened, three or more torso points | 0.92 | 0.92 | 0.85 | 0.90 |
| Followers still | 0.67 | 0.68 | 0.60 | 0.56 |
| More than 5 m ahead / behind the followers | 0.83 / 0.02 | 0.77 / 0.07 | 0.64 / 0.21 | 0.68 / 0.16 |
| Planned destination, m | 74 | 82 | 66 | 69 |

The leader who stands is not pinned: suppression is no higher than when moving. It knows where an enemy is, mostly does not see one, is screened, crouched or prone, and is ahead of its squad, all but never behind it. That reads like a COMBAT leader waiting for the squad rather than reacting to fire, but moving leaders are as often ahead, so position alone does not show a wait. This is inference from the observer's fields. The replay of a few such episodes would show it directly.

### The control build without this week's movement changes

`ab1-c5369f37c142`: `5f6d839` against master, ten mission pairs, 800 s, all healthy. `5f6d839` is master on 22 December, 64 commits back: before voluntary positioning and long strides (`8b239cc`) and Keep Moving Under Fire (`9dedbdf`) were merged.

**The stillness was already there.** `5f6d839` stands still like master, not like v1.25. The control column is the same-build run of master above.

| Measure | `5f6d839` | Master | Δ | 95% interval | Pairs | Control Δ | Control pairs |
| --- | ---: | ---: | ---: | ---: | :---: | ---: | :---: |
| Sustained stops | 0.39 | 0.41 | +0.02 | −0.01 to +0.04 | 1/1/8 | +0.00 | 6/1/3 |
| Attacker gain along the axis, m | 68.5 | 60.1 | −8.4 | −20.8 to +5.4 | 7/0/3 | −3.3 | 4/0/6 |
| Four or more of a squad advancing at once | 0.09 | 0.07 | −0.02 | −0.05 to +0.01 | 6/2/2 | −0.01 | 5/1/4 |
| Attackers alive at 150 s | 0.86 | 0.80 | −0.06 | −0.17 to +0.03 | 6/0/4 | −0.05 | 5/0/5 |
| Defenders alive at 150 s | 0.10 | 0.18 | +0.08 | −0.00 to +0.15 | 3/0/7 | +0.06 | 3/2/5 |
| Hits from protected positions with a confirmed sighting, per soldier | 0.92 | 1.01 | +0.09 | +0.07 to +0.12 | 0/0/10 | −0.00 | 6/0/4 |
| Cover moves abandoned, per mission | 16.5 | 11.4 | −5.1 | −11.1 to −0.1 | 6/2/2 | −2.4 | 6/2/2 |
| Cover landings screened from the threat | 0.90 | 0.87 | −0.03 | −0.05 to −0.00 | 7/1/2 | +0.01 | 4/2/4 |
| Blind stationary behind cover | 0.14 | 0.14 | −0.00 | −0.04 to +0.04 | 5/0/5 | −0.01 | 5/0/5 |

From the recount, attackers after 20 s, pooled: standing still 0.71 against 0.74 (higher on master in 8 of 10 pairs), on MOVE without a task 0.41 against 0.39 (5/0/5). With six or fewer defenders left, leaders stand on MOVE without a task in 0.46 of their samples against 0.56 (higher on master in 7 of 8 pairs), followers 0.49 against 0.52 (6 of 8). After 90 s fewer attackers move on master in 9 of 10 pairs (0.32 against 0.29). Leader stall episodes after 20 s: 29 (493 s) against 47 (806 s), but 5/0/5 by seconds per mission.

- **The step from v1.25 was in place before this week.** Sustained stops on `5f6d839` read 0.39, master's level in the v1.25 panel.
- **The week's clearest change is in master's favour:** more hits from protected positions with a confirmed sighting, in 10 of 10 pairs, with the same-build control flat.
- **Master's leaders may stand a little more late in the fight.** The difference in late leader stillness averages +0.13 over the eight pairs, against −0.07 (six of seven pairs the other way) between the two sides of the same-build run, and fewer attackers move after 90 s in 9 of 10 pairs against 6 of 10 there. Suggestive, not settled by ten pairs.

### The COMBAT hand-back in a continuous assault

`ab1-cde2b6ef98fa`: master `c95a855` against `claude/combat_handback` `28bd50b`, six mission pairs (three per orientation), 481 s, all healthy. The hand-back gives bCombat's COMBAT order back to a squad on a MOVE waypoint once Arma's alarm has been down for 15 s and nothing has stirred the squad for 45 s. It is on by default on that branch.

**It never acted.** In none of the 36 squad-fights on the hand-back build (18 attacking, 18 defending) was an order given back or a record dropped. Arma's alarm came up for every attacking squad 6 to 8 s after the start and did not lapse once while the squad had a living member, on either build: 0 lapses in 72 squad-fights. It was up in 0.96 of living-squad seconds on both, the rest being the seconds before contact. The hand-back waits for the alarm to be down, so it never became eligible. Its record existed in 0.86 of the attacking squads' seconds on the hand-back build, created whenever bCombat's own escalation came before Arma's alarm.

**Nothing moved that it could have moved.**

| Measure | Master | Hand-back | Δ | Pairs |
| --- | ---: | ---: | ---: | :---: |
| Sustained stops | 0.38 | 0.39 | +0.01 | 2/0/4 |
| Attacker gain along the axis, m | 62.7 | 61.5 | −1.1 | 4/0/2 |
| Attackers alive at 150 s | 0.76 | 0.86 | +0.10 | 0/2/4 |
| Defenders alive at 150 s | 0.14 | 0.22 | +0.08 | 2/0/4 |
| Attackers within 35 m of their objective | 0.02 | 0.09 | +0.07 | 0/2/4 |
| Cover landings screened from the threat | 0.83 | 0.90 | +0.06 | 1/0/5 |
| Blind stationary behind cover | 0.14 | 0.14 | +0.00 | 3/0/3 |

With the alarm up throughout, the branch's code differs from master only in bookkeeping: it notes the squad's earlier orders when bCombat escalates, marks each close shot as a stir and checks the record once per maintenance pass. None of that issues an order. I read the differences in casualties and objective arrival as the spread between runs of the same behaviour, with six pairs and descriptive intervals. Whether the leader was ordered COMBAT at all is itself a race: bCombat's first escalation and Arma's alarm both arrive in the first 8 s, and A3 Support got bCombat's order in 2 of 6 missions on master and 3 of 6 on the branch.

**The stall happens under Arma's alarm.** In the six master missions of this run, Arma's alarm was up in every leader second after 20 s, early and late, still or moving, and in every second of all 20 leader stall episodes. The control run agrees on both builds: in its ten master and ten `5f6d839` missions the alarm was up in every leader second after 20 s and throughout all 47 and 29 stall episodes, and it never lapsed for any squad (0 lapses in 120 squad-fights). Long strides and the hand-back both wait for Arma's alarm to be down, so on this scene neither can reach the leader who stalls. v1.25's alarm was not logged: its two runs used the observer before the squad line.

## Follow-up: prototypes that aim at the late stall

Added 23 December, at the coordinator's request, after the baseline above. Same scene, invocation and readers, from the runner checkout at `6f3fa60`, whose mission is the one used for the hand-back and `5f6d839` runs.

**Answer: (a), the advance-under-contact prototype rarely acts here either.** It bounded 19 times in ten fights, nine of them by attacking leaders, and ended 6 of the 36 leader stalls of 10 s or more. The late-fight leader rows and sustained stops stay within the same-build spread. When it does act it does what it was written to do: the leader runs about 24 m forward to a screened slot, unhit, and ends about 20 m further ahead of the squad, then stands again. The formation-refresh control `5e0656f` acts, on six pairs. Sustained stops fell from 0.40 to 0.36 in 5 of 6 pairs, twice the same-build spread, because followers move more. Its leaders stood on MOVE more, not less, late in the fight (4 of 5 pairs), so it does not reach the stalled leader either.

### The advance-under-contact prototype

`ab1-cfaf130d8e2b`: master `c95a855` against `claude/advance_under_contact` `707a734`, ten mission pairs, seed 20261227, 834 s, all healthy. A soldier on the squad's live MOVE route who has stood without gaining 4 m toward the waypoint for 10 s (a leader) or 8 s (a follower), is not under fire and perceives an enemy is offered a screened cover slot farther along the route in the shared voluntary comparison. If chosen, it runs as a cover task with the trigger `advance`, on by default on that branch. [bounds.py](probes/larger_fights_baseline/bounds.py) counts these bounds from the owner-log entries the observer already logs, so both builds ran the same mission file and master simply logs none.

**How often.** Launched bounds, ten fights, by who and when:

| Who | Bounds | 13+ / 7–12 / 6 or fewer defenders alive | 0–30 / 30–90 / after 90 s |
| --- | ---: | :---: | :---: |
| Attacking leaders | 9 | 0 / 4 / 5 | 0 / 4 / 5 |
| Attacking followers | 7 | 1 / 3 / 3 | 0 / 3 / 4 |
| Defenders | 3 | 1 / 1 / 1 | 0 / 0 / 3 |

It reaches the soldier it was written for: each of the nine leaders had stood free for 6 to 18 s before bounding, and six of the bounds ended a stall episode of 10 s or more. But the prototype's leaders had 36 such episodes, so five in six ended without one. Why the others got no bound is not in these logs. The searches and offers are logged only at bCombat's debug level 30.

**Late-fight rows.** Master / prototype, ten pairs (seven reached six or fewer defenders on both sides). The control is the same-build run of master ([above](#v125-against-master-with-a-same-build-control)).

| Measure | Master | Prototype | Pairs | Control |
| --- | ---: | ---: | :---: | :---: |
| Leader stall episodes of 10 s or more after 20 s, ten missions | 37 (610 s) | 36 (533 s) | 5/0/5 by seconds | 33 (574 s) / 34 (554 s), 3/0/7 |
| Leader still on MOVE without a task, six or fewer defenders | 0.48 | 0.42 | 4/0/3 | 0.56 / 0.51, 6/0/1 |
| Follower still on MOVE without a task, six or fewer defenders | 0.53 | 0.49 | 4/0/3 | 0.52 / 0.52, 4/0/3 |
| Leader still on MOVE without a task, after 90 s | 0.44 | 0.39 | 6/0/4 | 0.52 / 0.49, 7/0/3 |
| Follower still on MOVE without a task, after 90 s | 0.45 | 0.44 | 5/0/5 | 0.50 / 0.47, 5/0/5 |
| Sustained stops | 0.39 | 0.38 | 7/1/2 | 0.38 / 0.39, 6/1/3 |
| Attackers moving after 90 s | 0.29 | 0.30 | 3/0/7 | 0.31 / 0.29, 6/0/4 |
| Four or more of a squad advancing at once | 0.07 | 0.09 | 3/2/5 | Δ −0.01, 5/1/4 |

Shares are means over missions, from the recount's pair table, so they differ a little from the pooled figures earlier in this report. Late leader stillness pooled fell from 0.50 to 0.43. But across the seven pairs that reached six or fewer defenders on both sides, the difference averages −0.00, and the two sides of the same-build run differed by 0.07. Nothing in this table separates from the control.

**Cost side.**

| Measure | Master | Prototype | Δ | 95% interval | Pairs | Control Δ (pairs) |
| --- | ---: | ---: | ---: | ---: | :---: | :---: |
| Attackers alive at 150 s | 0.77 | 0.77 | −0.00 | −0.14 to +0.14 | 4/0/6 | −0.05 (5/0/5) |
| Defenders alive at 150 s | 0.18 | 0.18 | +0.00 | −0.11 to +0.16 | 8/0/2 | +0.06 (3/2/5) |
| Attacker gain along the axis, m | 58.8 | 66.5 | +7.8 | −3.3 to +18.6 | 4/0/6 | −3.3 (4/0/6) |
| Exposed idle | 0.12 | 0.12 | −0.00 | −0.01 to +0.01 | 5/1/4 | −0.01 (5/3/2) |
| Blind stationary behind cover | 0.12 | 0.15 | +0.03 | +0.01 to +0.05 | 1/1/8 | −0.01 (5/0/5) |
| Rounds from protected positions with a confirmed sighting, per soldier | 13.8 | 11.9 | −1.9 | −3.4 to −0.3 | 8/0/2 | −0.3 (5/0/5) |
| Hits from those positions, per soldier | 0.95 | 0.89 | −0.07 | −0.19 to +0.07 | 6/1/3 | −0.00 (6/0/4) |
| Cover moves abandoned, per mission | 12.0 | 9.2 | −2.8 | −5.7 to +0.1 | 6/1/3 | −2.4 (6/2/2) |
| Leader's lead over the squad's mean position, m | 9.0 | 10.7 | +1.7 | | 3/0/7 | −1.3 (6/0/4) |
| Leader more than 5 m ahead | 0.61 | 0.63 | +0.02 | | 5/0/5 | −0.03 (6/0/4) |
| Leader's lead, six or fewer defenders, m | 13.7 | 13.7 | +0.8 | | 3/0/4 | +1.6 (3/0/4) |

Two measures moved against the prototype beyond the control: blind stationary time (8 of 10 pairs) and rounds from protected positions with a confirmed sighting (8 of 10). Nineteen bounds cannot carry them by their own time. Sixteen attacker bounds of about 10 s, with the holds after them, are about 1% of attacker time at most. Two readings remain, and this panel cannot separate them. One is chance across the forty-odd measures. The other is the offers: a soldier who gets one also has ordinary travel valued lower in the comparison, so an offer that loses can still change what wins. The lead over the squad did not change overall.

**What a bound looks like.**

| Bounds by attacking leaders | All (9) | Six or fewer defenders (5) |
| --- | ---: | ---: |
| Run, m | 24 | 18 |
| Gain toward the waypoint, m | 23 | 18 |
| Seconds to landing | 9.7 | 7.6 |
| Reached a hold (others abandoned on the way) | 6 of 9 | 2 of 5 |
| Lead over the squad at start and landing, m | 12 → 32 | 10 → 25 |
| Screened, two or more torso points, at landing | 9 of 9 | 5 of 5 |
| An enemy with a line of sight at landing | 2 of 9 | 2 of 5 |
| Hit or killed during the bound or the next 10 s | 0 | 0 |
| Further gain in the next 10 s, m | 3 | 5 |
| On MOVE without a task 10 s after landing | 7 of 9 | 3 of 5 |

The leader runs forward, lands screened and is not hit. Then it stands again, now far ahead of its squad, and the squad does not close the gap. Twenty seconds after landing the lead was still 12 to 48 m (median about 35) in the eight bounds whose squad was still fighting. Followers' bounds (7) ran 22 m but gained only 7 m toward their slots, and kept their place in the squad (lead −2 → +1 m). Example: `ab1-cfaf130d8e2b` `head-s10.log`, leader uid 0 bounding at 82 s with six defenders left. It covered 28 m in 17 s, from 18 m to 44 m ahead of its squad, screened, with no enemy in sight, then stayed there on MOVE, 45 m ahead 20 s later.

**Frame rate.** This panel shared the machine with other agents' runs; the earlier ones had it alone. Mean server frame rate 30.1 in every mission, `ratiomin` 0.90 to 0.93 (alone 0.91 to 0.92), `simWall` 1.00. Frame time at the 95th percentile averaged 45 to 46 ms (alone 42) and the observer's step 6.0 ms (alone 4.5 to 5.1). `fpsmin` fell to 3.7 to 4.5 in 10 of 20 missions, 6 master and 4 prototype, against 14.9 to 17.9 in all 72 missions run alone. The observer's own frame-time count in those fights has no frame over 85 ms. That does not fit a 16-frame average of 4 fps, so the dip is unexplained. The host had 3 to 16 of 32 logical CPUs busy and 8 to 14 GiB free (`hostcpu.csv`, 15:29 to 15:43). I judged no pair starved, because simulation kept real time and no observed frame was long. I counted every pair: the dipped missions fall on both builds and their measures do not sit apart from the others.

### The formation-refresh control

`ab1-6011643155d6`: master `c95a855` against `claude/advance_under_contact_control` `5e0656f`, six mission pairs (three per orientation), seed 20261228, 484 s, all healthy, on a shared machine. The only change is that bCombat's formation refresh also runs while the group reads COMBAT, with long strides on. On master the refresh is off whenever long strides are on. Six pairs give descriptive intervals only.

| Measure | Master | Control arm | Δ | Pairs | Same-build Δ (pairs, ten) |
| --- | ---: | ---: | ---: | :---: | :---: |
| Sustained stops | 0.40 | 0.36 | −0.04 (−0.07 to −0.01) | 5/0/1 | +0.00 (6/1/3) |
| Standing still, six or fewer defenders | 0.71 | 0.67 | −0.06 | 5/0/0 of 5 | −0.02 (5/0/2 of 7) |
| Attackers moving after 90 s | 0.28 | 0.32 | +0.04 | 1/0/5 | −0.02 (6/0/4) |
| Attacker gain along the axis, m | 57.6 | 74.9 | +17.2 (−4.1 to +40.4) | 2/0/4 | −3.3 (4/0/6) |
| Four or more of a squad advancing at once | 0.07 | 0.10 | +0.03 | 2/0/4 | −0.01 (5/1/4) |
| Leader still on MOVE without a task, six or fewer defenders | 0.48 | 0.51 | +0.07 | 1/0/4 of 5 | −0.07 (6/0/1 of 7) |
| Leader still on MOVE without a task, after 90 s | 0.43 | 0.52 | +0.09 | 1/0/5 | −0.03 (7/0/3) |
| Follower still on MOVE without a task, six or fewer defenders | 0.59 | 0.58 | −0.01 | 3/0/2 of 5 | −0.03 (4/0/3 of 7) |
| Leader stall episodes of 10 s or more after 20 s, six missions | 17 (326 s) | 23 (362 s) | | 3/0/3 by seconds | 3/0/7 |
| Attackers alive at 150 s | 0.84 | 0.81 | −0.03 | 3/1/2 | −0.05 (5/0/5) |
| Defenders alive at 150 s | 0.19 | 0.14 | −0.05 | 4/0/2 | +0.06 (3/2/5) |
| Blind stationary behind cover | 0.15 | 0.17 | +0.02 | 1/1/4 | −0.01 (5/0/5) |
| Rounds from protected positions with a confirmed sighting, per soldier | 12.5 | 11.2 | −1.4 | 4/0/2 | −0.3 (5/0/5) |
| Exposed idle | 0.12 | 0.11 | −0.00 | 4/0/2 | −0.01 (5/3/2) |

**It acts, but not on the leader who stalls.** Sustained stops fell in 5 of 6 pairs, by twice the same-build spread. The squad stood still less late in the fight (5 of 5) and moved more after 90 s (5 of 6). The gain rose by 17 m, inside a wide interval. The leaders went the other way: on MOVE without a task more often late in the fight (4 of 5) and after 90 s (5 of 6), and their stalls did not shorten. The refresh renews followers' formation moves. That would explain followers closing up on a leader who still stands, but it is inferred, not traced. The cost side shows no clear loss: casualties are level, defenders alive fell a little, and blind time and rounds from protected positions moved slightly against the arm, as for the prototype. Six pairs on a shared machine. This is worth a ten-pair panel on a machine with no other runs before anyone reads the sign of the leader rows.

**Frame rate.** Shared, as for the prototype: 30.1 fps in every mission, `ratiomin` 0.91 to 0.93, frame time at the 95th percentile 42 to 43 ms. `fpsmin` fell to 4.0 to 4.8 in 6 of 12 missions (4 master, 2 control arm). The same reading as above applies, and no pair was repeated.

## Implications

- **Finding.** The stall the roadmap names is still there on current master, and it has the same shape as on the playtest build: late, on a live MOVE route, without a bCombat task, under Arma's alarm, leaders first. It was already there on `5f6d839`. Early in contact master's extra stillness is in cover holds, which is intended.
- **Interpretation.** Nothing this week was meant to reach that soldier, and the measurements agree. A protected next position along the route, or letting the formation refresh run while Arma's alarm is up (the coordinator's cheap control), would have to act on a leader with a MOVE command and no task while defenders are known and few. Whatever acts there acts in COMBAT, so it has to hold up against the reasons COMBAT is cautious. This panel is the measure for either: ten pairs separate a change of the v1.25 gap's size (+0.10 in sustained stops) from the same-build spread (±0.02). Late leader stillness swings by up to 0.07 between two runs of one build, so a change smaller than about 0.1 there needs more pairs.
- **What the cost side shows.** Master's attackers survive as well as v1.25's, fight more from protected positions and abandon fewer cover moves, but leave more defenders alive at 150 s and spend more time blind. Any fix for the stall should keep the first three and be judged on the last two.
- **The hand-back** is for the lull after a fight. A continuous assault never gives it one, so this panel neither supports nor counts against it, beyond showing that it stays out of the way. Its own benchmark, `bench_combat_order` on its branch, is the one to judge it by.
- **What would change the conclusion.** A same-scene result where the extra late stillness is a formation wait or an engine plan the observer misses, an Altis or village panel with the opposite sign, or a playtest where the late pauses read as sensible caution.

## State and what is left

Complete for the questions asked, including the two follow-up panels. Not measured: v1.25's alarm and orders (its runs predate the squad line), the other scenes of the panel (village, waypointless shift, route edit, Altis), a headless client, and any playtest. Worth doing next, in this order: inspect two or three of master's late leader stalls in the replay (for example `ab1-f6a503c2a9af` `head-s10.log`, A1 from 115 s) to see what the leader is waiting on; then try the coordinator's cheap control, the formation refresh while the alarm is up, on this panel against master.
