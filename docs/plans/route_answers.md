# Wait for the route that was asked for

No roadmap item. It comes from the frame-rate audit on `claude/clock_margins` (finding 2) and belongs to [steady travel](steady_travel.md) · In progress, 24 December 2026 · Base `00bf89f` · Work `claude/sweep_and_routes`

## Decision and scope

A soldier under fire whose way to cover is blocked asks a hidden planner for a route and waits up to 0.4 s for it. The answer takes a number of frames: 2 as a rule, 12 at the 90th percentile and 20 at the most in dense ground, whatever the frame rate. bCombat counts in seconds instead. It asks again after 0.15 s and deletes the planner after 0.15 s and five frames. So an answer can come to a request that has been replaced, or never come because its planner is gone. The soldier has then stood for 0.4 s and falls back to the engine's `doMove`, which under fire often stops in the open.

**Outcome that justifies the change:** fewer walks without an answer in dense ground at 30 and 60 and in any ground at 20 to 25, without a soldier standing longer for it and without more hidden planners about.

**Unchanged:** the wait of 0.4 s, who asks and when, the shortening of a route, the fallback, the kind of planner.

## Evidence before implementation

- **Measured** on `67a037c`, 120 walks each (audit on `claude/clock_margins`, "Route answers"). Walks without an answer in 0.4 s: dense ground 34 at 20 fps, 27 at 25, 23 at 30, 15 at 60. Open ground 27 at 20, 15 at 25, none from 30 up. The lines concerned are the same on `00bf89f`.
- **Read in code and history: the short life is deliberate.** `calculatePath` plans on a hidden civilian. One without an answer used to stay 8 to 25 frames and could set off a mission's presence trigger, so he was given 0.15 s and five frames ([steady travel](steady_travel.md#after-the-first-playtest)). A longer life gives some of that back. While he plans he stands on the soldier's own spot, so **Anybody** is already true there, and only a **Civilian present** trigger over a firefight is concerned.
- **Read in code: asking again costs planners too.** Within one wait of 0.4 s master creates up to three, one after another.
- **Measured here: many first requests are lost for another reason.** Under fire the task asks from a scheduled script. Master creates the planner, sets three variables and then adds the handler that receives the answer. The scheduler can stop the script in between for longer than the two frames an answer takes, and the answer then finds no handler. With ten busy scripts beside it master loses 30 to 37 of 40 requests (four runs). A request from unscheduled code never lost one, 0 of 576 beside up to 60 busy scripts, on the server and on a Headless Client.
- **Open:** how long planners stand about in all, on either build. Measured here.

## Proposed change

1. **A request is replaced only when its planner is gone.** While he lives, the same question returns the same request.
2. **The planner lives for 20 frames and at least 0.15 s.** The seconds keep the life on fast machines, where 20 frames are 20 ms.
3. **A soldier has one planner at a time.** A question about another place deletes the old planner, whose answer nobody would read.
4. **The planner and his handler come about in one unscheduled go.** Added after the first walks, in which a crowd on a Headless Client did worse than master: 4 walks of 120 without an answer against none. Master asks again after 0.15 s and so often makes up for the lost answer. The scan of the ground before it stays scheduled, so no frame gets longer.

| Situation | Expected result | Reason |
| --- | --- | --- |
| Clear lane | No planner, answer at once | Unchanged |
| Answer after 3 frames | The same route at the same moment as before | Neither limit is reached |
| The scheduler stops the asking script for 10 frames | The answer arrives all the same | 4 |
| Answer after 0.2 s at 20 fps | It reaches the request being polled | 1 |
| Answer after 12 frames at 30 or 60 fps | It reaches the request being polled | 2 |
| No answer at all | The soldier gives up after 0.4 s as before. The planner goes after 20 frames | 2 |
| The spot changes, or the soldier has moved more than 1 m | A new request at once, the old planner deleted | 3 |
| Cover cleanup, locality loss | The record goes as before, the planner at the end of his life | Unchanged |

No new command, claim or setting. `bcombat_route` gets one more entry, `planner`.

**Rejected or left open.**

- *A longer wait than 0.4 s.* Only if the counts say the gain needs it, and then as a question first.
- *Two planners in parallel, the first answer wins.* The same run gives the same frame count each time, so a second planner that starts later cannot win.
- *Only the first change.* It removes the loss at 20 and 25 in the open, and nothing in dense ground at 30 and 60, where the planner is deleted too early.

**With `claude/route_planner_agent`** (held for a playtest). That branch replaces the `calculatePath` line by `createAgent` and `setDestination` and keeps the deletion line below it. This change edits the test for reuse above and the deletion line below. The merge keeps that branch's creation and this branch's `planner` entry, reuse test and deletion. That branch adds the handler before it sends the planner off, so change 4 falls away there. Its planner is no civilian, so the price above falls away with it.

## Implementation and verification

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| Change | `bcombat_fnc_route_request` in `route.sqf` | Tier 1 |
| Test | `test_steady_travel`: a row of 25 walls, for which the engine always plans 11 frames | Fails on `00bf89f` at 30 fps every time, passes here |
| Test | `test_steady_travel`: 40 questions from a scheduled script beside ten busy ones | Fails on `00bf89f` every time, passes here |
| Existing case | `test_steady_travel`: a planner without an answer goes within 22 frames or 0.2 s | Passes |
| Walks | Open, crowd and dense scenes, both builds at the same moment, 20, 30 and 60 fps and a Headless Client | Below |
| The other planner | The same dense scene with `VirtualMan_F` from `claude/route_planner_agent` at `a2c5ee9`, with and without the change | Measured only |
| Fight | `bench_teamfight`, village and broken ground 24 against 24, with a same-build control in the same launch | Below |
| All three tiers | | Clean, or only failures known on master |

**Written before the runs.**

1. **Walks.** *Success:* in dense ground at 30 and 60 at most half of master's walks without an answer, and in the open at 20 at most 3 of 120. *Failure:* any scene with more walks without an answer than master, a median time to the answer longer by more than a frame, or more than 1.5 times master's planner-seconds a walk in dense ground at 30 or 60.
2. **Fight.** Set on 24 December after the count below and before the comparison.
   - *Scene.* Not `travel_ambush`: eight against eight loses no answer on master, 0 of 45 before the first step. Village and broken ground, 24 against 24, where master loses 17 of 76.
   - *Runs.* Four missions a scene, at 30 and at 60. Four arms in one launch: the change (`7c59f46`), its base (`00bf89f`), and the base twice more as the control.
   - *Success:* of the walks that wait for a planner before the first step, the share that waits 0.15 s or longer is at both caps lower than in each of the three master arms, and at most half of their pooled share. In the ambush no master walk waited that long. Of the first questions at most 2 in 100 are never answered.
   - *Harm:* arrivals and holds for each cover request, or survivors, lie below all three master arms by more than those differ among themselves.
   - *Not a criterion:* ground gained and standing share, which this many missions cannot tell apart.

## Results and handoff

**Walks without an answer in 0.4 s, of 120.** The dense scene gave every build the same runs. Master and the branch ran at the same moment, and so did the two single changes. A second figure is an earlier run.

| Scene | Machine | Master | Planner's life alone | Handler alone | Both |
| --- | --- | --- | --- | --- | --- |
| Open | 20 fps | 26, 28 | 0, 0 | 20 | **0** |
| Crowd, eight at once | 20 fps | 28, 22 | 18, 17 | 12 | **0** |
| Dense | 20 fps | 35, 36 | 15, 15 | 36 | **15** |
| Dense | 30 fps | 23, 23 | 14, 12 | 23 | **10** |
| Crowd | 60 fps | 0, 0 | 2, 0 | 0 | **0** |
| Dense | 60 fps | 15, 15 | 1, 1 | 15 | **1** |
| Crowd | Headless Client, 50 fps | 0, 0 | 2, 4 | 0 | **0** |
| Dense | Headless Client, 50 fps | 15, 15 | 2, 1 | 15 | **2** |

Open at 30, 60 and on the client and the crowd at 30 lose none on any build.

- **The planner's life (changes 1 to 3)** wins the dense ground everywhere and the open at 20.
- **The handler in one go (change 4)** wins the crowd: first requests that nobody ever answered go from 16 of 120 to none on the client. Alone it leaves the dense ground as it is.
- **Do not take the planner's life alone.** Asking again is what rescues a lost answer on master. Without the handler fix a longer life takes that rescue away, and crowds do worse than on master at 60 and on the client.

**Against the criterion.** *Success:* dense at 30 is 10 against 23 and at 60 1 against 15, both at most half. Open at 20 is 0. *Failure, none of the three:* no scene has more walks without an answer than master, no median wait is longer, and planner time a walk in dense ground is 110 ms against 90 at 30 and 56 against 66 at 60, below 1.5 times.

**Open in dense ground.** At 30, ten of the walks need more than 0.4 s or never get an answer. At 60, 11 of the 14 answers gained say that there is no usable way. The soldier then falls back at once and not after 0.4 s, but gains no route. A longer wait than 0.4 s was not tried. The numbers give no reason to ask for one.

**The other planner.** The same scene with `VirtualMan_F` from `claude/route_planner_agent` brought onto `00bf89f`, without and with changes 1 to 3. Measured only, nothing merged.

| Scene | Machine | No answer | Planner ms a walk |
| --- | --- | --- | --- |
| Open | 20 fps | 14 → 0 | 105 → 69 |
| Crowd | 20 fps | 7 → 0 | 104 → 66 |
| Dense | 20 fps | 39 → 16 | 226 → 167 |
| Dense | 30 fps | 23 → 11 | 117 → 109 |
| Dense | 60 fps | 15 → 1 | 79 → 57 |
| Dense | Headless Client | 15 → 2 | 84 → 65 |

So the gain does not depend on which agent plans. His answers come a frame sooner in the open. He loses none to the scheduler, because that branch sends him off after his handler is set. Bringing the two together conflicts in two places of `route.sqf`, the constant and the creation, and resolves as written above.

**Fights: how often it matters.** Village and broken ground, 24 against 24, one mission each a build and cap.

| | Master | Branch |
| --- | --- | --- |
| Planners asked before the first step, never answered | 17 of 76 | 0 of 47 |
| Planners asked on the way, never answered | 9 of 71 | 0 of 49 |
| Walks that ended without an answer | 0 of 71 | 0 of 61 |
| Wait for a planner at 30, median and 90% | 99 and 399 ms | 67 and 174 ms |
| The same at 60 | 38 and 197 ms | 53 and 104 ms |

A lost answer costs a soldier in such a fight 0.1 to 0.3 s under fire, not his route. Master asks again in time.

**In a small fight it does not matter.** `travel_ambush`, eight against eight, three missions a build and cap (`ab1-791c64c81fc6` at 30, `ab1-a7dd5afe7ca3` at 60): master answers all 45 first questions, and no walk waits longer than 0.13 s. Few scripts are at work, so the scheduler does not come between the planner and his handler.

**One oddity on the branch, harmless.** In that count at 30, 3 of 23 first questions came to nothing within one or two frames. The soldier asked again at once and had his route 0.10 to 0.17 s after the first question. In 28 more missions with every planner traced, 321 of them, it did not come back. *Inferred:* the question was repeated in the very frame in which an answer is due, so the engine had given that plan up and removed its planner. Master waits 0.15 s in that case.
