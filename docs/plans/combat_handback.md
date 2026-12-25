# Give bCombat's COMBAT order back

[Roadmap: should bCombat give its COMBAT order back?](../decision_roadmap.md#what-to-do-next) · Built 2026-12-23, [repaired](#repair-of-24-december-fire-the-quiet-time-did-not-see) and **merged into master in `aa1a1bad` on 24 December** on the maintainer's decision, as a repair of bCombat's own lasting order and without a dedicated playtest · Base `c95a855` · Work `claude/combat_handback`, then `claude/combat_handback_playtest` · Study: [how long Arma's alarm lasts](../research/combat_alarm.md)

## Decision and scope

When an AI-led squad comes under fire or hears shots close by, bCombat orders it into COMBAT, and it kept that order for good. In COMBAT Arma moves a squad one short trip at a time. In towns, 0 of 61 squads that got the order before the opponents went left COMBAT within 110 s, against 32 of 35 squads that did not get it ([town study](../research/town_fluidity.md#how-long-squads-stay-in-combat)). Long strides recover part of that pace without giving up the order.

**The change.** bCombat gives its own order back once Arma's own alarm has lapsed and stayed down long enough not to flap, and only to a squad on a MOVE waypoint. It restores the behaviour the squad had before. A squad that was in COMBAT before the contact, a squad given another behaviour since, a player-led squad and a squad that holds a place all keep what they have. A COMBAT order given on top of bCombat's own cannot be told apart from it ([known limits](#change-as-built)). It sits behind **Give COMBAT Back After Contact** (`bcombat_allow_combat_handback`), on by default on this branch.

**What stays the same.** When bCombat orders COMBAT, Arma's alarm, all reactions under fire, and speed mode, formation, attack enabling and skills. Nothing new is ordered. bCombat only stops holding what it already gave.

**For the maintainer.** The trade is pace after a fight against readiness for a second ambush a minute or two later. [The evidence](#ab-results) measures both, and [playtest notes](#playtest) say what to look for. Whether the trade is worth it is a playtest judgement.

## Evidence before implementation

- **Confirmed by probe** ([report](../research/combat_alarm.md)).
  - `combatBehaviour group` reads Arma's alarm, `combatBehaviour unit` the order and `behaviour unit` the stronger of the two.
  - The alarm lapses about 30 s after the group loses the last living enemy it has seen: 9 of 9 squads each when he was killed, deleted or 6 km away.
  - An enemy alive behind a wall within 1.5 km stays known for about six minutes, and the alarm stays up until then. It lapsed after 386 s in 15 of 18 squads, and 3 kept it to the end of a 600 s window.
  - Unseen fire raised the alarm in 2 of 9 squads with near misses and in 9 of 9 with a hit. It lapsed 9 to 14 s after the last round. The near-miss figure does not hold for live fire: [81 of 81 squads](#repair-of-24-december-fire-the-quiet-time-did-not-see) had it up at the first near miss.
  - After a lapse the alarm reads AWARE, not SAFE. `setBehaviour` does not touch it. `setCombatBehaviour` on a group is overwritten within 0.25 s.
- **Confirmed by reading `c95a855`.** Three places raise a squad's behaviour, and none gives it back:
  - `bcombat_fnc_danger` ([hearing.sqf](../../addons/main/lib/hearing.sqf)) orders COMBAT unless the leader already reads COMBAT or STEALTH. So when Arma's alarm is up first, bCombat orders nothing, and such a squad settles by itself.
  - `bcombat_fnc_react_safe_ambush` ([suppression.sqf](../../addons/main/lib/suppression.sqf)) orders COMBAT for a SAFE or CARELESS squad.
  - `bcombat_fnc_hearing_leader` raises SAFE to AWARE.
- **Long strides** ([stride.sqf](../../addons/main/lib/stride.sqf)) borrow AWARE on one soldier for a moment. `bcombat_fnc_stride_restore` puts COMBAT back only if his order still reads AWARE and the others are still ordered COMBAT. A hand-back during a stride leaves the whole squad in AWARE. `test_combat_order` R3 covers this.

### What reads COMBAT

Everything below reads `behaviour`, so it also runs while Arma's alarm is up with no order. After the hand-back none of it runs until the next contact raises the alarm or bCombat's order again.

| Feature | Where | After the hand-back |
| --- | --- | --- |
| Grenades, initiative, fast move, formation refresh, unstuck, long strides, cover blacklist purge, player-led halt | the COMBAT block of `bcombat_fnc_maintenance_tick` | Off. They act on a known enemy or a COMBAT walk, and once the alarm is down the squad has lost every living enemy it saw. Strides have nothing to do in AWARE. |
| Pursuit of hidden targets | `bcombat_fnc_chase_allowed` | Off. A target the squad still knows keeps the alarm up, so a pursuit already under way keeps COMBAT. |
| Halt cover | `bcombat_fnc_halt_block` | Off, and a halt hold already standing ends with "combat over" in `bcombat_fnc_cover_exit_reason`. The hand-back waits for that hold while it is bCombat's (see busy below). |
| Voluntary positioning | `bcombat_fnc_initiative_try`, `bcombat_fnc_initiative_offer` | Off. It needs a sighting to value. |
| Extending a hold, rising to look from cover, pausing an engine attack | `bcombat_fnc_can_extend_cover`, `bcombat_fnc_may_raise_in_cover`, `bcombat_fnc_can_pause_attack` | Off. Only reached by a soldier in a hold, which the busy rule waits for. |
| Deferred release after a lost threat | `bcombat_fnc_task_rejoin` | Off. The same holds. |
| Route waits on a cover walk | `bcombat_fnc_task_move_to_cover` | Uses the quiet wait. Only during a task, which the busy rule waits for. |
| Contact cover (experimental, off) | `bcombat_fnc_contact_valid` | Off until the next sighting raises the alarm. |

Reactions to fire do not read COMBAT: suppression, reactive cover, fire tasks, line-of-fire checks, grenade evasion and hearing. A new near miss or close shot gives bCombat's order again at once, and a new sighting raises Arma's alarm within a second.

**No companion change is needed for features lost while the fight is still on.** While the squad knows a living enemy it has seen, Arma's alarm holds COMBAT and the hand-back does not run. The features above are lost only when no such enemy is known, and they had little to act on then. An unseen shooter is the exception, and the quiet time covers him. What is lost is the posture of a squad that is not yet in contact: crouched, slow and ready. That is the cost [the ambush scenes](#ab-results) measure.

## Change as built

A record on the group remembers what bCombat raised and what each soldier had before:

`bcombat_combat_order = [[[unit, order before], ...], raised to]`

It is public, so a new owner can finish it.

- **Note.** Each of the three escalation sites calls `bcombat_fnc_combat_order_note` just before it orders.
  - The first raise of an episode remembers every living soldier's order.
  - A later raise keeps those and lifts the level to COMBAT. So a SAFE patrol that heard shots (AWARE) and was then shot at (COMBAT) goes back to SAFE.
  - A record in which nobody carries bCombat's order any more is dropped first. So is one that only reached AWARE, once the squad has been quiet for 45 s.
  - A soldier whom a long stride has lent AWARE is remembered with COMBAT, his real order. When everybody already had the order, nothing is remembered.
- **Stir.** `bcombat_fnc_danger` also stamps a local stir time when its trigger is close enough to count, even when the squad is already in COMBAT. The pass adds what the soldiers noted themselves: the last enemy round that passed close to a member and the last hit he took, from any range (`bcombat_fnc_combat_order_last_stir`).
- **Return.** `bcombat_fnc_combat_order_return` runs once per maintenance pass on the leader's machine (every `bcombat_features_clock`, 3 s), before the COMBAT block reads his behaviour.

| Step | Rule | Why |
| --- | --- | --- |
| Drop | Nobody still carries bCombat's order, the leader is a player, or the current waypoint sets COMBAT | A newer order or the mission owns the behaviour now |
| Wait: alarm | `combatBehaviour group == "COMBAT"` resets the down clock | Arma's own alarm says the fight is on |
| Wait: settle | 15 s of alarm down, seen on successive passes. Two passes missed in a row start it again | One brief lapse does not hand back |
| Wait: quiet | 45 s since the last round that passed close to a member or hit him, or bCombat's last trigger (note or stir) | Arma lets its alarm go 9 to 15 s after the last round of a shooter nobody has seen |
| Wait: locked | `bcombat_fnc_can_escalate` is false for the leader (AUTOCOMBAT disabled or CARELESS) | The mission locked his behaviour |
| Wait: route | The current waypoint is not a MOVE | A squad holding, guarding or with nowhere to go gains no pace and keeps its caution |
| Wait: busy | Any member bCombat may act on (`bcombat_fnc_is_ai_unit`: up, not captive, not under Zeus) that `bcombat_fnc_owner_may_act` refuses at background priority for `"move"` or `"fire"` | A task, a cover or scout hold or a suppressive burst still needs the COMBAT features |
| Give back | When every living member still carries bCombat's order and all had the same before, `setBehaviour` on the group. Otherwise `setCombatBehaviour` on each soldier who still carries it, to what he had. A soldier who joined between two raises was given the order with the rest and gets back what he came with. One who joined after the last raise has an order of his own and keeps it | One soldier given a new order keeps it |

| Situation | Result | Test |
| --- | --- | --- |
| AWARE squad on a MOVE route, shot at, enemy gone | AWARE again after settle and quiet | `test_combat_order` R1, K4 |
| SAFE squad, heard shots then shot at | SAFE order again. Arma's alarm floor still reads AWARE. | R2 |
| Rounds pass or hit from beyond 250 m, or from a suppressed rifle inside it | Kept while they do, given back after the quiet | F1, F2, F3 |
| A soldier joins after bCombat raised the squad to AWARE, then COMBAT follows | He gets back the order he came with | R4 |
| A member lies unconscious with a hold still claimed | Given back without waiting for him | R5 |
| Passes far apart on a loaded server | Given back | R6 |
| Heard shots, long quiet, then the mission orders AWARE, then a contact | AWARE again, not SAFE | K9 |
| Mission COMBAT, contact while a stride lends the leader AWARE | Kept, no record | K10 |
| A stride is borrowing AWARE when the order goes back | The whole squad AWARE. The stride's restore does nothing. | R3 |
| The mission ordered COMBAT first | No record, kept | K1 |
| A STEALTH order after bCombat's | Kept, record dropped | K2 |
| A current waypoint with behaviour COMBAT | Kept, record dropped | K3 |
| A living enemy known, alarm up | Kept until 15 s after the lapse | K4 |
| A cover task under way | Kept until the task lets go | K5 |
| Repeated close shots | Kept until 45 s after the last | K6 |
| No route | Kept, record kept | K8 |
| Setting off | Kept, and given back when turned on | K7 |
| Group moves to the headless client | The HC reads the record and gives it back. Its quiet starts again, and so does the server's if the squad comes back. | `test_hc_combat_order` |

**Ownership.** `combat_order.sqf` is the only issuer of the restore. It is a side system, like the escalation itself, and does not take the owner's claims. It acts only while the owner admits every living member at background priority. See [command ownership](../command_ownership.md).

**Locality.** The record is public. The clocks are local, and a new owner starts both again. A squad that leaves bCombat's scope keeps the record and gets no command, as before.

**Rejected alternatives.**
- **A fixed time after bCombat's last trigger, ignoring the alarm.** It would relax a squad during a lull while a living enemy is still known close by. Arma's alarm is the best available sign that a fight is not over.
- **Writing Arma's alarm.** `setCombatBehaviour` on the group does not hold.
- **`setBehaviourStrong` and `forceBehaviour`.** Not probed. They would also take the behaviour from the mission.
- **Always handing back AWARE.** That would replace a SAFE patrol's order. Since Arma's alarm floor reads AWARE after any contact, the restored SAFE order plays as AWARE anyway.
- **Every squad, not only those on a MOVE route.** A squad that holds a place or has no waypoint gains no pace, and loses its caution where an enemy is most likely to come back.

**Known limits.**
- A script or Zeus that orders COMBAT after bCombat's order cannot be told apart from it. That order is given back too, about a minute after the fight. A waypoint that sets COMBAT is detected, and disabling `AUTOCOMBAT` on the leader also keeps the squad there. The setting's description and the changelog say so.
- The same holds for AWARE within one episode. If the mission orders AWARE within 45 s of the shot that made bCombat raise a SAFE squad to AWARE, and a contact follows within that time too, the squad goes back to SAFE. Once Arma's alarm has been up, SAFE plays as AWARE.
- A SAFE squad that heard shots more than 45 s before the contact goes back to AWARE, not to SAFE. This is the price of forgetting the raise to AWARE.
- A member on another machine than the group (a player in an AI-led squad, or a soldier handed over alone) keeps the times of his near misses and hits there. They do not count, and his order is not given back. A round close to any other member counts.
- Beyond **Detail LOD Distance** bCombat processes no near misses. Hits still count there.
- A soldier who joins with a COMBAT order from another squad keeps it.
- While the leader himself is unconscious, bCombat leaves the squad's order alone.
- An unseen shooter who pauses for more than 45 s gets a squad that relaxes. With a round every 60 s the order went back 47 s after it was given, before and after the repair of 24 December. His next round raises Arma's alarm again for about 15 s.
- Sound counts only within **Combat Escalation Distance**. A distant firefight the squad hears but is not part of does not hold the order.

## Repair of 24 December: fire the quiet time did not see

**What was wrong.** The 45 s ran only from `bcombat_fnc_danger`, and that function ignores much of the fire that still lands: rounds of a known shooter beyond **Combat Escalation Distance** (250 m), and light or suppressed near misses inside it. The order could go back while rounds still passed.

**How far it reached.** Less far than steady fire, because Arma's own alarm covers that. In 81 of 81 probe squads the alarm was already up when the first near miss was reported, with created rounds and with a real suppressed machine gun at 200 to 390 m, in SAFE and in AWARE. Where the squad did not learn the shooter (65 of 81) it lapsed 15.0 to 15.3 s after the last round. So the hole was a shooter who pauses for longer than the alarm and the settle together, about 30 s.

With the shipped clocks, the order given, then four near misses from 390 m. Nine squads per cell, all alike, so read each cell as one trial:

| Seconds between rounds | Before the repair | After |
| ---: | --- | --- |
| 20 | back 33 s after the last round | 45 s after it |
| 35 | back before the third round. The last two rounds landed on a squad without the order | 45.6 s after the last round |
| 60 | back 47 s after the order, before the first pause ended | the same: longer than the quiet |

**The repair.** The pass reads two times each soldier already keeps: his last near miss (`bcombat_suppression_time`, from `bcombat_fnc_bullet_incoming`) and his last hit (`bcombat_last_hit`, from `bcombat_fnc_eh_hit`). They hold for every range, and whether or not the shot was heard. Nothing was added to the path every round takes. The cost is one loop over the squad per 3 s pass, and only for a squad that carries bCombat's order with Arma's alarm down. Stamping the group from the near-miss handler would have cost every round for the same answer. A hit that kills needed a line of its own in `bcombat_fnc_eh_hit`, because the man is already dead when the event arrives (6 of 6 in a probe with 12.7 mm).

**Smaller gaps closed with it.**
- The record of a raise to AWARE is forgotten after the quiet.
- Soldiers who joined between two raises get back what they came with.
- AWARE lent by a long stride is not recorded as an order.
- A squad that comes back from another machine waits a whole quiet again.
- An unconscious or captive member with a hold left over no longer blocks the hand-back.
- The settle counts passes instead of seconds. At 15 s and 7 s it would have started again on a server whose pass takes over 4 s. Passes that long were never measured (at most 1.5 s for 48 soldiers, [sweep study](../research/maintenance_sweep.md)).

**Seen on the way, not changed.** `bcombat_fnc_react_safe_ambush` acts only when the leader does not read COMBAT. A live near miss raises Arma's alarm first, so in the probe none of 18 SAFE squads and none of 9 AWARE squads got bCombat's order from near misses at 390 m. The reaction to a SAFE squad's ambush probably never runs in play. That deserves its own look.

**Evidence.**

- **New cases on the old build.** With the new tests on `86282c55`, `test_combat_order` fails F1–F4, R4, R5, R6, K9 and K10, `test_combat_order_fire` fails for both squads (the order went back 32 s after it was given, with rounds still passing every 17 s), and `test_hc_combat_order` fails its return to the server. With both `combat_order_note` calls of the AWARE raise and the ambush reaction removed, R2, R4, F1, F2 and F3 fail.
- **On the repair** (`9bf1d944`; later commits change text only). `--hc -j 1 -k combat_order --repeat 6`: 6 of 6 for all three tests. `--hc -j 4`: 102 of 102 passed, `test_hc_locality` included. No script errors in either.
- **After a contact that has ended**, the pace is as before. `ab --base 86282c55 --head . -k bench_combat_order --repeat 4 -j 4` (`ab1-8b21d15791ac`), beside the same command with `86282c55` on both sides (`ab1-ab203e8de45d`). 16 trials per side, clean run health.

| Mean of 16 trials | `86282c55` → repair | Same build twice |
| --- | --- | --- |
| Distance gained in 150 s, m | 481.3 → 477.4 (−3.9) | 480.7 → 477.6 (−3.1) |
| The same without long strides, m | 489.7 → 484.1 (−5.6) | 488.4 → 491.8 (+3.4) |
| The same, plain Arma, m | 529.1 → 525.3 (−3.8) | 532.2 → 526.5 (−5.7) |
| Order given back, s after contact | 47.0 → 48.2 | 46.7 → 46.7 |
| The same without long strides, s | 48.1 → 48.5 | 46.2 → 47.3 |
| Dead of 6 in the second ambush | 3.7 → 3.2 | 4.0 → 3.3 |

*The distances read 3 to 4 m short on both sides: [correction](#ab-results).*

The one distance outside the same-build differences, 5.6 m without long strides, is 1% and less than its own standard error (6.1 m). In `lull_hidden` no order went back in any trial. The benchmark's contact ends for good, so what the repair does while fire goes on is in the probe table above, not here.

## Implementation and verification

| Step | Functions or files | Check |
| --- | --- | --- |
| Alarm probes | [probes/combat_alarm](../research/probes/combat_alarm/) | [Report](../research/combat_alarm.md) |
| Record, wait and return | [combat_order.sqf](../../addons/main/lib/combat_order.sqf), calls in `bcombat_fnc_danger`, `bcombat_fnc_hearing_leader`, `bcombat_fnc_react_safe_ambush`, `bcombat_fnc_maintenance_tick` | `test_combat_order` (20 cases), `test_combat_order_fire` (live rounds), `test_hc_combat_order` |
| Setting | [config.sqf](../../addons/main/config.sqf), `test_settings_init` | Defaults to on, 87 settings |
| Benchmark | [bench_combat_order.sqf](../../tools/test_harness/bcombat_test.VR/bench/bench_combat_order.sqf) | [A/B results](#ab-results) |

## Results and handoff

### A/B results

**Runs.** All on this host, which other agents' servers shared throughout. Each repeat is one server running four lanes 3 km apart, so 4 repeats give 16 trials per scenario and build. Every container finished with no fixture failures and no script errors. Every trial's isolation line read zero cross-lane hearing, targets, suppression and hits.

| Run | Command | Head | Use |
| --- | --- | --- | --- |
| `ab1-d49a5ca0d0b3` | `python3 tools/run_tests.py ab --base c95a855 --head . -k bench_combat_order --repeat 4 -j 4` | `9b23dc4`, mod digest `5a6ac5214941`. Only this plan was uncommitted. | Main comparison |
| `ab1-e3595b32cf75` | `… ab --base c95a855 --head c95a855 -k bench_combat_order --scenario lull --repeat 4 -j 4` | `c95a855` | Same-build control for the lull scenes |
| `ab1-70f7803a9107` | `… ab --base c95a855 --head . --no-build -k bench_steady_travel,bench_stride --scenario travel_ambush,stride_pause --repeat 3 -j 4` | The same mod, `5a6ac5214941` | Regression check |
| `ab1-d2b40321e70d` | `… --repeat 1` | `269fea1` without the route rule | Pilot, 4 trials |
| `ab1-16fd6ef97896` | `… ab --base c95a855 --head . --no-build -k bench_combat_order --scenario lull --repeat 4 -j 4` | The same mod, `5a6ac5214941` | Replication of the lull scenes |

Review with `python3 tools/analyze_benchmarks.py .hemttout/test/ab/ab1-d49a5ca0d0b3 --noise .hemttout/test/ab/ab1-e3595b32cf75`. The scene is described in [the benchmark header](../../tools/test_harness/bcombat_test.VR/bench/bench_combat_order.sqf). In short: six riflemen walk north on a MOVE waypoint and take fire for 25 s from two riflemen 170 m away who know them. Nobody is hurt in that first contact. "Plain Arma" is the same squad left out of bCombat. It is pooled over both builds: 32 trials after the fight, and 96 trials in the ambush across the three runs that have it.

**Correction to every distance from `bench_combat_order`, 25 December 2026.** The benchmark took one soldier's start for the whole squad's: in lane 1 the leader's, in lane 2 the second man's, and so on. All distances gained in this plan read a little short, on both builds alike, so the differences between builds and the conclusions stand. The figures here are left as they were printed. The error was measured by letting the benchmark print the old and the right figure of the same trials, for this run only (`ab1-480b3c9a36d6`, one build on both sides, 16 trials a scene, printed − right):

| Scene | Mean gain, right | Printed too short by | Slowest soldier's gain, right | Printed too short by |
| --- | ---: | ---: | ---: | ---: |
| `after_contact` | 483 m | 4 m | 476 m | 12 m |
| `after_contact_nostride` | 487 m | 3 m | 479 m | 10 m |
| `after_contact_vanilla` | 527 m | 4 m | 520 m | 15 m |
| `lull_ambush` | 206 m | 4 m | 198 m | 12 m |
| `lull_ambush_vanilla` | 259 m | 7 m | 253 m | 17 m |
| `lull_hidden` | 66 m | 3 m | 49 m | 10 m |

A single trial was off by 25 m too short to 11 m too long in the mean, depending on its lane, and by up to 36 m in the slowest soldier's gain. So the ranges per trial below hold some spread that no squad showed, and the slowest soldier was nearer the squad's mean than they say. For squads that stay in COMBAT, such as master's here, the size was not measured. Mended in `bench_combat_order.sqf`.

**The gain.** In the 150 s after the first contact ends:

| | Master | Hand-back | Plain Arma |
| --- | ---: | ---: | ---: |
| Mean distance gained, m | 205 (170–245) | **474** (457–498) | 505 |
| Slowest soldier's gain, m | 189 | 459 | 488 |
| Four or more walking, % of samples | 19 | **71** | 79 |
| Farthest from the leader at the end, m | 37 | 34 | 39 |
| Arma's alarm lapsed, s after contact | 30.5 | 30.4 | 29.9 |
| bCombat's order given back, s after contact | never in 15 of 16 | 47.3 (42.8–52.2), 16 of 16 | — |
| The same without long strides: mean gain, m | 212 | 477 | — |
| Without long strides: four or more walking, % | 21 | 74 | — |

The ranges are per trial. Every repeat agrees: per-repeat means of 200 to 212 m on master against 468 to 481 m. The one master trial whose leader read AWARE was a long stride caught at the sample, at 147 s. Long strides made no difference on this open ground (205 against 212 m). They were built for towns.

**The cost: a second ambush 80 s after the first contact.** The order went back at 46 to 47 s, so the ambush came about half a minute after it. Three riflemen (skill 0.3, aiming 0.15) open fire from 110 m, 35° right of the route. Each soldier gets a low barrier 4 m towards them, and can now be hurt. The scene runs for 45 s.

Master is pooled over four sides, the two A/B bases and both sides of the same-build control, for 64 trials. The hand-back is pooled over the main run and the replication, for 32 trials. The ranges are the side means.

| | Master (64) | Hand-back (32) | Plain Arma (96) |
| --- | ---: | ---: | ---: |
| Leader in COMBAT at the first shot | 64 of 64 | 0 of 32 | 0 of 96 |
| Standing at the first shot, of 6 | 3.2 (2.7–3.8) | 6.0 | 6.0 |
| Leader reads COMBAT, s | 0.26 (0.12–0.40) | 2.1 (1.9–2.2) | 2.2 |
| Half the squad down, s (median) | 1.0 (0.4) | 3.8 (2.8) | 4.8 |
| First round fired back, s | 5.3 (4.6–6.0) | 6.6 | 4.9 |
| Share of the first 10 s in an ambusher's view | 0.91 | 0.92 | 1.00 |
| Alive and out of view at the end | 1.0 | 0.6 | 0.1 |
| Dead of 6 | **2.7** (2.2–3.1) | **3.7** (3.25, 4.2) | 4.35 |
| Rounds fired by the squad | 105 (90–122) | 63 (42, 84) | 127 |
| Hits on the ambushers | **22.6** (16.9–26.5) | **2.8** (1.4, 4.3) | 6.3 |
| Distance gained before the ambush, m | 100 | 199 | 40 |

- **The ambush finds the squad as it would find a plain Arma squad.** Every soldier is standing in AWARE. The leader takes about 2 s longer to read COMBAT and the squad about 3 s longer to get down. These hold in both runs and in every repeat. They are outside the same-build control, which differed by 0.1 s and 0 soldiers.
- **Return fire is the clearest loss.** Hits on the ambushers fell from about 23 to about 3 in both runs. Master's sides ranged from 17 to 27, and the hand-back's were 1.4 and 4.3. Plain Arma, also caught standing, scored 6.3.
- **Deaths rose by about one in six, with wide uncertainty.** They rose by 2.0 in the main run (every repeat agreed) and by 0.1 in the replication. Master's own sides ranged from 2.2 to 3.1. The pilot (`ab1-d2b40321e70d`, 4 trials) gave 2.25 against 5.0. Plain Arma lost 4.35.
- **bCombat's soldiers shoot less than plain Arma's from AWARE**, 63 rounds against 127, and more of them end up out of view. They seem to take shelter instead of shooting. This was not traced further.

**A lull in a fight that is not over** (`lull_hidden`). Both opponents step behind a wall 150 m east and stay alive. Arma's alarm stayed up through the 80 s lull in every trial: 32 with the hand-back and 64 on master. No order went back, and the leader read COMBAT in every lull sample. bCombat behaves the same here by construction. The ambush outcomes in this scene still varied between runs: deaths 1.3 to 2.9 and hits 28 to 70 per side, with no difference in what bCombat did.

**Run-level noise.** Whole runs on this shared host differ by more than their four repeats suggest. In the main run, `lull_hidden` (no hand-back) differed between builds by 79 rounds and 42 hits, and the plain Arma scene (bCombat not involved) by 1.6 deaths. Both are outside that run's repeat ranges. The plain squad either walked on about 250 m or turned back about 100 m after the first contact. It turned back in 18 of 32 trials in the main run, and the split differed between sides in every run. So only differences that hold across runs count above: the readiness rows and the hits.

**Regression check** (`ab1-70f7803a9107`, 3 repeats). Neither scene can hand the order back:
- `bench_stride/stride_pause` sets its own COMBAT.
- In `bench_steady_travel/travel_ambush` the cover walks it measures end before the ambushers have been gone long enough.

Run health was clean. Cover walks in `travel_ambush` were unchanged: 11.0 against 10.5 walks, 88% against 92% reaching cover, and 0.36 against 0.33 of the walk spent still. `stride_pause` shifted in all three repeats: mean gain 54.8 → 49.0 m, gain after the opposition went 30.4 → 25.7 m, and time to the first metre after it went 5.8 → 7.5 s. Nothing in this change runs a command there, because no record exists. Read it as the same run-level noise unless a replication shows it again.

### Playtest

The maintainer played master with this merged on 24 December and accepted it, with no fault reported. These notes say what to set up and what to look for.

**Scene 1: after a fight.** In Eden, on open ground or a village edge, give an AI squad of six to eight a MOVE waypoint 600 m or more ahead, in AWARE. Put two or three enemy riflemen 150 to 200 m to one side of the route. Watch with Zeus or from a unit of your own within 1 km. When they open fire, the squad goes into COMBAT as before. Kill the enemy, or delete them in Zeus.

- **Expected:** for about 45 to 60 s the squad still moves as in COMBAT. Then it stands up and walks on in formation at its AWARE pace. With the setting off it keeps creeping in COMBAT.
- **Logs:** for an exact time, turn on **Enable Debug Logging** with **Debug Levels** `50`. The RPT shows `combat order returned group=…` or `combat order dropped group=… reason=…`.

**Scene 2: a lull in a fight that is not over.** As scene 1, but let the enemy live. In Zeus, move them 50 to 300 m behind a building or a wall so the squad cannot see them.

- **Expected:** the squad stays in COMBAT. Arma keeps its own alarm up for about six minutes while the squad knows a living enemy nearby.

**Scene 3: a second ambush.** As scene 1. About half a minute after the squad has stood up, use Zeus to place three enemy riflemen 100 to 150 m ahead and to one side, in combat mode RED. Play it once with the setting on and once with it off.

- **Expected:** compared with the setting off, the squad is caught standing. It takes about 2 s longer to get down and returns much less fire. Judge whether that feels fair for a squad that thought the fight was over.

**Signs it has gone wrong.**
- A squad stands up and walks while it is still being shot at, or while an enemy is in view. Try it with a sniper or a machine gun 300 to 400 m away and pauses of 20 to 40 s between bursts, and with a suppressed rifle at 150 m. The squad should keep COMBAT until about 45 s after the last round that passed close.
- A squad flips between COMBAT and AWARE every few seconds.
- A squad relaxes when the mission put it in COMBAT: Eden behaviour COMBAT, a COMBAT waypoint, or a script before contact.
- A player-led squad's behaviour changes.
- A squad holding a place, or one with a Hold, Guard or Sentry waypoint, relaxes.
- A soldier stands up in the middle of a cover move, a peek or a burst.
- After a mission script orders COMBAT once contact has begun, the squad relaxes. This is a [known limit](#change-as-built) and worth a note if a mission depends on it.

### Verification

On the mod of `9b23dc4`, before the [repair of 24 December](#repair-of-24-december-fire-the-quiet-time-did-not-see), which has its own evidence.

- **Tier 1.** `hemtt check` and `hemtt build --no-bin` pass.
- **Tier 2.** `python3 tools/run_tests.py self-test` passes.
- **Tier 3.** `python3 tools/run_tests.py --hc -j 4`: 92 of 93 tests passed with 0 script errors. `test_hc_locality` failed one assertion, "new destination and real progress", where a soldier back from the HC follows his leader's plan instead of a fresh `doMove`. It is one of the tests known to fail by turns.
  - **Alone,** `--hc -k test_hc_locality --repeat 10`, twice on each side: the branch passed 6 and 9 of 10 (15 of 20) and master `c95a855` 8 and 9 of 10 (17 of 20). Every failure included the same assertion.
  - **Why the change cannot be the cause.** Its fixture orders COMBAT itself, so bCombat never records an order there and the hand-back never acts.
  - **After the new HC test,** `--hc -k test_hc_combat_order,test_hc_locality --repeat 5` on one server each: `test_hc_combat_order` passed 5 of 5 and `test_hc_locality` 3 of 5, failing the same assertion. Over all 25 branch runs it passed 18 against master's 17 of 20. The difference is within chance.
- **New tests.** `test_combat_order` passed 10 of 10 and `test_hc_combat_order` 10 of 10 (`--repeat 10`), with no script errors. `test_settings_init` counts the new setting (87).

### Recommendation and next steps

**Corrected on 24 December: the "plain Arma" column above is not Arma's own soldier.** Up to v1.29 a soldier left out of bCombat still got a stop to fire from the danger fallback. Against Arma's own soldier, in fresh missions ([study](../research/true_arma_arms.md), 96 trials an arm): the hand-back gains 481 m in the 150 s after a fight against 205 m on v1.29 and 528 m for Arma, so 91% of Arma's pace and not 95%. Caught by the second ambush it hits the ambushers 2.3 times against 17.0 on v1.29 and 2.5 for Arma, and loses 3.9 of six against 2.7 and 4.9. The second ambush of this benchmark also ran on ground that had seen a fight, which sent part of the plain squads on a detour.

**Playtest it as built, with the setting on.** It does what it was for. After a fight, squads walk on at about 95% of plain Arma's pace instead of 40%. They stay in COMBAT through a lull while the enemy they saw is still alive nearby. What they give up is the readiness of a squad that is still in COMBAT a minute after the shooting stopped. A second ambush then finds them where Arma's own squads would be, standing and about 3 s slower to get down. They hit the ambushers about a tenth as often as on master, and lose about one more soldier in six.

What would change the recommendation:

- **The playtest finds squads too relaxed.** First, keep bCombat's order longer after a fight in which the squad was hit or lost a man. Neither happened in the benchmark's first contact, so this is untested. A longer quiet time for everybody is the blunt alternative. It moves the cost later and takes back pace.
- **bCombat's reaction from AWARE.** Caught standing, bCombat squads fired 63 rounds against plain Arma's 127, and hit 2.8 times against 6.3. That concerns every first contact in AWARE, not only the hand-back, and deserves its own study. Improving it would shrink this change's cost without holding COMBAT.
- **Towns.** The gain was measured on open ground. In towns COMBAT is slower still ([town study](../research/town_fluidity.md#how-long-squads-stay-in-combat)), so the gain is probably larger. That is not measured, and neither is the cost there.
- **Not measured.**
  - Night.
  - Larger groups.
  - A player watching from close by, since all runs used full detail with no player.

**The playtest build on current master.** On 24 December `claude/combat_handback_playtest` took master `cdf7d47` through `claude/route_planner_agent` at `b78c2b4`. No conflict touched the mod's code. The hand-back's release note moved from the released v1.29 to Unreleased. The full suite with a Headless Client passed 100 of 101 with no script errors, `test_hc_locality` included. The failure was G9 of `test_c3_hop_guards`, a jump of 1.4 m at the end of a hop under an `ATTACK`. Alone, 40 missions a build, G9 failed once on master and not here, and G8 of the same test failed twice on master and three times here. `test_combat_order` and `test_hc_combat_order` passed 3 of 3. The benchmarks above are from before that merge and were not repeated.

**Next action** — Branch `claude/combat_handback_playtest`, with the [repair](#repair-of-24-december-fire-the-quiet-time-did-not-see), is delivered to the coordinator for review and a playtest of the scenes above. If it is kept, compress the roadmap item to its outcome and move the open checks here.
