# Four ways an interrupted run to cover can lose a mission's order: a repair design

**Unreviewed proposal.** Written by Codex (GPT-6.3 Astra, xhigh) on 26 December 2026, reading `master` at `4860348d` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** For each of four faults a review reported in how a direct run to cover ends (a grenade or wound while it brakes for a new order; lost cover permission ending in bCombat's STOP over a mission's Move; a Move within 2 m of the spot taken for its own; a destination left alive under a mission's lock): is it true on master, how likely in play, the smallest repair, its risks, and a probe test.

---

## Interrupted runs to cover — design review

**Two findings identify real command paths on master. The other two apply to narrower kinds of run than the original review suggests.** None of the four engine outcomes has been established here by running the mission.

I reviewed checkout `1a2429ac`. Local `master` advanced to `4860348d` during the review. The difference is confined to the work plan. The addon, harness and relevant research records are identical.

I made no changes and ran no build, harness, Docker or Arma commands. The proposed SQF probes are complete below. They have not been compiled or executed.

| Finding | Verdict on master | Exposure in ordinary play | Priority |
|---|---|---|---|
| 1. Grenade or leg wound | Real overwrite path. The wound has a different timing from the grenade. | Rare coincidence, serious when it happens | First |
| 2. Permission lost | Real overwrite path on ordinary first hops | Plausible in scripted missions | First |
| 3. Move within 2 m | Real classification weakness on a hop over an existing MOVE. The ordinary first hop often catches it. | Uncommon, especially relevant around buildings | Second |
| 4. Temporary movement lock | Real loss of cleanup responsibility when a native Move is outstanding. Subsequent travel is unverified. | Plausible in missions that temporarily immobilise AI | Probe before changing |

In the references below, addon filenames are relative to `addons/main/lib/`. Test filenames are relative to `tools/test_harness/bcombat_test.VR/tests/`. Function names omit `bcombat_fnc_` where the meaning is clear.

## What master actually does

The distinction between starting a hop and taking over a walk matters throughout this review.

| Kind of movement | What the task has issued when the hop starts |
|---|---|
| Whole short hop, first route hop or short launch | A movement claim, AI overrides and animation. Ordinarily no new `doMove`. |
| Snap or route hop taking over a native walk | An existing native movement order, its issue record and the movement claim. |
| A follower whose formation leader is already moving to cover | Ordinarily starts with a native walk on master. It may hop later. |

The first-hop launch takes the claim in `task.sqf:2250–2269`. The claim begins with an empty issued-command field in `owner.sqf:1002–1008`. `hop_start` then records the inherited command and destination in `hop.sqf:1074–1085`.

A native walk records its issue separately in `task.sqf:2117–2137` and `owner.sqf:1074–1085`. Its later hop receives `_ownMoveDest` at `task.sqf:2934–2942`.

The follower exception is at `task.sqf:2464–2476`. The corresponding existing assertion is `test_cover_followers.sqf:87–94`.

**The reviewed branch's ordered first hop is absent here.** In particular, master has no `"ordered"` field or `_seen` flag in its hop guard. Its actual guard is `predicates.sqf:654–677`. This changes findings 3 and 4 substantially.

### What the earlier measurements establish

I use the following as prior evidence. The results for these particular interruptions remain **unverified**.

- A personal `doMove` can initially read `MOVE` with `DoNotPlan`. Its settled point appeared one frame later in the measured direct-command cases. Subordinate radio orders took longer. A command can clear inside the issuing call, beyond even per-frame polling. `docs/research/movement_authority.md:83–107`.
- No general order identifier or issuer was found. The same command, destination and formation relationships can represent different obligations. `docs/research/movement_authority.md:62–76,115–142`.
- Giving `doFollow` can erase a mission's personal Move. Conversely, abandoning an owned STOP can strand the soldier. `docs/research/movement_authority.md:146–153,335–364` and `docs/command_ownership.md:295–326`.
- An order during ordinary braking was already found to be lost on three arrivals and three launches. The subsequent repair preserved it in another 42 cases. Those were ordinary braking exits. `docs/plans/direct_hop_smoothness.md:32,44`.
- The fire-order investigation illustrates the danger of assuming a task ending ends its engine command. It also found that several attempted cancellation commands destroyed other orders. Its results concern firing and do not establish how a locked `doMove` behaves. `docs/plans/fire_order_release.md:5–13,44–56`.

The frequency estimates below are judgments. There is no suitable denominator for these four particular incidents in the existing studies.

---

## 1. A grenade or leg wound lets the end callback overwrite a Move

## Verdict

**Yes for the grenade. Yes for a wound coinciding with the replacement. No for a wound detected by the hop while it is already braking.**

That last distinction follows directly from the order of execution.

## Trace

### Grenade

1. A running hop checks orders every 0.08 s. A detected replacement returns `"order"` from `hop_check`. `hop.sqf:60–67,1264–1267,1287`.
2. Provided the soldier has begun running and can brake, `hop_end` plays the stop animation and stores `"order"` in `"braking"`. It returns before writing `"result"`. `hop.sqf:1437–1460,1489–1490`.
3. On the ordinary exit, `hop_tick` waits for the brake and checks the order again before finishing. The normal limits are 0.35–0.75 s. `hop.sqf:1148–1169`.
4. A hand grenade takes the separate path through `event_handlers.sqf:165–185`. `grenade_evade.sqf:66–84` records the grenade, calls `hop_stop` with `"grenade"`, then calls `task_clear`.
5. `hop_stop` passes the new reason to `hop_end` with `_immediate = true`. The existing guard checks only whether `"result"` is already nonempty. It never preserves the pending `"order"`. `hop.sqf:1425–1429,1451–1459,1503–1512`.
6. `"grenade"` passes the callback filter at `hop.sqf:1475–1487`. The ordinary cover callback checks eligibility and cover permission, but it does not ask whether a new Move has replaced the inherited one. `task.sqf:2416–2428`.
7. When short of cover, the callback invokes `cover_travel`. Outside ATTACK that issues `doMove`. When within arrival distance and holding an anchor or prior move, it can issue STOP instead. `task.sqf:2429–2454,2119–2137`; `owner.sqf:778–793`.
8. Only afterwards does grenade cleanup run. It can stop the newly issued walk and hand the soldier back to his leader. `task.sqf:121–157,1645–1679,1560–1623`.

The grenade already bars new actions through `owner_may_act` at `owner.sqf:349–353`. The running callback does not ask that question. The grenade therefore does not prevent this continuation.

The positioning variant has an additional check at `task.sqf:2418–2419`. It has some protection against a distant, visible replacement.

### Leg wound

`hop_check` tests wounded legs before it tests the order. `hop.sqf:1274–1287`. The wound predicate accepts either loss of `canMove` or leg damage of at least 0.5. `predicates.sqf:552–561`.

A `"wounded"` exit bypasses settling but is allowed through the end callback. `hop.sqf:1451–1459,1475–1487`.

A soldier still able to move can therefore be handed to the fallback walk even though his replacement Move was already visible.

However, once `"braking"` is nonempty, `hop_tick` exits through its braking branch before reaching `hop_check`. `hop.sqf:1151–1169,1264–1267`. A leg wound during that interval does not itself replace `"order"` through this path.

A wound that prevents movement entirely also fails the callback's movement guard. `predicates.sqf:177–195`; `task.sqf:2422`.

### Engine dependencies

**Unverified for these sequences**

- Whether the new Move has become visible while the hop holds MOVE off.
- Whether the grenade arrives during the required braking interval.
- Whether a leg hit leaves `canMove` true and the mission's new plan visible at the same check.
- Whether Arma accepts the callback's replacement command while MOVE is off, and which command ultimately governs travel.

The code establishes that it can attempt the overwrite. The proposed probe observes the attempt and the subsequent travel separately.

## How it would appear

A mission sends a soldier towards an evacuation point. He starts braking out of his run to cover. A grenade lands beside him. He briefly turns towards his former cover or returns to formation instead of going to the evacuation point.

The wound version could occur when a mission sends a recently hit soldier to a treatment point, or when an order happens to coincide with another hit.

I expect the grenade combination to be rare. The wound combination has an even shorter timing requirement unless the mission itself reacts to damage.

The called-off-runs study found that most reported replacements were associated with leader death or native movement. In 80 large fights, a waypoint changed beside one of 202 replacements. Those fights do not reproduce mission scripts giving personal orders. `docs/research/called_off_runs.md:7–19,34–58,115–120`.

## Smallest repair

**Invariant — Once a replacement order has been observed, no interruption of that hop may cause another cover command or a return command to be issued over it.**

Make three small changes together.

1. In `hop_end`, immediately before the final callback decision, preserve `"order"` if it is already the braking reason. On a live, local cover hop, also run `hop_order_replaced` against the original hop record before allowing an immediate handoff. A wound must receive this check too.
2. Give `"grenade"` no permission to initiate another cover leg or arrival hold. In `grenade_evade`, let `task_clear` clean up an active cover task first. Its cleanup already stops an owned walk before restoring MOVE at `task.sqf:1645–1679`. Retain `hop_stop` afterwards for a remaining standalone hop.
3. Before the movement part of `task_move_to_cover_cleanup`, inspect the still-active hop when present. A pending or newly detected replacement releases that cover claim and reservation without STOP. Continue the AI-state and stance cleanup. This is necessary because grenade preemption can terminate the scheduled task before it reads the hop result.

Use the existing order-release paths at `task.sqf:2635–2640,3009–3014`. Release through `owner_release`, then `cover_blacklist_release`. With its hold removed, `task_rejoin` does nothing at `task.sqf:1439–1441`.

Keep death, locality loss, medical ownership and animation locks on their existing exits. A new order must never make an otherwise ineligible callback eligible.

## Risks and existing tests

- **Losing the limp to cover.** A wound with no replacement should still fall back to walking. `test_c3_hop_guards.sqf:249–288` and `test_wounded_hop.sqf:178–188`.
- **Leaving a grenade victim stopped.** An owned walk or established STOP still needs cleanup. `test_grenade_evade.sqf:45–71,106–155`.
- **Restoring MOVE too early.** Keep the ordinary braking settle. See `test_c3_hop_guards.sqf:417–451,510–533`.
- **Letting the scheduled task restart after a refused callback.** Both fallback sites matter. `task.sqf:2736–2745,2959–2973`.

## Probe

The `grenade`, `landing`, `leg` and `legBrake` lanes in the complete file below distinguish the two kinds of interruption.

`legBrake` is a control. I expect it to preserve the order on master already.

---

## 2. Losing cover permission can issue STOP over somebody else's Move

## Verdict

**Yes. This is the clearest defect on master.** It does not require the additional follower behaviour from the reviewed branch.

The strongest example is an ordinary first hop, a visible Move elsewhere, and `disableAI "COVER"`.

## Trace

1. `_runHop` waits on the hop result and continued permission. It sleeps 0.05 s between checks. If permission disappears while the result is empty, it calls `hop_stop` with `"cannot reposition"`. `task.sqf:2506–2512`.
2. `can_move_to_cover` checks the COVER feature, busy commands, player rules and waypoint restrictions. `movement.sqf:492–516`.
3. `"cannot reposition"` finishes immediately, skipping both the braking settle and the callback. `hop.sqf:1451–1459,1475–1489`.
4. The scheduled task misses the `"order"` exit at `task.sqf:2635–2640`.
5. `_ownsMove` begins as true. `_canFinish` becomes false because cover permission has disappeared. `task.sqf:2669–2677`.
6. The native travel block requires `!_reached && _canFinish`. It is skipped. Consequently the later ownership calculation at `task.sqf:2990–3005` is skipped too. The entry condition is at `task.sqf:2729`.
7. The final STOP block accepts `_ownsMove` and `!_canFinish`. It asks only `can_reposition` alongside AI eligibility. `task.sqf:3061–3079`.
8. `can_reposition` does not check COVER or ordinary MOVE destinations. With the soldier still mobile, PATH and ANIM on, and no zero speed cap, it can return true. `predicates.sqf:177–196`.

The result is a call to `owner_move_order` with `"STOP"`. It executes `doStop` and records it as bCombat's command. `owner.sqf:778–793`.

Cleanup and rejoin can then turn that STOP into a return to formation. `task.sqf:3082–3086,3144–3147,1482,1566–1623`.

There are qualifications.

- A later snap normally returns through the native travel block's ownership calculation.
- Positioning has a further live ownership check at `task.sqf:3028–3034`.
- PATH off or `forceSpeed 0` also fails `can_reposition`. Neither should take this final STOP path while the lock stands.
- A busy command can take the problematic route if physical repositioning remains permissible. The relevant command list is at `predicates.sqf:482–491`. Its engine presentation during a hop is **unverified**.

## How it would appear

A mission changes a soldier's role from free combat to a scripted movement. Its script disables COVER and gives him a new destination.

The soldier stops, possibly returns to formation, then fails to reach the scripted position.

This is a more plausible coincidence than the grenade case. A mission can intentionally change both the order and its restrictions in the same operation. Missions which never change cover permissions during play have little exposure to this example.

## Smallest repair

**Invariant — Losing permission to continue a cover move gives bCombat no new authority to stop the soldier.**

Use the same replacement check as finding 1.

Keep the first hop's actual record available to its caller through the final decision. In the unscheduled block immediately before `task.sqf:3066–3077`, distinguish three cases.

- **Replacement observed.** Release claim and reservation. Issue nothing. Skip arrival, hold and hand-back.
- **No successful handoff and no native cover Move issued.** An ordinary cancelled first hop has no bCombat walk to cancel. Do not manufacture an arrival STOP. Preserve the cleanup duty of an earlier owned STOP if the soldier left one.
- **An issued native leg still exists.** Check its actual recorded destination, the live command and the matching claim. Stop that leg only while it is still bCombat's and physical permission permits cancellation.

Also apply the replacement decision before the fallback at `task.sqf:2738–2745`. Permission can return between the failed callback and that scheduled block.

For the first case, use the original hop guard. A global call to `owner_move_intact` alone is insufficient. That helper accepts a missing command or `DoNotPlan`, and compares an active Move with the cover destination. `owner.sqf:510–524`. A first hop may instead be carrying an entirely legitimate inherited order to somewhere else.

## Risks and existing tests

- **An owned native walk continues after the task was cancelled.** Preserve its cancellation in `task_move_to_cover_cleanup`, including the existing ATTACK treatment. `test_attack_cover.sqf:252–259,352–356`.
- **An earlier STOP is abandoned.** Preserve the established hold and its release obligations. `test_task_invariants.sqf:85–102`; `test_cover_hold.sqf:138–149,295–336`.
- **A new order is mistaken for a request to rejoin.** `test_ownership.sqf:20–43,51–61` and `test_cover_route.sqf:78–81,113–144`.
- **An admission refusal changes behaviour.** The early COVER-disable test at `test_task_invariants.sqf:413–423` must remain green. It does not cover this later interruption.

## Probe

`cover` disables COVER during an established order brake. `coverLanding` does so after the replacement becomes visible during an arrival brake.

Together they distinguish preserving an already detected order from recognising a new one on the forced exit.

---

## 3. A distinct Move within two metres can be ignored

## Verdict

**Yes on a settled snap over an existing MOVE. No as a general description of every first hop.**

Master's test is more specific than the reviewed branch's.

## Trace

At `hop.sqf:1074–1077`, the hop saves the command, its reported point, and `_ownMoveDest`.

The actual conditions are at `predicates.sqf:654–677`.

| State sampled during the hop | What the guard does |
|---|---|
| A new STOP or busy command | Reports replacement |
| MOVE, when the inherited command was not MOVE | Reports replacement regardless of distance |
| MOVE over an earlier MOVE, with `DoNotPlan` | Does not establish replacement from its point |
| MOVE with a settled point within 2 m of the inherited point | Does not report replacement from that point |
| A snap with the new point within 2 m of `_ownMoveDest` | Does not report replacement from that point either |

The two distance checks are joined by `&&`. Both distances must exceed two metres where both points are present. Exactly two metres is accepted.

Consider a snap whose original plan is settled at `[100,100,0]`. The mission changes it to `[100,101.5,0]`. If the guard observes both commands as MOVE with those settled points, it returns false.

The end callback can then stop the soldier at the original cover. `task.sqf:2423–2434`.

An ordinary first hop from no command is different. Its first observed MOVE triggers `predicates.sqf:671`, even if the destination is exactly the cover spot.

The ordinary walking check also uses two metres. It substitutes the recorded goal beyond cover when appropriate. `owner.sqf:518–524`. The walking issue stores that goal in `task.sqf:2128–2137` and `owner.sqf:1074–1085`.

There is an important existing test contract here. `test_walk_arrival.sqf:185–213` deliberately accepts an externally redirected plan 1.7 m beyond the issued goal in one case. A blanket reduction of `owner_move_intact`'s tolerance changes that contract.

### Engine dependencies

**Unverified**

- Whether a 1.5 m correction settles at the requested coordinates during this snap.
- Whether the engine clears the old command long enough for the existing guard to catch it.
- How far an untouched personal plan varies during these hops, including on slopes and near walls.

The group command handler does not settle this. It releases a cover claim on the relevant command change only when that claim records STOP. `owner.sqf:465–502`.

Earlier measurements found brief clears, some inside the command call, and other replacements without the expected clear. `docs/research/movement_authority.md:85–107`.

## How it would appear

A player or script corrects a movement point to the other side of a doorway, fence post or wall end.

The soldier carries on to bCombat's earlier position, stops and holds there.

The correction is small in metres but can make a large difference to sight and protection. I expect this to be uncommon in general fighting. It is more credible in missions that place soldiers precisely.

A different height at the same horizontal position also escapes the two distance comparisons. They use `distance2D` at `predicates.sqf:675–676`. Whether that creates a practical failure on an accessible upper floor during a hop is **unverified**.

## Smallest repair

**Invariant — After a personal movement plan has settled, a distinct replacement of that plan must not be treated as the original order merely because the points are close.**

Start with a narrow repair in `hop_order_replaced`.

1. Record the initial planning mode alongside `preCmd` and `preDest`.
2. For a snap over bCombat's own `doMove`, identify the actual commanded goal. Use `past` when present and otherwise `issuedMove`.
3. Allow the initial planning transition while it has not yet produced a credible settled plan.
4. Once the soldier shows `MOVE` and `LEADER PLANNED` at the expected goal, remember a copy of that settled point in the hop.
5. A later settled personal point outside a measured small tolerance ends the hop as `"order"`. Do not continue accepting either of the original two-metre circles.
6. Carry that decision through the release rule from findings 1 and 2.

Use **0.1 m as a candidate to measure**. It already has precedent for personal movement evidence at `owner.sqf:562–566` and `movement.sqf:405–411`. Its suitability for these hops is unverified.

Keep moving formation slots separate. An inherited stable personal plan can use the same comparison against its own previous point. A formation slot changing position does not by itself establish a replacement order.

Leave exactly repeated destinations unresolved. Equality cannot establish who issued the command.

## Risks and existing tests

- **The original walk finishes planning during the snap.** `test_c3_hop_guards.sqf:324–356` expressly protects this.
- **The engine adjusts its own goal slightly.** A tolerance chosen without controls could abandon legitimate cover. `test_c3_hop_extensions.sqf:165–197` covers an actual snap.
- **A walk intentionally aims past cover.** Preserve `test_walk_arrival.sqf:185–213` while changing only the settled hop check.
- **Ordinary formation changes or ATTACK start cancelling runs.** Preserve `test_steady_travel.sqf:201–225` and `test_c3_hop_guards.sqf:494–533`.

## Probe

`near`, `far` and `plain` use real cover walks that become snaps. They first require the original issued Move and settled personal plan to agree.

The replacement is 1.5 m sideways in `near` and 2.5 m sideways in `far`. `plain` must arrive, acquire a real STOP and return to formation on release.

---

## 4. A temporary movement lock can leave an outstanding cover Move

## Verdict

**The loss of cleanup responsibility is visible in the code. Travel towards the old destination after unlocking is unverified.**

This requires an outstanding native movement order.

An ordinary first hop that has issued no native Move cannot leave its own unissued `doMove` behind. It may still have an inherited mission or formation order. Resuming that order can be correct.

## Trace

1. A native cover walk records `issuedMove`, `via`, `past` and, for `doMove`, `ownMove`. `owner.sqf:1074–1085`.
2. A snap or route takeover can run over that walk. `task.sqf:2874–2916,2934–2942`.
3. `forceSpeed 0` and PATH off both fail `can_reposition`. `predicates.sqf:177–195`. The scheduled task detects either through `can_move_to_cover` at `task.sqf:2506–2512`. PATH is also checked by the hop itself at `hop.sqf:1280`.
4. The final STOP requires `can_reposition`. The cleanup STOP requires it too. `task.sqf:1649–1669,3061–3079`.
5. `cover_end_move` deletes the issued movement information, including `past` and `ownMove`. `owner.sqf:1198–1210`. The task invokes this cleanup at `task.sqf:1691–1694`.
6. `task_rejoin` treats a cover lock, STOP or ATTACK as potentially carrying a buried STOP. An ordinary MOVE is excluded. `task.sqf:1473–1482`.
7. The retention branch requires that buried STOP. The hand-back branch requires physical permission. A mobile command still reading MOVE under a mission lock satisfies neither. The claim and reservation can therefore be released without any command. `task.sqf:1543–1571,1615–1623`.

The speed restoration itself is appropriately cautious. `restore_ai_state` restores a saved speed only when it still sees the value bCombat set. `unit.sqf:24–48`. PATH was never disabled by the hop. `hop.sqf:1027–1033`.

The question is what remains in Arma's movement planner.

### Engine dependencies

The earlier movement study found **32 of 32** personal Moves retaining their command, mode and point under the tested restrictions, eight cases per restriction. `docs/research/movement_authority.md:75,94`.

That is strong reason to investigate.

It does not establish whether the cancelled cover walk continues after an actual snap, its animation brake, restoration of MOVE and later removal of the mission lock.

**Unverified** are the subsequent position, direction, time to resume and effect of a replacement order given during the lock.

There is a related warning for a different command. Under ATTACK, a stopped `moveTo` subsequently reached the old position in 40 of 42 measured cases. `docs/command_ownership.md:332–336`. Keep that separate from this ordinary `doMove` question.

## How it would appear

A framework stops a soldier to play a scene, perform treatment or hold him temporarily in place. He was midway through a native walk that became a hop.

The cover task finishes. When the framework releases him, he continues towards the abandoned cover before returning to formation.

A common mission pattern could produce the lock. It must also meet the narrower requirement of a surviving native cover Move. I would expect occasional exposure in framework-heavy missions and very little in an ordinary unscripted firefight.

## Smallest repair

**Invariant — A temporary lock may postpone withdrawal of a verified bCombat Move, but it must never give bCombat authority to withdraw a later mission order.**

I would implement this only after observing stale travel.

1. Before `cover_end_move` deletes the issue record, recognise an outstanding ordinary `doMove` whose cancellation failed specifically because of PATH or zero speed.
2. Require a matching local issue, original unit and group, valid leader, settled matching personal plan, and no evidence that an order replaced it. Record the actual issued goal, including `past`.
3. Preserve a small cleanup record in the existing owner. Release the cover reservation. Do not turn the record into a cover hold or a fresh movement permission.
4. Invalidate it on a conflicting command, successor movement claim, changed group or leader, death, loss of locality or scope. A command event that shows this soldier clearing his original Move is sufficient reason to discard it. Do nothing to the mission's lock.
5. Check again promptly when movement becomes available. Use a self-ending CBA wait associated with that exact owner record. Revalidate the command and personal plan in the unscheduled call that would issue the hand-back.
6. If the same original Move still stands, use the existing safe hand-back choice from `task_rejoin`. Follow the valid anchor, resume the editable route or restore a genuinely recorded prior personal Move. Consume the cleanup record before issuing the command.
7. On replacement or unresolved ownership, discard the cleanup record without a movement command.

Do not use an unconditional delayed `doFollow`. Do not restore PATH or lift the zero speed cap. Do not issue STOP under a mission movement lock.

For a first implementation I would restrict the deferred withdrawal to an ordinary `doMove` with a known safe return. I would leave `moveTo` under ATTACK and ambiguous returns out of it.

The ordinary owner maintenance path is at `maintenance.sqf:246–271`. Its usual sweep may be too late for a soldier already a few metres from cover. That is why I would measure the first movement after unlocking.

## Risks and existing tests

- **A delayed hand-back destroys a later mission Move.** This is the chief risk. `test_cover_route.sqf:78–81,113–144` protects several existing return choices.
- **An outstanding record blocks other actions indefinitely.** Keep it separate from an active hold and drop stale evidence. The existing owner admission rule is at `owner.sqf:349–378`.
- **A previously owned STOP is released at the wrong time.** `test_task_invariants.sqf:85–102` checks retaining and releasing an established STOP across PATH loss.
- **An old machine acts after locality returns.** `unit.sqf:166–192` and `owner.sqf:325–331` are the required disposal paths. `test_hc_locality.sqf:766–818,844–876` exercises cover and hop transfers.
- **An existing lock is disturbed.** `test_steady_travel.sqf:210–224`, `test_moving_start.sqf:64–65,146–148` and `test_body_orders.sqf:92–133` cover related locks. They do not establish the post-unlock outcome of a snapped walk.

## Probe

`speed` and `path` apply their respective locks during an established snap. They wait for task cleanup and physical rest, remove the lock, and observe ten further mission seconds.

`speedNew` and `pathNew` give the soldier a distinct mission Move under the lock. They protect against an overzealous deferred withdrawal.

---

## Order of work and what to leave alone

## First — close the two immediate overwrite paths

I would put findings 1 and 2 in the same repair.

The common question is whether the movement being ended still belongs to the cover task. The answer must survive the transition from the hop's per-frame handler to the scheduled task and its cleanup.

The smallest useful shared rule has three outcomes.

| Decision | Permitted action |
|---|---|
| A replacement was observed | Release the matching claim and reservation. No movement command, hold or return. |
| The original movement is intact | Apply the existing arrival, fallback or cancellation rules, with current permission. |
| Ownership cannot be established | Start no new leg. Preserve only a cleanup duty that is independently established. |

Use the existing owner for the record and the existing task for commands. Keep the check and any consequential command in the same unscheduled operation. Recheck after a scheduled wait.

Preserve the fact that `"order"` was seen. A later lock, grenade or failed movement test must not erase that fact.

Also preserve the distinction between a direct hop carrying an inherited order and a hop over a native Move bCombat actually issued.

I would require the following before accepting this repair.

- A confirmed replacement survives every interruption lane.
- No intervening cover Move, STOP or return command is issued.
- A wounded soldier with no replacement still walks towards cover.
- A grenade still frees a soldier from an owned walk or hold.
- An uninterrupted hop still stops, holds and rejoins correctly.
- The existing timing and locality tests still pass.

## Second — tighten settled personal plans

Run the near, far and unchanged controls before choosing the tolerance.

If the point is stable and the 1.5 m correction is lost, change the settled personal-plan comparison for hops first. Keep the ordinary walking policy intact for this change.

If untouched plans show material movement, measure that variation before choosing a smaller threshold. A tolerance that saves an unusual order but abandons ordinary runs frequently would be a poor repair.

## Third — decide whether deferred withdrawal is necessary

Run the lock cases on master before adding persistent state.

If the soldier rejoins naturally without going back to abandoned cover, leave the current cleanup alone. If he resumes the old walk, implement the narrowly owned cleanup described above.

Measure the replacement-under-lock cases on the same build. A repair that cancels these new orders is unacceptable.

## Leave alone

- The ordinary braking duration and the existing protection against a jump back onto an old path.
- The ATTACK interruption policy and its separate buried-order problem.
- Existing position selection, cover scoring and leaderless movement policy.
- The ordinary walking tolerance until it has its own evidence.
- The three-frame STOP watcher allowance. Earlier measurements show both its protection and its cost. `docs/research/movement_authority.md:320–333`.
- Identical repeated destinations, silent orders under ATTACK and simultaneous human radio orders that have not yet become visible. The current evidence does not support a universal solution.
- Any general change to mission speed, formation, combat behaviour or waypoint ownership.

The earlier study's conclusion remains useful here. An observed conflict can remove permission. An unchanged reading cannot prove exclusive ownership. `docs/research/movement_authority.md:513–531`.

---

## Runs I ask for

## 1. New interruption probe

**File** `tools/test_harness/bcombat_test.VR/tests/test_cover_interrupt.sqf`

This is one self-contained test file with thirteen independent lanes. It uses the existing harness helpers and `cover_waypoint_helpers.sqf:24–29,69–78`.

I could not find `test_cover_orders` in this checkout or its registered test list. I used `test_c3_direct_hop`, `test_c3_hop_extensions`, `test_body_orders`, `test_c3_hop_guards`, `test_ownership` and the other cover tests instead.

The probe deliberately disables steady route travel so that the long requests exercise the existing snap path, following `test_c3_hop_extensions.sqf:125–127,165–187`. The first-hop lanes use short requests.

The two command observers record even an intervening command that is undone in the same frame. The `"own"` marker observes preparation for a bCombat movement command, including the direct `doFollow` in `task_rejoin`. It is not an independent count of commands.

The wound lane injects the injury immediately before the real `hop_check`, once the real replacement plan is visible. It does not replace the order guard or fabricate a hop record.

Run this file alone initially. The proposed ground has not been checked against suite history. Confirm its isolation before permanent registration in the full suite, following `tools/AGENTS.md:28–46`.

```sqf
// test_cover_interrupt.sqf
// Run alone. Each lane has its own group.
//
// grenade       replacement brake, then grenade
// landing       arrival brake, replacement, then grenade
// leg           injury at the first check seeing the replacement
// legBrake      injury after the replacement brake has begun
// cover         replacement brake, then COVER off
// coverLanding  arrival brake, replacement, then COVER off
// near, far     settled snap, personal correction by 1.5 or 2.5 m
// plain         unchanged snap, hold and hand-back
// speed, path   lock a snapped walk, finish cleanup, unlock
// speedNew,
// pathNew       give a new personal Move before unlocking

call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";

private _keys = [
    "bcombat_degradation_distance",
    "bcombat_allow_halt_cover",
    "bcombat_allow_initiative",
    "bcombat_allow_driven_movement",
    "bcombat_allow_steady_travel",
    "bcombat_allow_cover"
];
private _saved = _keys apply {
    [_x, missionNamespace getVariable _x]
};

bcombat_degradation_distance = -1;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
bcombat_allow_driven_movement = true;
bcombat_allow_steady_travel = false;
bcombat_allow_cover = true;

// Record movement issues before they change the engine state.
BCT_ciMove = bcombat_fnc_owner_move_order;
bcombat_fnc_owner_move_order = {
    params ["_u", "_p", ["_kind", "prior"]];
    private _a = _u getVariable "BCT_ciWrites";
    if (!isNil "_a") then {
        _a pushBack [
            diag_frameNo, _kind, _p,
            currentCommand _u, expectedDestination _u
        ];
    };
    _this call BCT_ciMove
};

// This includes the direct doFollow in task_rejoin.
// An issued doMove can have more than one marker.
BCT_ciOwn = bcombat_fnc_order_own;
bcombat_fnc_order_own = {
    private _u = _this select 0;
    private _a = _u getVariable "BCT_ciWrites";
    if (!isNil "_a") then {
        _a pushBack [diag_frameNo, "own"];
    };
    _this call BCT_ciOwn
};

// Put the injury immediately before the production check.
// Record that the soldier can still take a native walk.
BCT_ciCheck = bcombat_fnc_hop_check;
bcombat_fnc_hop_check = {
    params ["_u", "_h"];
    private _to = _u getVariable "BCT_ciHit";
    if (!isNil "_to" && { [_u, _to] call BCT_routePlan }) then {
        _u setVariable ["BCT_ciHit", nil];
        _u allowDamage true;
        _u setHitPointDamage ["HitLegs", 0.7];
        _u allowDamage false;
        _u setVariable [
            "BCT_ciHitSeen",
            (_h get "braking") == ""
                && { (_u getHitPointDamage "HitLegs") >= 0.5 }
                && { [_u, _to] call BCT_routePlan }
                && { [_u] call bcombat_fnc_is_ai_unit }
                && { [_u] call bcombat_fnc_can_move_to_cover }
        ];
    };
    _this call BCT_ciCheck
};

private _enemy = [east, [7300, 7300, 0]] call BCT_spawnUnit;
_enemy disableAI "ALL";
removeAllWeapons _enemy;

private _men = [_enemy];
private _rows = [];

{
    private _id = _x;
    private _p = [1100 + 120 * _forEachIndex, 6800, 0];
    private _l = [west, _p vectorAdd [0, 8, 0]] call BCT_spawnUnit;
    private _g = group _l;
    _l disableAI "PATH";
    _g setBehaviour "AWARE";
    _g setCombatMode "BLUE";
    _g enableAttack false;

    private _u = _g createUnit [
        "B_Soldier_F", _p, [], 0, "CAN_COLLIDE"
    ];
    _u forceSpeed 0;
    _u allowFleeing 0;
    _u allowDamage false;
    _u setDir 90;

    _men append [_u, _l];
    _rows pushBack [_id, _u, _l, _enemy];
} forEach [
    "grenade", "landing", "leg", "legBrake",
    "cover", "coverLanding", "near", "far", "plain",
    "speed", "path", "speedNew", "pathNew"
];

{
    [[_x] call BCT_waitUnitInit, "interrupt init"]
        call BCT_assertTrue;
} forEach _men;

private _run = {
    params ["_id", "_u", "_l", "_enemy"];

    private _fail = {
        [format [
            "%1 fixture %2 cmd=%3 plan=%4 log=%5 writes=%6",
            _id, _this, currentCommand _u, expectedDestination _u,
            [_u] call BCT_ownerEntries,
            _u getVariable ["BCT_ciWrites", []]
        ]] call BCT_fail;
    };

    private _lock = _id in ["speed", "path", "speedNew", "pathNew"];
    private _speed = _id in ["speed", "speedNew"];
    private _new = _id in ["speedNew", "pathNew"];
    private _landing = _id in ["landing", "coverLanding"];
    private _coverOff = _id in ["cover", "coverLanding"];
    private _offset = _id in ["near", "far"];
    private _snap = _lock || _offset || _id == "plain";

    private _p = getPosATL _u;
    private _spot = _p vectorAdd [[11, 20] select _snap, 0, 0];
    _spot set [2, 0];

    private _dy = if (_offset) then {
        [-1.5, -2.5] select (_id == "far")
    } else {
        -60
    };
    private _to = _spot vectorAdd [0, _dy, 0];

    private _s = createHashMapFromArray [
        ["unit", _u],
        ["priority", bcombat_task_prio_cover],
        ["enemy", objNull],
        ["trigger", "request"]
    ];

    private _ok = false;
    isNil {
        _u forceSpeed -1;
        _ok = ([
            _s, [_spot, objNull, 2, createHashMap]
        ] call bcombat_fnc_cover_dispatch) == "move";
    };
    if (!_ok) exitWith { "dispatch" call _fail; };

    private _h = createHashMap;
    private _writes = [];
    private _from = 0;
    private _at = [];

    // Require a real running hop, its live claim and its anchor.
    // A long lane must already have issued and settled its doMove.
    _ok = [{
        private _ready = false;
        isNil {
            if (_snap) then {
                _u setVariable ["bcombat_suppression_time", time];
            };

            _h = _u getVariable ["bcombat_hop", createHashMap];
            if (
                (_h getOrDefault ["runAt", -1]) < 0
                || { (_h get "result") != "" }
            ) exitWith {};

            if (
                (_h get "braking") != (["", "arrived"] select _landing)
            ) exitWith {};

            if (!_landing && { _u distance2D _spot < 4.5 }) exitWith {};
            if (_landing && { _u distance2D _spot > 2 }) exitWith {};

            // Leave a frame for the mission Move to settle.
            if (
                _id == "leg"
                && { (_h get "nextCheck") - time < 0.04 }
            ) exitWith {};

            if (
                !([_u, "move"] call bcombat_fnc_owner_holds)
                || {
                    (([_u] call bcombat_fnc_cover_hold)
                        param [0, objNull]) != _l
                }
                || {
                    !([group _u, AGLToASL _spot]
                        call bcombat_fnc_cover_is_reserved)
                }
            ) exitWith {};

            private _issued = [_u] call bcombat_fnc_cover_issued_move;

            if (_snap && {
                !(
                    (_h get "ownMoveDest") isEqualTo _spot
                    && { _issued isEqualTo _spot }
                    && { (_h get "preCmd") == "MOVE" }
                    && { count (_h get "preDest") >= 2 }
                    && { (_h get "preDest") distance2D _spot < 0.1 }
                    && {
                        ([_u, "via", ""] call bcombat_fnc_cover_field)
                            == "doMove"
                    }
                    && { [_u, _spot] call BCT_routePlan }
                )
            }) exitWith {};

            if (!_snap && {
                _issued isNotEqualTo []
                || { (_h get "ownMoveDest") isNotEqualTo [] }
            }) exitWith {};

            _from = _u distance2D _to;
            _at = [
                diag_frameNo, _h get "preCmd",
                _h get "preDest", _u distance2D _spot
            ];
            _u setVariable ["BCT_ciWrites", _writes];

            if (_lock) then {
                if (_speed) then {
                    _u forceSpeed 0;
                } else {
                    _u disableAI "PATH";
                };
            } else {
                if (_id == "leg") then {
                    _u setVariable ["BCT_ciHit", _to];
                };
                if (_id != "plain") then {
                    _u doMove _to;
                };
            };
            _ready = true;
        };
        _ready
    }, 14, 0.001] call BCT_waitUntil;

    if (!_ok) exitWith { "running hop or snap" call _fail; };

    // Establish the actual near or far engine plan while the hop runs.
    if (_offset) then {
        _ok = [{
            (_h get "result") == ""
                && { [_u, _to] call BCT_routePlan }
        }, 1, 0.001] call BCT_waitUntil;
    };

    // Interrupt the real braking interval while the new plan is visible.
    if (_coverOff || { _id in ["grenade", "landing", "legBrake"] }) then {
        _ok = [{
            private _cut = false;
            isNil {
                if (
                    (_h get "result") != ""
                    || {
                        (_h get "braking")
                            != (["order", "arrived"] select _landing)
                    }
                    || { !([_u, _to] call BCT_routePlan) }
                ) exitWith {};

                _at append [
                    diag_frameNo, _h get "braking", _u distance2D _spot
                ];

                if (_id == "legBrake") exitWith {
                    _u allowDamage true;
                    _u setHitPointDamage ["HitLegs", 0.7];
                    _u allowDamage false;
                    _cut = canMove _u
                        && { (_u getHitPointDamage "HitLegs") >= 0.5 };
                };

                if (_coverOff) then {
                    _u disableAI "COVER";
                    _cut = ([_u] call bcombat_fnc_can_reposition)
                        && {
                            !([_u, _spot] call bcombat_fnc_can_move_to_cover)
                        };
                } else {
                    private _g = createVehicle [
                        "GrenadeHand", [7100, 7100, 0],
                        [], 0, "CAN_COLLIDE"
                    ];
                    _g setShotParents [_enemy, _enemy];
                    [
                        _u, 2, _enemy, _enemy, _g, typeOf _g
                    ] call bcombat_fnc_eh_suppressed;
                    _cut = [_u] call bcombat_fnc_grenade_evading;
                    deleteVehicle _g;
                };
            };
            _cut
        }, 1.5, 0.001] call BCT_waitUntil;
    };

    if (!_ok) exitWith {
        "no confirmed intervention or plan while active" call _fail;
    };

    private _done = [{
        (_h get "result") != ""
            && { isNil { _u getVariable "bcombat_task" } }
            && { !([_u] call bcombat_fnc_cover_moving) }
    }, 5, 0.01] call BCT_waitUntil;

    diag_log text format [
        "[BCOMBAT_TEST] INFO cut %1 at=%2 result=%3 end=%4 cmd=%5 plan=%6 writes=%7",
        _id, _at, _h get "result", _h getOrDefault ["endedAt", -1],
        currentCommand _u, expectedDestination _u, _writes
    ];

    if (_id == "leg" && {
        !(_u getVariable ["BCT_ciHitSeen", false])
    }) exitWith {
        "mobile leg hit with visible Move" call _fail;
    };

    if (_coverOff && _done) then {
        [
            (_h get "endedAt") - (_h get "brakeAt")
                < bcombat_hop_brake_min,
            _id + " fixture forced exit before normal settle"
        ] call BCT_assertTrue;
    };

    [_done, _id + " task ended"] call BCT_assertTrue;
    if (!_done) exitWith {};

    // Positive control. Keep and then release a genuine owned hold.
    if (_id == "plain") exitWith {
        private _held = [{
            currentCommand _u == "STOP"
                && { [_u] call bcombat_fnc_cover_owns_stop }
                && { count ([_u] call bcombat_fnc_cover_hold) >= 5 }
                && { _u distance2D _spot <= 2 }
        }, 2, 0.02] call BCT_waitUntil;

        [_held, "plain snap must hold"] call BCT_assertTrue;
        if (_held) then {
            [
                _writes findIf { (_x select 1) == "STOP" } >= 0,
                "plain observer saw the actual STOP"
            ] call BCT_assertTrue;
            [_u, time, time] call bcombat_fnc_cover_hold_begin;
            [_u] call bcombat_fnc_task_rejoin;
            [[{
                [_u] call BCT_routeClean
                    && { currentCommand _u != "STOP" }
                    && { formLeader _u == _l }
            }, 5] call BCT_waitUntil, "plain release"] call BCT_assertTrue;
        };
    };

    if (_lock) then {
        // Allow the animation to come to rest before measuring travel.
        _ok = [{
            vectorMagnitude velocity _u < 0.2
        }, 3, 0.05] call BCT_waitUntil;

        private _left = _u distance2D _spot;
        _ok = _ok && { _left > 3 } && {
            if (_speed) then {
                getForcedSpeed _u == 0
            } else {
                !(_u checkAIFeature "PATH")
            }
        };

        if (_ok && _new) then {
            _from = _u distance2D _to;
            _u doMove _to;
            _ok = [{
                [_u, _to] call BCT_routePlan
            }, 2, 0.01] call BCT_waitUntil;
        };

        diag_log text format [
            "[BCOMBAT_TEST] INFO unlock %1 left=%2 cmd=%3 plan=%4 claim=%5 speed=%6 PATH=%7",
            _id, _left, currentCommand _u, expectedDestination _u,
            [_u, "move"] call bcombat_fnc_owner_holds,
            getForcedSpeed _u, _u checkAIFeature "PATH"
        ];

        [_writes, [], _id + " no writes under lock"] call BCT_assertEqual;

        if (_speed) then {
            _u forceSpeed -1;
        } else {
            _u enableAI "PATH";
        };

        if (_ok && !_new) then {
            private _best = _left;
            private _old = false;
            private _until = time + 10;
            private _watched = [{
                _best = _best min (_u distance2D _spot);
                if ([_u, _spot] call BCT_routePlan) then {
                    _old = true;
                };
                time >= _until
            }, 20, 0.01] call BCT_waitUntil;

            diag_log text format [
                "[BCOMBAT_TEST] INFO after %1 oldPlan=%2 best=%3 left=%4 writes=%5 cmd=%6 plan=%7",
                _id, _old, _best, _u distance2D _spot, _writes,
                currentCommand _u, expectedDestination _u
            ];

            [
                _watched && { _left - _best < 2 }
                    && { !([_u, _spot] call BCT_routePlan) }
                    && { formLeader _u == _l }
                    && { currentCommand _u != "STOP" },
                _id + " no resumed walk and back with leader"
            ] call BCT_assertTrue;
        };
    };

    if (!_ok) exitWith {
        "lock, room or replacement under lock" call _fail;
    };

    if (!_lock || _new) then {
        private _progress = [{
            [_u, _to] call BCT_routePlan
                && { _from - (_u distance2D _to) > 2 }
                && { (getPosATL _u select 1) < (_spot select 1) - 0.35 }
        }, 12, 0.01] call BCT_waitUntil;

        [
            _progress,
            _id + " adopted and followed the requested point"
        ] call BCT_assertTrue;
        [
            _writes, [],
            _id + " no mod Move, STOP or hand-back"
        ] call BCT_assertEqual;

        if (_offset) then {
            [
                _h get "result", "order",
                _id + " snap yielded"
            ] call BCT_assertEqual;
        };

        diag_log text format [
            "[BCOMBAT_TEST] INFO progress %1 ok=%2 gain=%3 cmd=%4 plan=%5 writes=%6",
            _id, _progress, _from - (_u distance2D _to),
            currentCommand _u, expectedDestination _u, _writes
        ];
    };

    if (_coverOff) then {
        [
            _u checkAIFeature "COVER",
            "COVER remains disabled"
        ] call BCT_assertFalse;
        _u enableAI "COVER";
    };

    [
        [_u] call BCT_routeClean,
        _id + " released resources"
    ] call BCT_assertTrue;
};

private _jobs = _rows apply { _x spawn _run };
private _all = [{
    (_jobs findIf { !scriptDone _x }) < 0
}, 55] call BCT_waitUntil;

[_all, "interrupt lanes finished"] call BCT_assertTrue;

{
    if (!scriptDone _x) then { terminate _x; };
} forEach _jobs;

{
    [_x select 1] call bcombat_fnc_task_clear;
} forEach _rows;

bcombat_fnc_hop_check = BCT_ciCheck;
bcombat_fnc_order_own = BCT_ciOwn;
bcombat_fnc_owner_move_order = BCT_ciMove;
BCT_ciCheck = nil;
BCT_ciOwn = nil;
BCT_ciMove = nil;

[_men] call BCT_cleanup;
reverse _saved;
{ missionNamespace setVariable _x; } forEach _saved;
```

### Registration

Register the file in `_tests` in `tools/test_harness/bcombat_test.VR/initServer.sqf:13–134`.

```sqf
["test_cover_interrupt", "tests\test_cover_interrupt.sqf"],
```

For permanent inclusion, add a weight in `tools/run_tests.py:112` onwards, check the test ground and regenerate the shard plan as described in `tools/AGENTS.md:23,30–35`.

### Frequency

On unchanged master, five fresh missions at each frame rate.

```sh
python3 tools/run_tests.py -k test_cover_interrupt \
  --idle-fps 30 --repeat 5 --timeout 500 \
  --verbose --save-log /tmp/cover-interrupt-master-30.rpt

python3 tools/run_tests.py --no-build -k test_cover_interrupt \
  --idle-fps 60 --repeat 5 --timeout 500 \
  --verbose --save-log /tmp/cover-interrupt-master-60.rpt
```

After the repair, ten fresh missions at each frame rate. Build the repaired PBO before using `--no-build`.

### Reading the result

| Lane | Question settled | Result that supports the finding |
|---|---|---|
| `grenade` | Can an already recognised replacement be overwritten before settling? | A recorded cover MOVE, STOP or hand-back after the confirmed replacement brake |
| `landing` | Can a replacement during the arrival brake be overwritten by immediate cleanup? | A new STOP over the confirmed mission plan |
| `leg` | Can a mobile injured soldier lose an already visible Move? | The injury qualifies and a cover MOVE or STOP is issued |
| `legBrake` | Does injury alone interrupt an existing order brake? | I expect no overwrite. An overwrite would require further investigation |
| `cover` | Can permission loss erase an existing order decision? | Forced termination before ordinary settle, followed by STOP or return |
| `coverLanding` | Does the forced exit also miss a newly visible order? | The same failure during an arrival brake |
| `near` | Is a distinct settled correction within two metres ignored? | The new plan is confirmed, yet the hop finishes as arrival or issues a cover command |
| `far` | Does the same fixture recognise a larger correction? | This should pass already. Failure weakens the interpretation of `near` |
| `plain` | Does an unchanged snap still arrive, hold and release? | This must pass on both builds |
| `speed`, `path` | Does the native cover Move survive cleanup and resume after unlocking? | The old plan remains and the soldier gains at least 2 m towards the abandoned cover |
| `speedNew`, `pathNew` | Does deferred cleanup destroy a newer mission order? | A bCombat command after the replacement, or failure to follow its confirmed plan |

A failed fixture is **inconclusive**. It should remain a failing test until the stimulus has been established. In particular, a replacement that never becomes visible while PATH is disabled cannot demonstrate an overwrite of a visible replacement.

For the lock cases, distinguish three results in the log.

- The old plan disappears and the soldier returns normally. No repair justified by that lane.
- The old plan remains visible, but the soldier does not resume walking. Evidence of residue only.
- The old plan remains and he walks towards it after unlock. Evidence for the deferred cleanup repair.

Please return the `INFO cut`, `INFO unlock`, `INFO after`, `INFO progress`, `PERF` and failure lines, including any script errors or warnings.

## 2. Existing regression tests

Run these on master and again on the candidate. Five independent copies of each selection would be useful for the initial comparison.

| Selection | Question |
|---|---|
| `test_c3_direct_hop,test_c3_hop_guards,test_c3_hop_extensions` | Do normal arrivals, blocked runs, interrupted runs, fallback walks and braking still work? |
| `test_grenade_evade,test_wounded_hop,test_upright_start,test_moving_start` | Does the soldier still get free beside a grenade, and does the normal wound fallback survive? |
| `test_cover_launch,test_cover_followers,test_walk_arrival` | Has the new check disturbed first issue, concurrent departures or intentional goals beyond cover? |
| `test_ownership,test_task_invariants,test_cover_hold,test_cover_route` | Are owned STOPs released, mission STOPs preserved, and prior orders resumed correctly? |
| `test_steady_travel,test_body_orders,test_leaderless_cover,test_cover_lock,test_attack_cover` | Do the existing exceptional movement owners and cleanup paths still work? |

For the final candidate, run the complete ordinary HC suite once, including `test_hc_locality`. Require zero RPT script errors or warnings.

## 3. A short human check

After the scripted cases pass, I would ask for three repetitions each of a player Move, a player Stop and a return-to-formation order during a visible cover run. Repeat with a Zeus waypoint edit during a longer run.

Record the command, destination, actual movement and whether the soldier subsequently returns to his intended duty.

The scripted probes establish local SQF behaviour. Human order delivery, Zeus, hosted multiplayer and JIP remain **unverified**. The movement study explicitly leaves those cases open at `docs/research/movement_authority.md:469–471`.
