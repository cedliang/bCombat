# One funnel record for every action

[What the body can deliver](../decision_roadmap.md#what-the-body-can-deliver) · Stage 1 built and verified, 24 December 2026 · Base `27917665` · Work `claude/funnel_records` · Proposal written at `a8a0b54d` on `claude/funnel_logging`

## In short

- Every behaviour should report how often it was offered, chosen, admitted, started, arrived and effective. Today the mod can report the middle of that chain for a run to cover, and almost nothing for any other action.
- I propose one **action record** beside the owner log. The code that already owns a step writes it. An id ties the steps together, and every id is closed exactly once.
- Offers are **counted**, not listed: one line for each squad every ten seconds. A line for each option appears only while tracing.
- The first metre is measured by one small handler that watches only soldiers on an open move, and exists only while recording is on.
- A shipped game records nothing. The cost there is one comparison of a number at each place that could write.
- The first stage covers the run to cover, end to end. Every prototype that moves through the same executor then gets its funnel without further work, except for its offers.
- **Stage 1 is built.** [Stage 1 as built](#stage-1-as-built) says what was built, where it differs from the proposal below and why, and how it was verified. Where the two disagree, that section and the code hold. Stages 2 and 3 remain proposals.

## Decision and scope

**Problem.** The [re-read of the closed prototypes](../research/closed_prototypes_funnel.md) could place almost none of them on the funnel. None logged the time from order to first step or whether the chooser was already moving. Offers were missing for the bound, for both attempts at covering fire and for the look before lying down.

**Outcome that justifies the work.** A new prototype names its action in one place. Its benchmark then prints a table in which every step has a count or says *not recorded*, and the numbers of two studies mean the same.

**Unchanged.** What soldiers decide and do. The owner log, the debug levels, the settings. No gameplay setting is added.

## Evidence before implementation

*Everything in this section was read in the code or in logs at the proposal's base `a8a0b54d`, unless it is marked* inferred *or* verify. *Nothing was run for it. It describes the mod before stage 1.*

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

All four were checked while building: see [what the checks returned](#what-the-checks-returned).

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

*This section describes the format as built (version 1). What changed from the proposal is listed under [deviations](#deviations-from-the-proposal).*

One record per line, on the machine that owns the soldier, with the tag `[BC_ACT]`. The body is a JSON array. **The first lines after a level is set name the fields**, so a reader looks a value up by name and an old log stays readable. Every line is also raised as the local CBA event `bcombat_actionLine`, which is how a test or the observer hears of it.

| Line | When | Fields |
| --- | --- | --- |
| `DEF` | Each time the level is set | Format version, machine, level, label, time, edges of the margin buckets, window |
| `ACT` | After `DEF`, one for each action | Machine, action, part of the body, triggers, name of "arrived", seconds until the check of the effect |
| `FLD` | After `DEF`, one for each kind of line | Machine, kind, field names, and the names inside its nested array where it has one |
| `WIN` | For each squad and 10 s | Machine, from, to, squad, list of [action, trigger, answer, winner, count, sum of margins, buckets of margins]. Eight entries a line at most |
| `OPEN` | Chosen, or requested where no comparison ran | Id, time, soldier, action, trigger, winner's score, runner-up, its score, state |
| `LEG` | An order went out | Id, time, number, method, metres left, note |
| `CLOSE` | Once an id | Id, time, result, reason, body times, metres left, id that replaced it, hits taken while it was open |
| `EFF` | 3 s after an arrival | Id, seconds after the arrival, protected at landing, protected now, seconds since his last round |
| `OPT` | Level 2 only | Id or 0, time, soldier, action, option, score, named terms |
| `HOLD` | Level 2 only, each look at a begun hold | Machine, time, soldier, how the hold ends or nothing, what the hold is, the body, what he and his squad know of the threat, counts over the eight enemies seen last, the view, and for a rise and a step to the edge the rules that refuse it and what it would show ([blind holds](blind_hold_return.md#the-trace)) |
| `HTRY` | Level 2 only, each comparison made for a holder | Machine, time, soldier, target, release, sight time, source, options with scores, winner, what was done, seconds without a view if he is a blind holder, and why no look was on offer or what became of it for each enemy |
| `PEEK` | A voluntary look over cover, ten seconds after it is over | Machine, time, soldier, trigger, mission time of the squad's sighting it rests on (-1 for a sight of his own), pose, distance, how long it lasted, seconds from the choice to the raise, the pose, a clear line, his own sight time, the target order and the first round, rounds, how far the enemy stood from the place at the order, why it ended, and for the ten seconds after whether he lives and still holds, how far he went, rounds, hits taken and whether he saw the enemy. `python3 tools/voluntary_looks.py <run>` counts them |
| `END` | The flush | Machine, time, opened, closed |

**State at the choice, for a move:** stance, speed (m/s), bearing of the goal from his motion and from his facing (degrees, −180 to 180), distance (m), animation, overall damage, leg damage. These are the fields the [moving-start brief](../research/moving_start.md) asks for. The bearing from his motion is `"na"` below 0.2 m/s.

**Body times in `CLOSE`,** in seconds **from the `OPEN` line** (the choice, which the request follows in the same call, or the request itself where nothing was compared): 0.5 m of any movement, 0.5 m nearer, 2 m nearer, time under 0.5 m/s before the first 0.5 m nearer, the same after it. The first order is the first `LEG`, so a reader has the time from request to order and from order to step as well.

Lines of a real 8 against 8 fight (`ab1-d64c24d5415a`, `FLD` and `WIN` shortened):

```text
[BC_ACT] ["DEF",1,2,1,"cal_broken_8v8_w",0.17,[5,20,50],10]
[BC_ACT] ["ACT",2,"cover run","move",["incoming fire","hit","request","reconsider"],"arrived",3]
[BC_ACT] ["FLD",2,"CLOSE",["id","time","result","reason","body","left","replacedBy","hits"],["any05","near05","near2","slowBefore","slowAfter"]]
[BC_ACT] ["OPEN","2:1",4.41,"2:130","cover run","incoming fire",21.63,"press",7.81,["STAND",2.69,23,28,13.79,"amovpercmrunsraswrfldf_ldst",0,0]]
[BC_ACT] ["LEG","2:1",4.43,1,"direct hop",13.79,"14 m route"]
[BC_ACT] ["CLOSE","2:1",9.80,"arrived","holding",[0.18,0.18,0.58,0,1.02],0.02,"",0]
[BC_ACT] ["WIN",2,0.17,10.17,"2:126",[["cover run","incoming fire","not looked","throttled",10,0,[0,0,0,0]],["cover run","incoming fire","won","",1,13.82,[0,1,0,0]],["cover run","incoming fire","lost","press",3,43.43,[0,2,1,0]]]]
[BC_ACT] ["EFF","2:1",3.01,0,0,2.42]
[BC_ACT] ["END",2,120.30,18,18]
[BTF_ACTEFF] ["2:1",0,9.64,[6,0],[6,0]]
```

A run that was refused has an `OPEN` and a `CLOSE` with the result `refused` and no `LEG`, and that is how a reader sees that it was never admitted.

**Rules**

- **Who:** `netId`, the same on every machine. The observer's `ROSTER` line prints it beside its own number.
- **When:** mission `time` with two decimals. All task and hop deadlines use it. It gains at most 0.1 s a frame, so times from a server under 10 frames a second are not to be used.
- **Missing is not zero.** `"na"` means not measured or never reached. The result says which.
- **Reasons are plain words.** They are the words of the decision log: the `CLOSE` reason of a move is the reason the cover task gave there.
- **Results are few:** `arrived`, `refused`, `called off`, `replaced`, `dead`, `changed machine`, `open at end`. The reason carries the detail. Stage 2 adds `finished`.
- **Lines stay under 960 bytes,** as the observer's do. That is why the header is several lines and a `WIN` is split.
- **A stretch runs from `DEF` to `END`** on one machine. Server and Headless Client write into the same captured stream, so every header line carries its machine and every id begins with it.

### How the lines of one action hang together

- **The id** is the number of the machine and a running number there, such as `2:57`. It is made at the choice. If an action has no comparison, it is made at the request, with an empty winner's score.
- **It waits on the soldier, then travels with him.** *As built:* the choice leaves the record on the soldier as pending (`bcombat_action_pending`). The request that follows in the same call takes it over as his open move (`bcombat_action`); a refusal closes it. The task's arguments are unchanged, so the task and the hop needed no edit. Both variables are local to his machine and exist only while recording.
- **One open action for each part of the body:** movement, fire, posture, throwing. Opening a second one in the same part closes the first as `replaced`, with the new id. A soldier may run and hold a fire order at once, so one slot for everything would be wrong. *As built:* stage 1 has the one slot for movement. A cover run that a newly chosen one supersedes closes as `replaced` and names the new id. One that any other order supersedes closes as `called off` with the task's reason, such as `order replaced`.
- **A change of method is a new `LEG`,** never a new action: hop, walk after the hop, order given again.
- **A walk that a reaction takes over** (`task_adopt_cover`) keeps its id. A `LEG` with the method `taken over` and the new trigger marks the moment. The reader counts it once, under the action it began as.
- **The backstop.** When a cover task goes and its action is still open, `task_clear` or `task_self_clear` closes it as `called off` with the reason `no reason given`. The tests require that this count is zero for registered actions. A new way out that forgets its record therefore shows itself.
- **At the end of a benchmark** the observer sets the level to 0, which flushes. Open actions close as `open at end`, the last counts are written, and `END` gives the two totals. So **opened = closed, always**, and the reader refuses a log where it does not hold or where a stretch has no `END`. *One gap, found later in one log of 1,437 of this format:* the flush is scheduled code and takes a few frames, so a soldier can open an action between the closing of the others and the `END`. The machine then truthfully counts one more opened than closed, and the ending follows after the `END`. The reader counts such an action as `open at end` if it was opened within 0.5 s of the `END` and the machine's own totals agree, and still refuses every other difference. Running the flush in one frame (`isNil`) would close the gap in the mod.

### Where each step is written

No new controller. Each line is written by the function that already decides or commands. *This table is as built.* The proposal put a call beside each line of the decision log in `task_move_to_cover`. The build takes them from **one hook at the end of `bcombat_fnc_owner_log`** instead: the decision log already writes every step of the cover activity, with the method and the reason, so the records use its words and cover every way through the task and the hop without a call in either.

| Step, run to cover | Written in | Remark |
| --- | --- | --- |
| Not looked | `cover_exit` | Has all early reasons already: `running`, `throttled`, `explicit`, … |
| Offered, won or lost | `evasive_cover`, after `cover_choose` returned (`action_offer`) | Every option and score is at hand there |
| Chosen | Same place, when `cover` won | Makes the id and writes `OPEN` |
| Withdrawn | `evasive_cover`, where a decision is dropped after the comparison | A fifth answer, below |
| Refused before any task | `evasive_cover`, when `cover_dispatch` returned "" | The new `cover_dispatch_reason` names which check failed. It repeats the checks of `cover_dispatch` in their order and is called only after a refusal, only while recording |
| Requested | Decision log `cover` / `requested` → `action_request` | Takes the pending record over, or opens one for a move nobody compared. Starts the watcher |
| Admitted, method | Decision log `moving` → `LEG` | The method is the log's outcome (`direct hop`, `doMove`, `moveTo`), the note its reason |
| Taken over | `task_adopt_cover` | A `LEG` with the method `taken over` |
| Started, body times | The watcher (below) | |
| Arrived | Decision log `holding` or `arrived` | Plus one call in `task_move_to_cover` for the arrival the log does not write: `arrived`, `newer order holds him` |
| Called off, refused after the request | Decision log `abandoned` | `refused` when no order had gone out, with the launch's reason. `replaced` when a new choice waits. Otherwise `called off` |
| Killed | The `Killed` handler, before the task is cleared | |
| Changed machine | `on_unit_local`, before `task_clear` | |
| Hit while open | `eh_hit`, after its own checks | One counter on the open record |
| No reason given | `task_clear`, `task_self_clear` | The backstop |

For the other actions: `initiative_try` and `voluntary_commit`; `react_return_fire`, `suppress`, `suppress_burst_tick` and `task_fire`; `stance_set`; `stride_try` and `stride_end`; `try_refresh_formation`; the smoke and throw functions.

### Offered, at a bounded cost

A line for each decision would be too much, and most would say the same. So the owner **counts**:

- The key is squad, action, trigger, answer and winner. The value is a count, the sum of the margins, and the number of margins in four buckets: under 5, 5 to 20, 20 to 50, above 50 points.
- **Four answers:** *not looked* (with the gate's reason), *nothing eligible*, *lost* (to whom, and by how much), *won*.
- *As built, a fifth:* **withdrawn**. The comparison ran and its result was then not applied: his orders changed while it ran (`stale`), or the smoke it chose was not admitted. It is counted with the reason and is no offer.
- *As built:* when the search for places was skipped because what the soldier holds already beats the best a move could score (`dominated`), the answer is *lost* without a margin. When it did not run for another reason, the answer is *not looked* with that reason.
- The window is ten seconds. The first count after it ends writes the old one out. No timer is needed.
- **Margins are only compared within one action and one build.** Points for a run to cover and points for a voluntary move are different scales.

**What it cannot tell in stage 1.** *Nothing eligible* includes covers that scored zero or less (point 8 above). Counting those needs a counter inside the collectors, which are a hot path. I would leave that to tracing.

*Not looked* counts events, not soldiers. A man under heavy fire adds many. The table therefore never uses it as the base of a percentage.

**A gate with many conditions,** such as `can_stride`, returns one yes or no. The reason comes from a second function which is called only after a "no", only while recording, and once an occasion. `claude/alarm_strides` does this. The gate stays the only source of truth, and a test checks that the two agree.

### Started: who watches the body

The observer looks at a soldier about every 1.25 s. A start takes one to three. The travel loop of the task sleeps 0.1 s and is late under load, and the hop has its own handler. Neither alone sees the whole run.

**One watcher on each machine** (`bcombat_fnc_action_watch`). *As built:* it takes a move at the request, not at the first order, and its times count from the `OPEN` line. The wait between request and first order is then part of the time to the first step, which is what a soldier under fire lives through, and the `LEG` lines give the split.

- **One per-frame handler for all open moves.** It is added with the first and removes itself after the last.
- **Each frame and move:** position, distance to the start, distance to the goal, speed. No rays, no commands, no writes outside its own records.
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

**How the observer learns of a landing in time:** while recording, every line also raises a CBA event on its own machine. The observer measures in the frame of an `arrived` and again after 3 s. For soldiers on a Headless Client the server's observer hears nothing, and the column says *not recorded*.

**As built, for the run to cover:**

- `EFF` gives three plain values and the reader combines them: protected at landing, protected 3 s later (both `close_cover_probe` from the height his body has, against the threat point of the cover decision), and the seconds since his last round. *Effective, his own view* is protected at either moment or a round inside the window. The round is taken from `bcombat_fire_time`, which is the latest round of any weapon and not the first round of his rifle. A first-round time needs a site in `FiredMan` and belongs to stage 2.
- **Up to observer version 3 `BTF_ACTEFF` counted the soldier's own side,** a fault found and mended on 26 December 2026 (version 4). `tools/action_records.py` leaves the line out of logs from before, so their tables show no observed effect. Every "effective, observed" and "hidden from, of enemies who know" printed before that date is wrong, the examples in this record included.
- `BTF_ACTEFF` gives, at landing and 3 s later, two numbers: how many living enemies know of him (`knowsAbout` above 0), and how many of those see his torso (fewer than two of three torso bones hidden from the enemy's eye). *Effective, observed* is strict: no enemy who knows of him sees his torso at landing or 3 s later. The reader also prints the share of knowing enemies he is hidden from, because the strict figure is small in open fights.
- An arrival whose 3 s end after the fight has no `BTF_ACTEFF`. Its `EFF` is written by the flush with the seconds it had.

The windows are proposals. They stand in the table of actions and are printed in `DEF`, so a study that changes them says so in its log.

### Cost and switches

One variable on each machine, `bcombat_action_record`. It is not a CBA setting: it changes no play and players have no use for it. *As built,* nobody writes the variable directly: the CBA event `bcombat_actionRecord` with `[level, label]` sets it through `bcombat_fnc_action_set`, which first flushes what the old level left open. A benchmark raises the event on every machine (`CBA_fnc_globalEvent`) and raises `[0]` at its end.

| Level | Who sets it | What is written |
| --- | --- | --- |
| **0**, shipped | Default everywhere | Nothing. One comparison of a number at each site. No counts, no ids, no watcher, no variable on a soldier |
| **1**, benchmark | The teamfight observer, or the suite with `--action-records 1` | All lines but `OPT` |
| **2**, trace | By hand or `--action-records 2`, small scenes only | Also one `OPT` for each option of each decision |

The measured cost is under [what the checks returned](#what-the-checks-returned). The estimate made before building follows for comparison.

**Estimate for one 24 against 24 fight** at level 1. A present log of such a fight holds about 510 kB in some 2,700 lines (`ab1-6011643155d6`).

| Lines | Count | Size |
| --- | ---: | ---: |
| Runs to cover: 90 × (`OPEN`, 1.4 `LEG`, `CLOSE`, `EFF`, `BTF_ACTEFF`) | 490 | 70 kB |
| `WIN`: 6 squads × 15 windows | 90 | 45 kB |
| **Stage 1** | **about 580** | **about 115 kB** |
| Fire tasks, bursts, stance, looks: *a guess, 400 actions* | 1,600 | 230 kB |

Runs were counted. Bytes a line and everything about fire are estimates. If stance alone makes hundreds of lines, it gets counts only.

Level 2 is not for whole fights: 1,715 decisions in 32 small trials, with several options each, already gave thousands of lines. The [trace of blind holds](blind_hold_return.md#the-trace) has since run at level 2 over 52 fights of 24 against 24 without an error; it counts decisions and compares no builds.

**Hot paths.** Nothing is written per bullet, in `bullet_incoming` or in the suppression handler. The nearest site is a *not looked* count after `evasive_cover` was called: one map lookup and an addition. In `FiredMan` an open fire action takes its first round. That is one variable read, and only while recording.

**Builds without the records.** The observer asks whether `bcombat_fnc_action_set` exists. If not, it sets nothing and its `BTF_META` line ends in 0 where a recording build has the level. An A/B against an older base runs as before. The table shows *not recorded* for that build, never 0, and gives no difference. *Not built:* rows of *old counts* from the owner log for such a build. The analyser's existing `covReq`, `covMov` and `covArr` columns are those counts and stay where they are.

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

One Python module, `tools/action_records.py`, reads the lines and checks them. `teamfight_analysis.py` appends its tables to the fight report. The readers of the arms probe follow in stage 3. No reader has its own copy of field positions or windows: they come from `FLD` and `ACT`.

One table for each scene, action and trigger, with a column for each build. The proposal's sketch, with invented numbers, follows. A real table is under [what the checks returned](#what-the-checks-returned).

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
- A soldier who starts moving is a case of its own. The reader splits any table with `--split moving` (0.5 m/s at the choice), `--split stance` or `--split method` (the first order's). *Not built:* a split by bearing.
- **It refuses** a log where opened and closed differ, an id is opened or closed twice or closed without being opened, a stretch has no `END`, a line is cut, a field is not named, or the format versions of two builds differ. Each refusal names the log and the line.
- **Kinds of line it does not know** it leaves out, counts and names above the tables, if the log itself names their fields. Builds under development write such lines under the same format version (`HOLD`, `HTRY`, `PLACE`, `SPOT`, `TRIP` on the lines of work on blind holds and on moving from cover to cover). No action is counted from them, so the counts of the known kinds are what they would be without them. Until 25 December 2026 the reader took them for lines of an action and stopped with `KeyError: 'id'`: 516 of the 2,594 logs with records on the development machine, 264 with `HOLD` lines and 252 with `TRIP` lines, all from one checkout. All 516 read now, with opened equal to closed.
- *As built, the table also has:* *2 m nearer* as a step of its own, *holding* beside *arrived*, the times from the request to the first order, to 0.5 m and 2 m nearer, to arrival and to the hold, each with the share that got there, the hits a mission taken on open runs, the share of runs hit, and **the hits between request and hold for each run that held**.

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
| **1. Run to cover, end to end. Built** | Table, id, counts, watcher, backstop, `EFF`, hits. Every trigger of `task_move_to_cover` gets steps from the request on; offers for reactions only | New `lib/action.sqf`; `XEH_preInit.sqf`, `XEH_postInit.sqf` (event, `Killed`); `suppression.sqf`, `task.sqf`, `owner.sqf`, `unit.sqf`, `event_handlers.sqf`. `teamfight_observer.sqf` (switch, flush, netId in `ROSTER`, `BTF_ACTEFF`), `bench_teamfight_cal.sqf` (a scene without records). New `tools/action_records.py` and `tools/test_action_records.py`, `teamfight_analysis.py`, `run_tests.py` (`--action-records`) |
| **2. Fire and posture** | Fire tasks, return fire, bursts with an ending when they run out, first round, hold, stance, peek and lean | `suppression.sqf`, `task.sqf`, `event_handlers.sqf`, observer |
| **3. The rest, and the probes** | Offers of voluntary moves, strides, formation renewal, smoke, grenades. Arms probe reads the new lines | `initiative.sqf`, `voluntary.sqf`, `stride.sqf`, `maintenance.sqf`, `grenades.sqf`, `arms.sqf`, `read_arms.py`, `read_postures.py` |

*My estimate of size:* stage 1 is some 200 lines of SQF in the mod, 250 of tests, 250 of Python. *It came to 400 in the mod, 400 of tests in the game and 770 of Python with its tests.* If formation renewal is to be judged earlier, its part of stage 3 is small and can go first.

### Tests that the records are right

| Test | True result known beforehand | Expected |
| --- | --- | --- |
| `test_action_records`, soldiers in the VR world, one case each | 1 reaches cover and is hit on the way · 2 his cover is reserved between choice and dispatch · 3 gets a new order on the way · 4 is killed on the way · 5 hops, then walks · 6 has `PATH` locked · 7 has no cover near · 8 stands behind good cover · 10 arrives as a follower | 1 `arrived`, one hit, `EFF` protected · 2 `refused`, place reserved, no `LEG` · 3 `called off`, order replaced · 4 `dead` · 5 one id, two `LEG`s · 6 and 7 a count, no id · 8 `lost` to `stay` with the margin computed in the test · 10 `arrived`, `holding` |
| Times, in the same scene | The test logs the soldier's position every frame itself | First 0.5 m and 2 m agree within one frame |
| Conservation | Opened = closed. No `no reason given`. No watcher left when all are closed | Exact |
| Taken over | A voluntary walk becomes a reaction | One id, one `taken over` |
| Switch | Level 0, then level 2 | No line, no handler, no variable on any soldier. At level 2 one `OPT` for each option |
| `test_hc_action_records`, with `--hc` | A soldier runs on the Headless Client. Another changes machine on the way | Full chain from the client's machine number. `changed machine` once, and no second closing |
| Reader, offline (`tools/test_action_records.py`) | A small log written by hand with known counts, one broken log for each refusal, one log without records, two machines interleaved, a synthetic A/B run | Exact figures, a clear refusal, *not recorded* |

Stage 2 adds a soldier with an open line, one with a wall before his muzzle and one with an empty rifle. Stage 3 adds a leader for each reason why a stride is refused.

The search already skips places it knows to be reserved, so case 2 reserves the place between choice and dispatch.

*As built,* only the running state (`bcombat_action_seq`, `_opened`, `_closed`, `_moves`, `_effects`, `_pfh`, `_counts`) joins the list of running state in `initServer.sqf`. The level, the table and the field names do not, so a test that leaves the records switched on is reported as leaking a setting.

The suite can also run with the records on: `python3 tools/run_tests.py --hc -j auto --action-records 1` raises the level around every test. `python3 tools/action_records.py` on the saved log then checks conservation over every way a cover move ends in the whole suite and lists the endings without a reason.

### Showing that logging changes no behaviour

Fights differ from each other, so equality cannot be proven by fighting. Three separate checks:

1. **By reading.** The change adds calls whose results nobody uses. The records never call `random`, give an order, write a variable that a decision reads, or wait. A decision function returns what it returned before.
2. **By controlled cases.** The cover, launch and voluntary tests pass at level 0, 1 and 2.
3. **In fights, against the spread of the same build.** Ten pairs at each of the two frame rates in use, for each question:
   - Master against the branch at level 0, with `ab`. This is what players get.
   - Level 0 against level 1 on the branch. `ab` forces a setting on both builds alike, so this needs a second scene in `bench_teamfight_cal` with records off, as the minimal observer has.

   Look at survivors, ground, runs to cover from the old counts, and frame time. The difference should lie inside what a build shows against itself. *That shows no large effect. It does not show none.*

**Stop or revise if** level 1 costs more than 2% of frame rate in a 24 against 24 fight, if the log grows by more than half in stage 1, or if closings without a reason cannot be brought to zero. In the last case the task has an exit nobody knows of, and that is a finding of its own.

*As done:* the three checks were made with five pairs at one frame rate, not ten at two, and none of the three stop rules was met. The results are under [what the checks returned](#what-the-checks-returned).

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

## Stage 1 as built

Built on `claude/funnel_records` from `27917665`, in the commits `1b94a377` to `bc32f456` and this record. The sections above were corrected in place where the build differs. This section lists the differences once, then the checks.

### What stage 1 answers

From one fight run, for every scene and build, `python3 tools/action_records.py <run>` prints for each action and trigger:

- **the time from the request to 2 m nearer the cover**, with the share of runs that got that far
- **the time to the hold**, and to arrival where no hold followed
- **how the move ended and why**: arrived, refused, called off, replaced, dead, changed machine, open at end, each with its reasons
- **the hits taken between request and hold**, for each run that held, beside the hits on every open run

`--split moving` gives the same table apart for soldiers who were moving at the request and those who stood, which is what the next change to the body is judged by.

### Deviations from the proposal

| Proposal | Built | Why |
| --- | --- | --- |
| A call beside each decision-log line in `task_move_to_cover`, `cover_launch` and the hop | One hook at the end of `bcombat_fnc_owner_log` reads the cover activity's steps | The decision log already has every step with method and reason. `hop.sqf` is not edited and `task.sqf` gained five lines, so work on either merges cleanly. A new way through the task is covered when it writes its decision-log line, as it must anyway |
| The id travels in the task's arguments and the cover record | It waits on the soldier as pending, then is his open move | Same reason. No signature changed |
| Body times count from the first order | They count from the `OPEN` line | The wait before the first order is part of what the soldier lives through. `LEG` gives the split, and the reader prints request to first order as a row |
| `CLOSE` has seven fields | An eighth, hits while open | The assignment asks for the hits between request and hold |
| One `DEF` line with everything | `DEF`, then one `ACT` for each action and one `FLD` for each kind of line, each with its machine | One line would pass 960 bytes. Server and Headless Client share the captured stream, so a header line must say whose it is |
| The flush closes what is open | It also writes `END` with opened and closed | The reader can then tell a complete stretch from a log that was cut |
| Four answers to an offer | A fifth, *withdrawn*. *Dominated* searches count as lost without a margin, searches that did not run as *not looked* | These three cases exist in `evasive_cover` and fit none of the four |
| `EFF` as named pairs, first rifle round after landing | Three plain values. The round is the latest of any weapon, from `bcombat_fire_time` | A first-round time needs a site in `FiredMan`, which is stage 2 |
| Observer truth: bones an enemy who knows of him can see | Two counts at landing and 3 s later: enemies who know of him, and those who see his torso | The fewest hidden bones over all such enemies was almost always 0 in a fight, so it told nothing. The reader prints the strict figure and the share he is hidden from |
| The observer sets the variable | The event `bcombat_actionRecord` sets it through `action_set` on every machine | One way in, which flushes and writes the header. A Headless Client is reached without a remote call of the observer's own |
| `bcombat_action_` joins the running-state list of the suite | Only the counters, lists and the handler id do | A test that leaves the records on must be reported |
| Reader tests in `test_teamfight_tools.py` | Their own file, run as `python3 tools/test_action_records.py` | The reader is no part of the teamfight tools |
| Level 0 against level 1 by a second scene | Built as `bench_teamfight_cal/broken_ground_24v24_norecords_w`, since removed: `ab --action-records head` runs any scene with the records on one side only | As proposed |
| – | `run_tests.py --action-records N` raises the level around every test of the suite | It turns the whole suite into a check of the backstop: any ending without a reason in any test shows in the saved log |
| Rows of old counts for a build without records | Not built | The analyser's `covReq`, `covArr`, `covHold` and `covAband` are those counts. The reader names them in one line under the scene |
| A split by bearing | Not built | Speed, stance and method are there. The bearing is in every `OPEN` for a reader that wants it |
| Ten pairs at each of two frame rates | Five pairs at one | Enough for the stop rules. See the limits below |

Also changed, and not in the proposal:

- `tools/test_harness/shard_plan.json` was written anew by `shard-plan --write` for the two new tests. **This moved most tests to other missions**, not only the two.
- `BTF_observerVersion` is 3, so new fight runs do not pool with older ones. The `ROSTER` entries end in the `netId` and `BTF_META` ends in the level. Fields were appended only.
- No changelog or README entry: nothing a player or mission maker meets has changed.

### What the checks returned

Revision tested: the mod and harness of `e1c975be`. What came after it is the cost lines in `test_action_records` (run 6 times alone, and in the trace-level run), a header line of the reader's split tables, and documentation.

**Build and self-test.** `hemtt check`: no warning. `hemtt build --no-bin`: built. `python3 tools/run_tests.py self-test`: passed. `tools/test_action_records.py`: 6 of 6. `tools/test_teamfight_tools.py`: 12 passed, 1 skipped. `tools/test_analyze_benchmarks.py`: 63 of 63.

**The suite with a Headless Client,** `python3 tools/run_tests.py --hc -j auto`:

| Run | Passed | Failed | Script errors | `test_hc_locality` |
| --- | ---: | ---: | ---: | --- |
| Records off (level 0) | 103 | 1 | 0 | passed |
| Records on, `--action-records 1` | 104 | 0 | 0 | passed |
| Trace (level 2), the 36 tests of cover, launch, hop, voluntary moves and initiative | 36 | 0 | 0 | not in the selection |

The one failure is `test_c3_hop_guards`, case G8: the planned hop was refused with `no room to blend`. Repeated alone it passed 5 of 6 and failed once in the same way with the same numbers. The run histories of another worktree hold the same failure with the same numbers at two revisions that do not have this change. So it is an unsteady fixture of that test and not an effect of the records. The main checkout's history has it passing 5 of 5.

`test_action_records` and `test_hc_action_records` passed 6 of 6 alone, after the last change to the first.

**The premises to verify:**

- *Lines of the two machines do not cut into each other.* In every log with a Headless Client the lines of both came whole. The reader refuses a cut line, and refused none.
- *`clientOwner` is distinct.* 2 on the server and 4 on the client, in every run.
- *Every way out of the cover task gives a reason.* The suite with the records on opened 317 moves in 104 tests and closed 317. **None closed with `no reason given`.** The endings: arrived 149 (holding 115, nothing to return to 34), refused 88, called off 70 with 15 different reasons, replaced 2, dead 4, changed machine 4. None was open at the end. In the 13 recorded 24 against 24 fights the count was also zero.
- *Cost of a switched-off site and of the watcher.* Measured inside `test_action_records` on six servers: a site at level 0 costs 0.3 to 0.6 µs. The watcher took 84 to 130 µs a frame over 15 open moves, about 7 µs for each open move.

**Cost in a 24 against 24 fight** (`ab1-da913d4c2d7c`: `master` against the branch, the recorded scene and its mirror without records, five missions each; `ab1-1b265939d21c`: the branch twice, eight missions). Server at an idle cap of 60:

| | Frames a second | 95th frame, ms | 99th frame, ms |
| --- | ---: | ---: | ---: |
| Branch, records on | 61.24 | 27.0 | 35.6 |
| Branch, records off | 61.48 | 26.0 | 34.0 |
| `master`, the first scene | 61.26 | 29.0 | 35.6 |
| `master`, the second scene | 61.36 | 28.0 | 35.6 |

- The two `master` rows are the same build in the same fight, so their difference is the spread. Records on against off is 0.4% of frame rate, and the spread alone is 0.2%. **No cost in frame time could be measured,** and the cap hides a small one. The stop rule was 2%.
- By the script times above: a fight has 2 to 4 moves open at a time and 22 at most, so the watcher takes some 25 µs of a 16 ms frame, and 150 µs at the peak.
- **Log:** 289 to 587 `[BC_ACT]` lines a fight, 36 to 77 kB, which is 5 to 10% of a log of 640 to 780 kB, and 2 to 5 kB of `[BTF_ACTEFF]`. The estimate was 115 kB. The longest line had 585 bytes. The stop rule was half the log.
- *Not measured:* the time one `diag_log` line takes. A fight writes about four a second.

**Behaviour, records off against `master`** (same run, five missions each, means with the range over missions):

| | Attackers alive | Defenders alive | Ground gained, m | Cover requests |
| --- | --- | --- | --- | --- |
| `master`, the first scene | 0.89 (0.75 to 0.96) | 0.16 | 73.9 (50 to 100) | 92.6 (71 to 107) |
| `master`, the second scene | 0.78 (0.58 to 0.88) | 0.11 | 61.5 (46 to 82) | 90.2 (77 to 107) |
| Branch, records off | 0.76 (0.67 to 0.88) | 0.11 | 66.4 (57 to 77) | 83.6 (71 to 102) |
| Branch, records on | 0.81 (0.71 to 0.92) | 0.16 | 74.5 (47 to 104) | 86.0 (56 to 118) |

Every branch figure lies inside what `master` shows against itself. *That shows no large effect. With five missions it cannot show a small one.* The argument that there is none is by reading: the sites call functions whose results nobody uses, and no function of the module gives a command, rolls a die, waits or writes a variable that a decision reads. The suite passing at both levels supports it for the controlled cases.

**The reader on a real run** (`ab1-1b265939d21c`, the branch against itself, two missions a cell; the west scene, run to cover under incoming fire, shortened):

```text
cover run · incoming fire                                           base                    head   paired difference, head − base
missions recorded                                                 2 of 2                  2 of 2
not looked (events)                                                816.5                   607.5   -209.00 [-405.00, -13.00] over 2
nothing eligible                                                   304.0                   196.0   -108.00 [-172.00, -44.00] over 2
offered                                                            369.0                   320.0   -49.00 [-58.00, -40.00] over 2
chosen                                                       103.5  28 %              80.5  25 %   -23.00 [-35.00, -11.00] over 2
admitted (an order went out)                                 103.0 100 %              80.0  99 %   -23.00 [-35.00, -11.00] over 2
started (0.5 m nearer)                                        93.0  90 %              72.0  90 %   -21.00 [-34.00, -8.00] over 2
2 m nearer                                                    80.0  78 %              61.0  76 %   -19.00 [-30.00, -8.00] over 2
arrived                                                       80.0  78 %              65.5  82 %   -14.50 [-17.00, -12.00] over 2
of these, holding                                             77.0  96 %              64.0  98 %   -13.00 [-16.00, -10.00] over 2
effective, his own view, of those judged                    76.0 of 80.0            59.5 of 65.5   -16.50 [-18.00, -15.00] over 2
effective, observed, of those seen                           0.5 of 79.0             0.0 of 65.0   -0.50 [-1.00, +0.00] over 2
request to first order, median s                                    0.02                    0.02   -0.00 [-0.00, -0.00] over 2
request to 0.5 m nearer, median s                  1.71 (90 % got there)   1.75 (90 % got there)   +0.04 [-0.25, +0.33] over 2
request to 2 m nearer, median s                    2.18 (78 % got there)   2.10 (76 % got there)   -0.08 [-0.27, +0.11] over 2
request to arrival, median s                       4.48 (78 % got there)   4.90 (82 % got there)   +0.42 [+0.08, +0.76] over 2
request to the hold, median s                      4.54 (75 % got there)   4.87 (80 % got there)   +0.33 [-0.09, +0.75] over 2
under 0.5 m/s before the first step, median s                       1.34                    1.40   +0.06 [-0.27, +0.39] over 2
0.5 m nearer within 1 s, of all admitted                            19 %                    16 %
0.5 m nearer within 2 s, of all admitted                            56 %                    57 %
at landing, hidden from, of enemies who know                        25 %                    25 %   +0.00 [-0.00, +0.01] over 2
hits while the action was open, a mission                          34.50                   35.00   +0.50 [-2.00, +3.00] over 2
runs hit at least once                                       16.00  15 %             20.00  25 %
hits between request and hold, a held run                          0.208                   0.250
base, ended (a mission): arrived 80.0, called off 11.5, refused 0.5, dead 8.5, open at end 3.0
base, called off: timed out 6.5, order replaced 4.0, move order dropped 1.0
base, refused: order under attack 0.5
base, arrived: holding 77.0, nothing to return to 3.0
base, not looked: running 385.5, throttled 365.5, protected cache 54.0, locked 6.5, press cache 3.5, 1 more
base, lost to: stay 236.0, press 29.0, continue 0.5 (margins under 5 / 5 to 20 / 20 to 50 / above: 25 / 87 / 37 / 9)
```

The run printed the same table for the east scene and for *cover run · hit*, *halt cover* and *voluntary move*. On `ab1-da913d4c2d7c` it printed *not recorded* in every row of `master`, and the old counts in one line.

### What the first tables say

These are observations for whoever uses the records next. None was acted on.

- **Both columns above are the same build,** and with two missions a cell they differ by 23 chosen runs a fight. A comparison of two builds needs many more pairs than two.
- **A soldier under fire stands 1.3 to 1.5 s before his first step** (medians of the four cells), comes 0.5 m nearer after 1.7 s and 2 m nearer after 2.0 to 2.2 s, and holds after 4.5 to 5.4 s. One in five or six is 0.5 m nearer within a second. Those who were already moving at the request took 2.1 to 2.6 s to the first 2 m, those who stood 2.0 to 2.1 s.
- **About one run in five is hit on the way,** and a run that reaches its hold took 0.2 to 0.3 hits.
- **Runs after a hit fare worse:** of 4 to 5 chosen a fight, between a third and two thirds arrive, and up to 2.5 end in his death.
- ***Effective, observed* is near zero as defined.** At landing a soldier is hidden from a fifth to a quarter of the enemies who know of him, and almost never from all. His own view says effective for nine of ten or more, because a round fired within 3 s counts. Neither row separates good covers from poor ones as it stands. The values are in the lines, so a reader can try another rule without a new run.
- **Up to three runs a fight were still open when the fight ended.** `open at end` is a result of its own and not an arrival.

### Limits

- **Offers are recorded for reactions only.** Halt cover, contact cover and voluntary moves have every step from the request on, and no row above *chosen*. Their comparisons are stage 3.
- **A soldier on a Headless Client has no `BTF_ACTEFF`,** and `EFF` and `CLOSE` are in that client's part of the stream. The reader handles it. The fight scenes run without a client, so this was exercised only by `test_hc_action_records`.
- **A move is recorded from its request or not at all.** Raising the level in the middle of a move leaves that move out.
- **`not looked` counts events,** not soldiers, as proposed. It is never the base of a percentage.
- **Times are mission time** and gain at most 0.1 s a frame. Below ten frames a second they are too short.
- *Not confirmed:* what `diag_log` costs a line, and how the records behave with more than one Headless Client. `clientOwner` was seen as 2 and 4 only.

## Results and handoff

**State.** Stage 1 is built, tested on all three tiers and pushed as `claude/funnel_records`. It is not merged. With the records off the mod writes nothing and each site costs one comparison. Stages 2 and 3 are as proposed above and not started.

**For the tasks that follow in this assignment:**

- *Comparing a dev feature on against off in one command.* The reader already takes the two builds of an `ab` run as its columns and pairs them by mission, so two settings of one build need only arrive as `base` and `head` in the run's rows. Records are switched by an event and a mission variable, not by a CBA setting, so `--force-setting` cannot switch them: the scene does (`["records", false]`), or `--action-records` for the suite. A switch that sets a feature for one side only could set the records for one side the same way, which would replace the second scene.
- *A preset for the standard panel.* The recorded scenes are the full-observer fight scenes. `broken_ground_24v24_norecords_w` is a measuring scene and does not belong in a behaviour panel. A preset should give at least ten pairs: two showed a difference of 23 runs between a build and itself.
- *A release guard.* The level is a plain variable that is 0 at load and that nothing in the mod raises. A guard can assert that, and that no dev feature is on. `[BC_ACT]` in a log of a shipped game would be the sign of a fault.
- *The run queue.* Nothing here touches it. Record runs are ordinary `ab` runs and cost the same servers. The suite with `--action-records 1` took the same 15 server processes as without.
- *The next change to the body* (a moving soldier's start toward cover) registers nothing: its `moving` line in the decision log, with a new method word, becomes a `LEG`, and `--split moving` and `--split method` separate its runs. If it adds a step before the first order, the time from request to first order shows it.
- *The decision log's missing arrival* (question 6 below) is still missing there. The records have it as `arrived`, `newer order holds him`. It did not occur in the suite or the fights read here.

**Cost of the runs for this stage:** 11 runs through the queue, 82 server processes, 3.5 process hours. Two of them, four processes and a few minutes, were discarded: the first runs of the two new tests failed on faults of their own fixtures.

**Next action** — The coordinator reviews `claude/funnel_records` for `master`. After that, stage 2 (fire and posture) or the offers of voluntary moves from stage 3, whichever the next prototype needs first.
