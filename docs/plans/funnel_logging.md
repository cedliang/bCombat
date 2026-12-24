# One funnel record for every action

[What the body can deliver](../decision_roadmap.md#what-the-body-can-deliver) · Proposal, nothing built, 24 December 2026 · Base `a8a0b54d` · Work `claude/funnel_logging`

## In short

- Every behaviour should report how often it was offered, chosen, admitted, started, arrived and effective. Today the mod can report the middle of that chain for a run to cover, and almost nothing for any other action.
- I propose one **action record** beside the owner log. The code that already owns a step writes it. An id ties the steps together, and every id is closed exactly once.
- Offers are **counted**, not listed: one line for each squad every ten seconds. A line for each option appears only while tracing.
- The first metre is measured by one small handler that watches only soldiers on an open move, and exists only while recording is on.
- A shipped game records nothing. The cost there is one comparison of a number at each place that could write.
- The first stage covers the run to cover, end to end. Every prototype that moves through the same executor then gets its funnel without further work, except for its offers.

## Decision and scope

**Problem.** The [re-read of the closed prototypes](../research/closed_prototypes_funnel.md) could place almost none of them on the funnel. None logged the time from order to first step or whether the chooser was already moving. Offers were missing for the bound, for both attempts at covering fire and for the look before lying down.

**Outcome that justifies the work.** A new prototype names its action in one place. Its benchmark then prints a table in which every step has a count or says *not recorded*, and the numbers of two studies mean the same.

**Unchanged.** What soldiers decide and do. The owner log, the debug levels, the settings. No gameplay setting is added.

## Evidence before implementation

*Everything in this section was read in the code or in logs at the base, unless it is marked* inferred *or* verify. *Nothing was run.*

### What is logged today

Four places hold records:

- the **owner log** (`bcombat_fnc_owner_log`): the last 10 entries of each soldier, always kept, on his own machine; printed at debug level 70
- the **cover decision** (`bcombat_cover_decision`): the latest one only; printed at level 30
- other debug lines
- the **observers** of the benchmarks

"–" means that no record exists.

| Action | Offered | Chosen | Admitted | Started | Completed | Effective |
| --- | --- | --- | --- | --- | --- | --- |
| **Run to cover** under fire, hop or walk | Latest decision only: best cover, scores, runner-up. Level 30 | Same place. Early exits give a reason, only with debug on | Owner log `requested`, then `moving` with the method. A refused dispatch says only `move rejected` | – (observer: 2 m within 4 s, sampled) | Owner log `holding`, `arrived` or `abandoned` with a reason, with gaps (below) | – (observer, from its own sample time) |
| **Hold** | – | Owner log `holding` or `retained` | Same | Same act | `released`, `departed`, with a reason | – |
| **Stance** under fire | – | Level 7 | – | – | – | – |
| **Return fire, fire task** | Silent refusals. A blocked line at level 8 | Level 6 | Level 6 `BLOCKED` | – (time of the last round only, any weapon) | Level 6 | – |
| **Burst at an unseen enemy** | About ten silent refusals, two at level 8 | Level 40 | Same | – | Level 40 if interrupted. **Nothing when it runs out** | – |
| **Peek, lean, look from cover** | In the voluntary comparison, level 30 | Level 30 | Owner log `lean entered` or `deferred`, level 7 | Owner log for steps to the side | Owner log `lean released`, `peek released`, `retired` | – |
| **Voluntary move** | Level 30, **every option with its score** | Same line | Same line, no reason when refused | – | As for a run to cover | – |
| **Long stride** | – | – | – | – | – | – |
| **Formation renewal** | – | – | – | – | – | – |
| **Smoke** | Status inside the cover decision | Owner log `requested` | `windup`, `command` | `fired` | `released`, `expired`, `canceled` | – |
| **Fragmentation grenade** | Level 3, in part | Level 6 | Level 6 | – | Level 6 | – |

Functions behind the table: `bcombat_fnc_evasive_cover`, `cover_exit`, `cover_dispatch`, `react_return_fire`, `suppress` and `stance_set` in [`suppression.sqf`](../../addons/main/lib/suppression.sqf); `cover_choose` and `cover_decision_note` in [`utility.sqf`](../../addons/main/lib/utility.sqf); `task_set`, `cover_launch`, `task_move_to_cover`, `task_hold_here` and `task_fire` in [`task.sqf`](../../addons/main/lib/task.sqf); `initiative_try` in [`initiative.sqf`](../../addons/main/lib/initiative.sqf); `can_stride` and `stride_try` in [`stride.sqf`](../../addons/main/lib/stride.sqf); `try_refresh_formation` in [`maintenance.sqf`](../../addons/main/lib/maintenance.sqf).

**Strides have a record on a branch only.** `claude/alarm_strides` writes `stride refused` with the first reason, such as `engaged fired`, once for each long stand of a leader. That is the right idea: one reason, once an occasion. It is not on master.

**Debug is on by default on a dedicated server, at level 0 only.** So the long form of the cover decision is built there today and never printed.

### Why the present records cannot give a funnel

1. **No id.** A second request by the same soldier can only be told from the first by time.
2. **One run writes several `moving` lines:** hop, walk after the hop, order given again. In 12 logged 24 against 24 fights (`ab1-6011643155d6`, both builds) I counted 90 requests a fight and 122 `moving` lines. The observer's `covMov` counts the lines, not the runs.
3. **Some runs have no ending.** In the same fights 90 requests met 78 lines of `holding`, `arrived` or `abandoned`. Some of the missing 12 were still open at the end. One known cause: when a newer order has already taken the claim, `cover_hold_begin` returns false and the arrival is not written. The reverse also occurs: `stayed at current cover` writes `holding` without any run.
4. **The dead lose their last records.** The observer stops reading a soldier once he is dead, before it empties his log.
5. **A soldier who changes machine loses all of them.** `bcombat_fnc_owner_clear` deletes the log, which is never sent anywhere. The server's observer sees nothing of a soldier on a Headless Client.
6. **The method is dropped.** The observer's `own` event leaves out the field that says hop, `doMove` or `moveTo`. The arms probe keeps it but leaves out the trigger.
7. **Observer times are visit times.** Protection after landing and the 2 m check start when the observer next looks, not at the order or the landing.
8. **Covers that score zero or less are never seen.** Each collector keeps the best place above zero for an object. "Nothing there" and "something there, not worth it" look the same.

### To verify before or during stage 1

- Lines of server and Headless Client reach the same captured stream, because the harness starts both in one container. *Verify* that long lines from the two do not cut into each other.
- `clientOwner` gives a stable, distinct number on the server and each Headless Client.
- The cost of one check of a switched-off record, and of the watcher at 15 open moves.
- Whether every way a move can end passes `bcombat_fnc_task_clear` or `task_self_clear`. I found none that does not, but I did not trace a terminated script in every case.

## Proposed change

### Names of the steps

| Step | Meaning for a move |
| --- | --- |
| **Offered** | The option had a score in a comparison. A closed gate before that is *not looked*, with its reason |
| **Chosen** | It won the comparison |
| **Admitted** | The owner accepted it and the first order went out |
| **Started** | The body is 0.5 m nearer the goal |
| **Arrived** | The task's own verdict |
| **Effective** | Stated for each action, below |

The roadmap's words fit a move. For other actions I propose:

| Action | Started | Arrived becomes | Remark |
| --- | --- | --- | --- |
| Hold | – | **Kept** until released | Nothing to start: he is already there |
| Stance | Body begins the change | **Reached**: `stance` reads the pose asked for | The command returns at once, the body does not |
| Fire task, return fire, burst | **First round** | **Finished**: burst done, target down, time over | Turning and aiming lie between *admitted* and *first round* |
| Peek, lean, look | Body begins to rise or lean | **Up**: he is in the pose | Then lowered, with a reason |
| Long stride | 0.5 m along the route | **Path came** stands between *admitted* and *started*. Arrived is 20 m made | The mod only borrows his behaviour. Arma moves him |
| Formation renewal | 0.5 m nearer his slot | Slot reached, or 10 s over | Also log whether the order **stopped** a man who was walking |
| Smoke, grenade | Throw animation | **Thrown** | Effective needs the place of the cloud or burst |

### One format

One record per line, on the machine that owns the soldier, with the tag `[BC_ACT]`. The body is a JSON array. **The first line of each machine names the fields**, so a reader looks a value up by name and an old log stays readable.

| Line | When | Fields |
| --- | --- | --- |
| `DEF` | Once a machine | Format version, machine, recording level, table of actions with steps and windows, field names of every line, edges of the margin buckets |
| `WIN` | For each squad and 10 s | Machine, from, to, squad, list of [action, trigger, answer, winner, count, sum of margins, buckets of margins] |
| `OPEN` | Chosen | Id, time, soldier, action, trigger, winner's score, runner-up, its score, state |
| `LEG` | An order went out | Id, time, number, method, metres left, why not the better method |
| `CLOSE` | Once an id | Id, time, result, reason, body times, metres left, id that replaced it |
| `EFF` | After the window | Id, seconds after completion, the soldier's own view of the result |
| `OPT` | Tracing only | Id or 0, time, soldier, action, option, score, named terms |

**State at the choice, for a move:** stance, speed (m/s), bearing of the goal from his motion and from his facing (degrees, −180 to 180), distance (m), animation, overall damage, leg damage. These are the fields the [moving-start brief](../research/moving_start.md) asks for.

**Body times in `CLOSE`,** in seconds from the first order: 0.5 m of any movement, 0.5 m nearer, 2 m nearer, time under 0.5 m/s before the first step, the same after it.

An invented run of 8 m, from a crouch, started by a hop and finished on foot:

```text
[BC_ACT] ["WIN",2,40,50,"2:12",[["cover run","incoming fire","won","",2,31.5,[0,1,1,0]],["cover run","incoming fire","lost","stay",3,22.0,[1,2,0,0]],["cover run","incoming fire","not looked","throttled",9,0,[]]]]
[BC_ACT] ["OPEN","2:57",41.20,"2:341","cover run","incoming fire",62.4,"stay",48.1,["CROUCH",0.2,"na",-85,8.1,"amovpknlmstpsraswrfldnon",0.1,0]]
[BC_ACT] ["LEG","2:57",41.24,1,"direct hop",8.1,""]
[BC_ACT] ["LEG","2:57",42.96,2,"doMove",3.4,"hop ended: blocked"]
[BC_ACT] ["CLOSE","2:57",44.31,"arrived","in cover",[0.62,0.70,1.31,0.66,0.35],0.8,""]
[BC_ACT] ["EFF","2:57",3.0,["protected",1,"protected at landing",1,"rifle round after","na"]]
```

A run that was refused: `["CLOSE","2:58",47.10,"refused","place reserved",["na","na","na","na","na"],6.2,""]`. It has no `LEG`, and that is how a reader sees that it was never admitted.

**Rules**

- **Who:** `netId`, the same on every machine. The observer's `ROSTER` line prints it beside its own number, which it already keeps in memory.
- **When:** mission `time` with two decimals. All task and hop deadlines use it. It gains at most 0.1 s a frame, so times from a server under 10 frames a second are not to be used.
- **Missing is not zero.** `"na"` means not measured or never reached. The result says which.
- **Reasons are plain words.** The wording of the owner log is kept where there is one.
- **Results are few:** `arrived`, `finished`, `refused`, `called off`, `replaced`, `dead`, `changed machine`, `open at end`. The reason carries the detail.
- **Lines stay under 960 bytes,** as the observer's do. A `WIN` that is longer is split.

### How the lines of one action hang together

- **The id** is the number of the machine and a running number there, such as `2:57`. It is made at the choice. If an action has no comparison, it is made at the request, with an empty winner's score.
- **It travels with the action,** in the arguments of the task and in the cover record. Code that needs it does not search for it.
- **One open action for each part of the body:** movement, fire, posture, throwing. Opening a second one in the same part closes the first as `replaced`, with the new id. A soldier may run and hold a fire order at once, so one slot for everything would be wrong.
- **A change of method is a new `LEG`,** never a new action: hop, walk after the hop, order given again.
- **A walk that a reaction takes over** (`task_adopt_cover`) keeps its id. A `LEG` with the method `taken over` and the new trigger marks the moment. The reader counts it once, under the action it began as.
- **The backstop.** When a task goes and its action is still open, `task_clear` or `task_self_clear` closes it with the reason `no reason given`. The tests require that this count is zero for registered actions. A new way out that forgets its record therefore shows itself.
- **At the end of a benchmark** the observer asks for a flush. Open actions close as `open at end`. So **opened = closed, always**, and the reader refuses a log where it does not hold.

### Where each step is written

No new controller. Each line is written by the function that already decides or commands.

| Step, run to cover | Written in | Remark |
| --- | --- | --- |
| Not looked | `cover_exit` | Has all early reasons already: `running`, `throttled`, `explicit`, … |
| Offered, won or lost | `evasive_cover`, after `cover_choose` returned | Every option and score is at hand there |
| Chosen | Same place, when `cover` won | Makes the id |
| Refused | `cover_dispatch` | Must name which of its checks failed. It returns "" for all of them today |
| Admitted, method | `task_move_to_cover`, beside the owner log's `moving` lines | First `LEG` |
| Called off before the order | `cover_launch` | Has nine named reasons already. The result is `refused` |
| Started, body times | The watcher (below) | |
| Arrived, called off | `task_move_to_cover`, beside its owner-log lines | Including the arrival whose hold was refused: `arrived`, `newer order holds him` |
| Killed | The `Killed` handling, before the task is cleared | |
| Changed machine | `on_unit_local`, before `task_clear` | |

For the other actions: `initiative_try` and `voluntary_commit`; `react_return_fire`, `suppress`, `suppress_burst_tick` and `task_fire`; `stance_set`; `stride_try` and `stride_end`; `try_refresh_formation`; the smoke and throw functions.

### Offered, at a bounded cost

A line for each decision would be too much, and most would say the same. So the owner **counts**:

- The key is squad, action, trigger, answer and winner. The value is a count, the sum of the margins, and the number of margins in four buckets: under 5, 5 to 20, 20 to 50, above 50 points.
- **Four answers:** *not looked* (with the gate's reason), *nothing eligible*, *lost* (to whom, and by how much), *won*.
- The window is ten seconds. The first count after it ends writes the old one out. No timer is needed.
- **Margins are only compared within one action and one build.** Points for a run to cover and points for a voluntary move are different scales.

**What it cannot tell in stage 1.** *Nothing eligible* includes covers that scored zero or less (point 8 above). Counting those needs a counter inside the collectors, which are a hot path. I would leave that to tracing.

*Not looked* counts events, not soldiers. A man under heavy fire adds many. The table therefore never uses it as the base of a percentage.

**A gate with many conditions,** such as `can_stride`, returns one yes or no. The reason comes from a second function which is called only after a "no", only while recording, and once an occasion. `claude/alarm_strides` does this. The gate stays the only source of truth, and a test checks that the two agree.

### Started: who watches the body

The observer looks at a soldier about every 1.25 s. A start takes one to three. The travel loop of the task sleeps 0.1 s and is late under load, and the hop has its own handler. Neither alone sees the whole run.

**Proposal: one watcher on each machine.** The function that writes the first `LEG` hands it the soldier, the goal and the order time.

- **One per-frame handler for all open moves.** It is added with the first and removes itself after the last.
- **Each frame and move:** position, distance to the start, distance to the goal, speed. No rays, no commands, no writes outside its own list.
- **It never ends a move.** Arrival is the task's verdict. The watcher only supplies the times for `CLOSE`.
- **Nearer the goal, not only moved.** In the [body study](../research/body_floor.md) 187 of 720 plain `doMove` starts had gone 2 m without coming 2 m nearer. Both are kept. *Started* means nearer.
- **On a Headless Client** it runs there and writes to that process's log. Nothing is sent over the network.
- **When the soldier changes machine,** the old one closes the action as `changed machine`. The new one opens its own if it decides again. Two half records are honest. Joining them would need traffic between machines.

*Inferred cost:* 90 runs of 2.5 to 5 s in a fight of 150 s are two to three open moves at a time among 48 men. Peaks will be higher.

### Effective, for each action

| Action | Effective means | Soldier's own view, written by the mod | Truth, written by the observer | It does not show |
| --- | --- | --- | --- | --- |
| **Run to cover, voluntary move** | At landing or within 3 s after, he is protected at the height his body has, **or** his rifle fired | `close_cover_probe` against the threat he perceives. Time of his next rifle round | Bones a living enemy who knows of him can see | That he lives because of it. That the place stays good |
| **Hold** | Protected for at least half of it | Same check at the start and at release | Same, each visit | That leaving would have been worse |
| **Fire** | A round left the rifle within 3 s | Time of the first round, rifle only | Nearest distance of the rounds to an enemy, and to the point aimed at | That a miss was useless. The enemy's suppression is a separate column |
| **Peek, lean, look** | A view gained within 2 s of being up | His own fresh sighting of the target | Whether a clear line existed | A look that finds nobody is not a failure. Print it as *looked, nobody there* |
| **Stance** | Pose reached and the threat's line cut | As for a run | Same | – |
| **Stride** | 20 m in 20 s | Own distance | Distance of his squad to him | That his squad followed. Show that beside it |
| **Formation renewal** | Nearer his slot after 3 s | Own distance | Squad standing | Whether he would have gone anyway |
| **Smoke** | Cloud between him and the threat within 6 s | Place of the shell | Lines cut between enemies and squad | – |

**Two views, two lines, never mixed.** `EFF` holds only what the soldier can know. The observer writes its own line, `BTF_ACTEFF`, with the same id. The mod must not read it. A man who is protected from where he *thinks* the enemy is, and visible to the real one, is then plain to see: a fault of knowledge, not of the move.

**How the observer learns of a landing in time:** while recording, `CLOSE` also raises a CBA event on its own machine. The observer measures in that frame and again after 3 s. For soldiers on a Headless Client the server's observer hears nothing, and the column says *not recorded*.

The windows are proposals. They stand in the table of actions and are printed in `DEF`, so a study that changes them says so in its log.

### Cost and switches

One variable on each machine, `bcombat_action_record`. It is not a CBA setting: it changes no play and players have no use for it.

| Level | Who sets it | What is written |
| --- | --- | --- |
| **0**, shipped | Default everywhere | Nothing. One comparison of a number at each site. No counts, no ids, no watcher |
| **1**, benchmark | The observer, on every machine | All lines but `OPT` |
| **2**, trace | By hand, small scenes only | Also one `OPT` for each option of each decision |

**Estimate for one 24 against 24 fight** at level 1. A present log of such a fight holds about 510 kB in some 2,700 lines (`ab1-6011643155d6`).

| Lines | Count | Size |
| --- | ---: | ---: |
| Runs to cover: 90 × (`OPEN`, 1.4 `LEG`, `CLOSE`, `EFF`, `BTF_ACTEFF`) | 490 | 70 kB |
| `WIN`: 6 squads × 15 windows | 90 | 45 kB |
| **Stage 1** | **about 580** | **about 115 kB** |
| Fire tasks, bursts, stance, looks: *a guess, 400 actions* | 1,600 | 230 kB |

Runs were counted. Bytes a line and everything about fire are estimates. If stance alone makes hundreds of lines, it gets counts only.

Level 2 is not for whole fights: 1,715 decisions in 32 small trials, with several options each, already gave thousands of lines.

**Hot paths.** Nothing is written per bullet, in `bullet_incoming` or in the suppression handler. The nearest site is a *not looked* count after `evasive_cover` was called: one map lookup and an addition. In `FiredMan` an open fire action takes its first round. That is one variable read, and only while recording.

**Builds without the records.** The observer asks whether `bcombat_fnc_action_open` exists. If not, it sets nothing and writes `records: no` in its `BTF_META` line. An A/B against an older base runs as before. The table shows *not recorded* for that build, never 0, and gives no difference. Requested, arrived and called off can still be counted from the owner log, in rows marked *old count*.

### Which record styles stay

| Style | Verdict | Why |
| --- | --- | --- |
| Owner log, `[time, activity, phase, trigger, outcome, reason]` | **Keep, unchanged** | It explains one soldier, serves the overlay and tests, and costs little. A ring of 10 cannot count. Its words are taken over |
| Level-30 cover decision | **Keep** | For reading one decision. The counts take its place in studies |
| Observer's `own` events | **Keep for the replay, retire for funnels** | No id, no method, lost at death |
| `covMov`, `covArr`, `covHold`, `covPhysM`, `covProtL` | **Keep for old comparisons, name them as old counts** | They count lines and visits |
| Arms probe's `FCA_notes`, `time~activity\|phase\|outcome\|reason` | **Retire** once its reader takes the new lines | Has the method, lacks the trigger and an id. Made by wrapping functions |
| Cover-ahead trace, `key=value` lines | **Replace** by `OPT` | Right content, own reader. *It is on `claude/cover_ahead`, not on master* |
| Positional JSON lines of the observer | **Take over, with field names in `DEF`** | The reader for them exists. Its review named reading by position as the weakness |

### What the readers print

One Python module, `tools/action_records.py`, reads the lines and checks them. `teamfight_analysis.py` and the readers of the arms probe call it. Neither has its own copy of steps or windows: they come from `DEF`.

One table for each action and build. Invented numbers:

```text
cover run · incoming fire                  base             head       paired difference (10 missions)
not looked, throttled (events)         212 a mission    208
offered                                 61.0 a mission   60.2           -0.8  [-4.1, 2.6]
chosen                                  38.4   63 %      41.0   68 %    +2.6  [-0.9, 6.0]
admitted                                36.9   96 %      39.6   97 %
started                                 33.0   89 %      37.9   96 %    +4.9  [ 1.8, 8.1]
arrived                                 27.7   84 %      32.5   86 %
effective, his own view                 21.1   76 %      25.0   77 %
effective, observed                     17.2   62 %      20.4   63 %
choice to order, median s                0.04             0.04
order to 0.5 m nearer, median s          1.10             0.62          -0.48 [-0.60,-0.35]
order to arrival, median s               2.90             2.35
base, ended early: called off 4.5, dead 2.2, replaced 1.9, changed machine 0, open at end 0.6
base, refused:     place reserved 1.1, may not act 0.4
base, lost to:     stay 14.2 (median bucket 5 to 20), press 7.3, smoke 1.1
```

- **The mission is the unit.** Each mission gives one count and one median. Differences are taken inside a pair and resampled over pairs, with the existing `summarize_paired_metric`.
- Each percentage is a share of the step before. *Effective, observed* is a share of *arrived* as well.
- **Medians cover only those who got that far.** The number who did not stands above, so a build cannot look faster by losing its slow runs. For the first step the reader also prints the share started within 1 s and 2 s of all orders.
- A soldier who starts moving is a case of its own. The reader can split any table by speed at the choice (0.5 m/s), stance, bearing and method.
- **It refuses** a log where opened and closed differ, an id is closed twice, or the format versions of two builds differ.

Lines of their own are needed: the present `BENCH` row stands near its limit of 950 bytes. `BTF_observerVersion` goes to 3, and the analyser then refuses to pool old with new runs, as it does today.

### How a new prototype registers

One table in a new module, `addons/main/lib/action.sqf`:

```sqf
// name, part of the body, triggers, name of "arrived", seconds until the check of the effect
bcombat_action_table = [
	["cover run", "move", ["incoming fire", "hit", "request"], "arrived", 3],
	["contact cover", "move", ["contact"], "arrived", 3],
	["burst", "fire", ["suppress"], "finished", 3]
];
```

A move that goes through `task_move_to_cover` already carries a trigger word. **A new trigger with a row here gets every step from *admitted* to *effective* from the shared executor.** The prototype adds one call where it compares its options. A trigger without a row is still recorded, under its own word, and the table marks it *unregistered*.

## Implementation and verification

### Stages

Each stage is one mechanical change. None is mixed with a change of behaviour.

| Stage | Contents | Files |
| --- | --- | --- |
| **1. Run to cover, end to end** | Table, id, counts, watcher, backstop, `EFF`. Every trigger of `task_move_to_cover` gets steps from the order on; offers for reactions only | New `lib/action.sqf`; `XEH_preInit.sqf`; `suppression.sqf`, `task.sqf`, `owner.sqf`, `unit.sqf`, the `Killed` handler. `teamfight_observer.sqf` (switch, flush, netId in `ROSTER`, `BTF_ACTEFF`). New `tools/action_records.py`, `teamfight_analysis.py`, `test_teamfight_tools.py` |
| **2. Fire and posture** | Fire tasks, return fire, bursts with an ending when they run out, first round, hold, stance, peek and lean | `suppression.sqf`, `task.sqf`, `event_handlers.sqf`, observer |
| **3. The rest, and the probes** | Offers of voluntary moves, strides, formation renewal, smoke, grenades. Arms probe reads the new lines | `initiative.sqf`, `voluntary.sqf`, `stride.sqf`, `maintenance.sqf`, `grenades.sqf`, `arms.sqf`, `read_arms.py`, `read_postures.py` |

*My estimate of size:* stage 1 is some 200 lines of SQF in the mod, 250 of tests, 250 of Python. If formation renewal is to be judged earlier, its part of stage 3 is small and can go first.

### Tests that the records are right

| Test | True result known beforehand | Expected |
| --- | --- | --- |
| `test_action_records`, eight soldiers in the VR world, one case each | 1 reaches cover · 2 his cover is already reserved · 3 gets a new order on the way · 4 is killed on the way · 5 hops, then walks · 6 has `PATH` locked · 7 has no cover near · 8 stands behind good cover | 1 `arrived` · 2 `refused`, place reserved, no `LEG` · 3 `called off` or `replaced` with the order named · 4 `dead` · 5 one id, two `LEG`s · 6 and 7 a count, no id · 8 `lost` to `stay` with the margin computed in the test |
| Times, in the same scene | The test logs the soldier's position every frame itself | First 0.5 m and 2 m agree within one frame |
| Conservation | Opened = closed. No `no reason given`. No watcher left when all are closed | Exact |
| Taken over | A voluntary walk becomes a reaction | One id, one `taken over` |
| Switch | Level 0 | No line, no handler, no variable on any soldier |
| `test_hc_action_records`, with `--hc` | A soldier runs on the Headless Client. Another changes machine on the way | Full chain from the client's machine number. `changed machine` once, and no second closing |
| Reader, offline | A small log written by hand with known counts, one broken log for each refusal, one log without records | Exact table, a clear refusal, *not recorded* |

Stage 2 adds a soldier with an open line, one with a wall before his muzzle and one with an empty rifle. Stage 3 adds a leader for each reason why a stride is refused.

The search already skips places it knows to be reserved, so case 2 reserves the place between choice and dispatch.

`bcombat_action_` joins the list of running state in `initServer.sqf`, or the suite reports it as a leaked setting.

### Showing that logging changes no behaviour

Fights differ from each other, so equality cannot be proven by fighting. Three separate checks:

1. **By reading.** The change adds calls whose results nobody uses. The records never call `random`, give an order, write a variable that a decision reads, or wait. A decision function returns what it returned before.
2. **By controlled cases.** The cover, launch and voluntary tests pass at level 0, 1 and 2.
3. **In fights, against the spread of the same build.** Ten pairs at each of the two frame rates in use, for each question:
   - Master against the branch at level 0, with `ab`. This is what players get.
   - Level 0 against level 1 on the branch. `ab` forces a setting on both builds alike, so this needs a second scene in `bench_teamfight_cal` with records off, as the minimal observer has.

   Look at survivors, ground, runs to cover from the old counts, and frame time. The difference should lie inside what a build shows against itself. *That shows no large effect. It does not show none.*

**Stop or revise if** level 1 costs more than 2% of frame rate in a 24 against 24 fight, if the log grows by more than half in stage 1, or if closings without a reason cannot be brought to zero. In the last case the task has an exit nobody knows of, and that is a finding of its own.

## What I would not do

- **A line for every decision or round.** The counts answer the question. The trace is there for the odd case.
- **Extend the owner log into the funnel.** It would need an id and no limit, always on, in every game.
- **Wrap the mod's functions from a probe as the standard.** Each probe has done it its own way. A wrapper sees arguments and results, not reasons, and breaks when a function changes.
- **Send records over the network.** Every machine has a log.
- **Let the observer decide what *started* or *arrived* means.** The owner knows its order. The observer supplies truth about enemies.
- **One score for the whole funnel.** A single number hides the step that failed, which is the point.
- **Repair what the records uncover in the same change.** Silent gates, runs without an ending and bursts that never fire will show up. Each is its own decision.
- **Print funnels for old runs as if they were new ones.** Their counts mean something else.

## Questions for the coordinator

1. **Do the records ship, switched off?** *I recommend yes.* `ab` tests the same binary that players get. A special build would test something else.
2. **On for every benchmark, or only where asked?** *I recommend the teamfight observer and the arms probe turn them on, and others ask.* Timing benchmarks should stay as they are.
3. **Before the moving-start prototype?** *I recommend stage 1 first.* That prototype is the first that needs the time to the first metre. The study that runs before it can use its own probe, but should take the field meanings above.
4. **Is a cover effective when he is protected as he crouches there, or as he will fight there?** *I recommend the height his body has at that moment, at landing and after 3 s.* Fighting from it is the other half of the definition: his rifle fired.
5. **Are the windows right:** 3 s after landing, 3 s to the first round, 2 s for a look? *I recommend starting with these.* Three seconds is also what the [position comparison](position_comparison.md#how-to-measure-it) asks for. Times are recorded, so a reader can shorten a window later, not lengthen it.
6. **Should the owner log's missing arrival be repaired?** *I recommend yes, as a small commit of its own after stage 1,* since other readers count from it.

## Results and handoff

Nothing is built and nothing was run. The table of today's records was read in the code at `a8a0b54d`. Counts of requests, lines and bytes come from the 12 logs of `ab1-6011643155d6`. Costs are estimates, and the step names and windows are proposals.

**Next action** — The coordinator answers questions 1 to 3. Then one contributor builds stage 1 on a branch from `master`, starting with `test_action_records` and the hand-written log for the reader.
