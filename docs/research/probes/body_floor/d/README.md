# D • Starting toward a point

[Brief](../../../body_floor.md) · [Probe](probe.sqf) · [Author cells](cells.tsv) · [Shared launcher](../README.md)

## What the first metres cost

**From rest, the biggest differences came when the point was behind or to the right.** The soldier can start a sideways or backward run and brake without a scripted turn. The ordinary 5 m hop already steps sideways or backward. The forward launch toward a distant point also delivers a turn, and the body can fall back into idle before the stride. This makes the two departures different actions. None of these men were already running, blocked, wounded or under fire.

The rows show time to **get closer** to the point on the server capped at 60 fps. Upper line 0.5 m, lower line 2 m. Median [min–max] in mission seconds, 20/20 valid per entry. Floor means a directly requested directional rifle run, including its natural blend from the ready stance. Arma uses plain `doMove`. bCombat uses the shipped launch for the first 8 m toward the same 14 m point. Gaps subtract the floor median from the launch median before rounding. These are differences between samples. The [cells](cells.tsv) also give displacement, both machine roles and caps, both `moveTo` conditions, the 5 m hop, loaded `doMove` and controls.

| Action | Floor (s) | Arma (s) | bCombat (s) | Gap (s) | Driven stride | Limitation |
| --- | --- | --- | --- | --- | --- | --- |
| Upright 0° | 0.50 [0.32–0.63]<br>0.90 [0.72–1.03] | 0.55 [0.27–1.59]<br>0.94 [0.67–1.99] | 1.01 [0.71–1.17]<br>1.40 [1.28–1.57] | +0.51<br>+0.50 | Stand, forward | Different gaits |
| Upright 90° | 0.55 [0.43–0.64]<br>1.08 [0.89–1.22] | 1.06 [0.71–1.35]<br>1.70 [1.22–1.95] | 2.20 [2.11–2.33]<br>2.60 [2.51–2.71] | +1.65<br>+1.52 | Stand, right | Different gaits |
| Upright 180° | 0.59 [0.42–0.74]<br>1.18 [0.96–1.35] | 2.19 [1.48–2.33]<br>3.15 [2.49–3.33] | 2.40 [2.29–2.50]<br>2.81 [2.69–2.90] | +1.82<br>+1.62 | Stand, back | Different gaits |
| Crouched 0° | 0.57 [0.47–0.68]<br>1.00 [0.87–1.24] | 0.60 [0.43–2.03]<br>1.07 [0.89–2.29] | 0.57 [0.42–0.78]<br>1.08 [0.95–1.28] | 0.00<br>+0.08 | Kneel, forward | Needs braking space |
| Crouched 90° | 0.59 [0.43–0.75]<br>1.04 [0.95–1.19] | 1.58 [0.85–2.09]<br>2.00 [1.45–2.37] | 1.85 [1.64–1.98]<br>2.25 [2.04–2.38] | +1.26<br>+1.21 | Kneel, right | Does not turn |
| Crouched 180° | 0.59 [0.40–0.77]<br>1.18 [0.96–1.36] | 2.26 [1.72–2.52]<br>3.12 [2.33–3.38] | 1.88 [1.69–2.20]<br>2.28 [2.08–2.60] | +1.29<br>+1.09 | Kneel, back | Does not turn |
| Prone 0° | 1.46 [1.32–1.54]<br>1.86 [1.72–1.95] | 1.53 [0.69–2.22]<br>2.35 [2.09–2.63] | 1.45 [1.32–1.61]<br>1.85 [1.72–2.01] | -0.01<br>-0.01 | Kneel, forward | Must rise |
| Prone 90° | 1.45 [1.34–1.58]<br>1.85 [1.74–1.98] | 2.17 [2.01–2.37]<br>2.51 [2.35–2.64] | 1.90 [1.77–2.04]<br>2.30 [2.17–2.44] | +0.45<br>+0.45 | Kneel, right | Rise, no turn |
| Prone 180° | 1.45 [1.35–1.62]<br>1.85 [1.76–2.03] | 2.43 [2.09–2.65]<br>3.36 [2.88–3.53] | 2.24 [1.93–2.69]<br>2.64 [2.33–3.09] | +0.80<br>+0.79 | Kneel, back | Rise, no turn |

## What the controls showed

- All 720 plain `doMove` requests showed MOVE at issue, then a matching point. All gained 2 m. At 0.5 m displacement **324/720** still lacked 0.5 m gain and at 2 m displacement **187/720** lacked 2 m gain. For direct strides the corresponding counts were 15 and zero out of 720. Counting a turn, a matching plan or even movement in an arbitrary direction would answer a different question.
- In plain Arma `moveTo` set the expected point immediately on 720/720 free soldiers. **0/720** moved 0.5 m within the window. With `doStop` already in force, the reader verified STOP at issue and the same immediate plan. **720/720** gained 2 m. The order state is material. The STOP was a fixture condition. Mission STOP orders remain binding. See also [movement semantics](../../../movement_semantics.md).
- The no-order controls reached neither threshold (0/160). All 160 duplicates of upright forward `doMove` reached both. The maximum absolute difference in median gain times against their matching 20 originals was 0.042 s across both endpoints and eight missions.
- Of the starts at 90° and 180°, 480/480 forward launches showed an `aidl` state before the first requested stride, against 0/480 short hops and 0/480 direct starts. 480/480 launches faced within 5° of the point's original bearing during the window, against 0/480 for each alternative. At 5 m, the crouched right hop reached 2 m gain in 1.05 [0.87–1.21] s at server cap 60, 20/20. The same ready pose launching forward toward the right took 2.25 [2.04–2.38] s, 20/20. The soldier can gain ground while facing across the route. An idle state in a sampled trace establishes sequence only. The smallest check of its causal cost is the same forward turn with and without permitting an idle state during it.

## Starting and stopping

The **direct** comparison was a single request and a spare cycle, each at normal speed. The new soldier had MOVE enabled, no other order, open ground and an already equipped rifle. These are test permissions only. The direct arm used no heading writes after issue. For the two largest launch gaps in the table, the upright right and rear starts, the exact stride suffixes were `Dr` and `Db`. The upright stop was `AmovPercMstpSrasWrflDnon`.

```sqf
// Df, Dr or Db for a point ahead, on the right or behind.
// For a prone start use Pknl and let the engine blend him up.
private _body = ["Perc","Pknl"] select (_source != "STAND");
private _dir = ["Df","Dr","Db"] select (_angle / 90);
private _run = "Amov" + _body + "MrunSrasWrfl" + _dir;
private _stop = "Amov" + _body + "MstpSrasWrflDnon";
_u disableAI "MOVE";
_u playMoveNow _run;
_u playMove _run;
// Once on the first frame with 2 m gain or after 3.7 s
_u playMoveNow _stop;
// Once after 0.35 s with speed below 0.25 m/s, or after 0.75 s
_u enableAI "MOVE";
```

A clean local stop required an observed brake and release, at least 0.35 s further observation, drift from release at most 0.25 m, final speed at most 0.25 m/s, MOVE, TARGET and AUTOTARGET on, original speed cap, empty command and for hops an arrived result. The soldier entered the requested stride and stopped cleanly **720/720**. From the brake request to the final sample, travel was 0.65 [0.56–1.64] m across those 720. Drift after release stayed under 0.034 m. A stop needs room before an obstacle.

Both the short hop and launch entered their requested stride, gained 2 m, reported arrival and restored the sampled flags and speed cap in 720/720 each. Clean local stops were 720/720 for the short hop and 685/720 for the launch. All 35 remaining launches had less than 0.35 s left to observe after release. Extend observation by 1 s to settle these cases. The final logged horizontal positions were up to about 0.73 m from the intended leg endpoints despite arrival. Positions printed at metre coordinates in the thousands have about centimetre precision.

The **loaded** probe ran `[_u,_goal] call bcombat_fnc_hop_launch_probe` for 14 m or `[_u,_goal] call bcombat_fnc_hop_probe` for 5 m. Both used `[_u,_plan] call bcombat_fnc_hop_start` with no callbacks. The launch finished at its own endpoint. The probe did not issue the follow-on walk. From [the code](../../../../../addons/main/lib/hop.sqf), 12 m is the normal hop limit. The launch turns into a forward run. At 5 m the short hop can choose right or back instead. Both brake and restore AI inside the hop. The reader checks reported result, actual stride, restoration and travel separately.

## Frequency and limits

The close-contact report (`claude/close_contact` at `ccc4b50`, `docs/research/close_contact.md`, “The still second of a run”) counted **1,748/4,481** first orders by `doMove` for “no room to blend” and **1,558/4,481** direct hops at 80 m. It gives no joint distribution of angle, stance, leg length or usable braking space. The ranking below is a sensitivity check on those historical counts. It cannot establish actual savings.

1. Loaded `doMove`, applied to the blend refusals only, gives a mean conditional gap of 0.886–0.925 s and a weighted gap of **0.346–0.361 s per cover run**.
2. Counting all direct hops as launches gives 0.772–0.864 s conditional and **0.268–0.301 s per run**. Counting them all as 5 m shifts gives 0.132–0.184 s conditional and **0.046–0.064 s per run**.

For each cap and owner, take the signed difference of loaded and direct medians for **2 m gain**, average equally over nine stance and bearing combinations, then multiply by the historical share. The intervals span the four resulting estimates. The launch and short-hop cases use the same direct-hop count and are alternatives. Do not add them. The `doMove` comparison models an order from rest, with no actual blend refusal. A launch toward a 14 m goal also delivers a turn when needed. The direct arm omitted it.

- How many actual fallback orders could start this way is unconfirmed. The smallest check is to retain the initial velocity, stance, angle, intended length and clear distance of each refused launch in one close-contact repeat. Reproduce the common refusal on a moving body with the same approach speed and measure its sweep and stop.
- These trials leave arrival, safety and reaction under fire open. The next delivery check is a lateral lane ending at a wall with room for the measured slide. Include an old route and replace it while braking to check hand-back.
- No human observer, transfer or remote animation audit. Check the same two off-axis starts with a nearby viewing client before inferring player appearance or turning. The fastest start available to a player remains unconfirmed.

## Replay

Follow the [shared setup](../README.md), including the [testing skill](../../../../../.agents/skills/bcombat-testing/SKILL.md), then run from the worktree root.

```sh
python3 docs/research/probes/body_floor/d/run.py
```

The script runs eight queued fresh missions sequentially, plain Arma 3 2.22.154089 Stable Linux x64 first, then CBA 3.20.0.261124 with bCombat `58724f7` and shipped settings. It writes logs and a separate `cells.tsv` under `.hemttout/test/body-d/`. Add `--read` for a recount only. File names encode loaded (1), HC (1) and requested cap. Harness success and the local probe are separate checks. These missions make no regression suite or locality transfer claim.

All eight missions passed their probe checks. No harness script diagnostics. The usual Linux content notice and unrelated looped-animation warnings appeared at startup. Zero fixture exclusions across 5,360 attempts including controls. Missing times were confined to the no-order controls and bare `moveTo`.

| Requested cap | Arm | Server alone | Server with HC | HC |
| --- | --- | --- | --- | --- |
| 60 | Plain | 62.07 | 62.09 | 62.11 |
| 30 | Plain | 30.16 | 30.11 | 30.13 |
| 60 | Loaded | 62.05 | 62.07 | 61.93 |
| 30 | Loaded | 30.13 | 30.12 | 30.11 |

These are achieved frames per real second for the probe, or from dispatch through return on the server with HC.

**Fixture.** No contact, no cover, no waypoints. Local solo west riflemen on clear VR ground in five waves of 152 plain or 116 loaded, four of each cell per wave. Columns 50 m apart from x 2000 through 2750. Rows every 50 m from y 2000, moving the origin north 600 m per wave. Each wave rotates the case list by seven more lanes. Samples share the mission and issue frame, so ranges include simulation phasing and cannot establish population uncertainty. The server-only probe saw no players. HC runs placed the headless slot at (1000,1000), over 1.4 km away. The default degradation distance stayed at 1250 m. Loaded runs invoked the real executor explicitly. They did not wait for cover selection.

**Setup and validation.** In calibration, weak stance and one early `switchMove` allowed idle and rise animations to replace the requested starts. Discarded both pilot missions. A second plain pilot verified the revised setup before the panel. Set the stance during preparation, disable MOVE, face north and switch to the raised rifle stop. After 0.28 s lift the stance and MOVE locks, check the established stance and refresh the raised stop in the command frame. This last setup write removes idle variation before **every** arm. It is outside the measured action. The reader rejects incorrect pre- or post-refresh stance, wrong ready state, facing over 1° off, speed at least 0.1 m/s, wrong command or stance lock, unexpected mod initialization, death or lost locality.

**Reading the log.** A `BODY_FLOOR ["walk",…]` array holds wave/lane/condition, setup and immediate command readback, goal, common mark, candidate stride, samples, final checks. The adjacent `states` row gives the first eight state changes at most. Mark in one unscheduled block after any dry plan and immediately before issue. Sample once per local EachFrame for 5.5 s. The common clock uses horizontal distance from start. Closer means initial goal range minus current goal range. Neither clock counts a heading change alone. A missing crossing stays −1 in the log and gives blank seconds if the cell has no crossing. Valid counts are recorded crossings after setup checks. An unmoved soldier counts against attempts. The reader prints separate setup exclusions and stop checks. Frame caps do not force every soldier to update at that rate.
