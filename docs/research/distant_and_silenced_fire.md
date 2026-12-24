# Fire from far away, and fire from a silenced weapon

[Research queue](README.md) · Last updated 24 December 2026 · Read at `3807f2d4` (`origin/master`) · Study by reading, no Arma run, no code changed

## Answer

**The soldier who is shot at reacts at any range. His squad mostly does not.** A near miss suppresses him, puts him down and can send him to cover, from 600 m or from a silenced rifle alike. What is missing is the rest of the squad, and any answer to the shooter.

- **A squad in AWARE is seldom raised to COMBAT by near misses, at any range.** Beyond 250 m the code forbids it. Below 250 m a second gate, scaled by skill, stops most of them too. Read alone, the code lets the others walk on. *Measured since, 24 December: that holds for bCombat's order. Arma's own alarm rises at the first near miss, in 81 of 81 squads, and lapses 9 to 15 s after the last round when the leader has not learned the shooter ([alarm study](combat_alarm.md#near-misses-again-24-december)). So the squad is in COMBAT while rounds pass and for a quarter of a minute after, and walks on in the pauses.*
- **A SAFE squad reacts less to the louder shot.** If it hears the rifle from 250 m to about 450 m it goes to AWARE, and the near miss that follows then finds no SAFE squad to startle. If it hears nothing (a silencer, or 600 m) the same near miss raises COMBAT.
- **Nobody is told to look toward a shooter he has not placed.** bCombat knows the direction for ten seconds and uses it only to choose cover.
- **A silencer forbids return fire and support fire even when the shooter stands in plain view.** The rule is from 2014, when the shot itself gave the shooter away. That is no longer so.
- **A covered soldier's hold ends after 4 to 6 quiet seconds** if he does not know the shooter. A sniper who fires every ten seconds can find him leaving cover between shots. A round that hits him does not restart that clock.

No test covers any of this with a real enemy beyond 250 m. How often it shows in play is not known: Arma has reactions of its own, which reading cannot see.

## Question and scope

What does a bCombat soldier, and his squad, not notice or not do when the fire comes from beyond 250 m, or from a suppressed weapon? The question came from a review of the unmerged combat hand-back, whose quiet clock was restarted only by near fire and heard shots. This looks for the same kind of blind spot on master. That repair is not covered here.

**How to read this.** "Read" means the code says so. "Inferred" means it follows from the code together with something not checked. "Open" means only Arma can tell. Numbers are shipped defaults. Penalties and bearing limits were worked out from the formulas, not measured. Hearing ranges come from the base game's magazine speeds.

## Four gates that explain most of it

**1. The 250 m distance** (`bcombat_danger_distance`). [`bcombat_fnc_danger`](../../addons/main/lib/hearing.sqf) orders COMBAT only if the enemy is nearer than this, or if no enemy is named. It measures to where the shooter *really* is, even if the soldier has no idea.

**2. The penalty above 5.** [`bcombat_fnc_bullet_incoming`](../../addons/main/lib/suppression.sqf) calls `danger` only if the near miss costs more than 5. The cost is multiplied by `1 - skill` and by cover (0.55 behind hard cover, 0.85 behind soft). This is how close a round must pass, on level ground, from a shooter the soldier does not know:

| Skill | From the front | From the side | From behind |
| --- | --- | --- | --- |
| 0.2, in the open | 1.8 m | 6 m | 6 m |
| 0.35, in the open | 1.0 m | 2.6 m | 6 m |
| 0.5, in the open | 0.3 m | 0.9 m | 2.6 m |
| 0.5, hard cover | never | never | never |
| 0.6, in the open | never | 0.3 m | 0.9 m |
| 0.7 and up | never | never | never |

A shooter above the soldier raises the cost, at most to double.

**3. Hearing** ([`bcombat_fnc_eh_fired`](../../addons/main/lib/event_handlers.sqf), [`bcombat_fnc_soundalert`](../../addons/main/lib/hearing.sqf)). A shot is heard out to half its muzzle speed in metres, at most once a second a shooter. A silenced weapon, or a round at 360 m/s or slower, is not heard at all.

| Weapon | Heard to |
| --- | --- |
| 6.5 mm rifle | 400 m |
| 6.5 mm belt | 412 to 460 m |
| 7.62 mm | 415 to 430 m |
| 5.56 mm | 460 m |
| .408 and 12.7 mm rifles | 410 to 530 m |
| 9 mm | 185 to 205 m |
| .45 submachine gun (280 m/s) | never, even without a silencer |

So nothing in the base game's infantry weapons is heard at 600 m.

**4. The silencer check** (`bcombat_fnc_weapon_is_silenced`). Yes or no, from the muzzle item or the ammunition. It blocks hearing, return fire to a near miss, squad support fire and the confirmation of a visible contact.

There is a fifth gate, by intent: beyond 1,250 m from the nearest player ("Detail LOD Distance") near misses are ignored altogether. It is measured from the *soldier* to the player. A player who snipes from further than that gets no bCombat reaction to his near misses, unless another player is nearer.

## The reactions, one by one

"Any" means that neither range nor silencer stops it, within the detail distance.

| Reaction | What triggers it | Where it stops | Where | How the gate reads |
| --- | --- | --- | --- | --- |
| **SAFE squad to AWARE** | Its leader hears a shot | Out of hearing, silenced, or shooter already well known | `hearing_leader`, `hearing.sqf` | Deliberate. The setting says "unsuppressed gunshots" |
| **Squad to COMBAT, shot heard** | Its leader hears a shot | 250 m | `hearing_leader`, `danger` | Deliberate. "Combat Escalation Distance", since 2014 |
| **SAFE squad to COMBAT, near miss** | A near miss while the leader is SAFE | Any range. Stops when the squad is already AWARE | `react_safe_ambush`, `suppression.sqf` | No distance is deliberate or at least old. Losing it to a shot just heard reads as oversight |
| **AWARE squad to COMBAT, near miss** | Penalty above 5 | 250 m, and gate 2 at any range | `bullet_incoming`, `danger` | Oversight. The setting speaks of "a heard gunshot or spotted threat", not of a round passing |
| **Squad to COMBAT, hit** | A hit | 250 m on the direct path. No limit on the danger queue's path, for skill below about 0.65 | `eh_hit`; `process_danger_queue`, `fsm.sqf` | Oversight. Two paths, two answers |
| **Squad to COMBAT, squadmate down or first sighting** | Danger queue | No limit for skill below 0.8 | `process_danger_queue` | Skill limit deliberate: "Keep exactly that". No distance limit, though the setting names "spotted threat" |
| **Alerting squadmates** | A heard shot, a SAFE ambush, a casualty | Hearing range. A near miss alerts nobody in an AWARE squad | `soundalert`, `react_safe_ambush` | Reads as oversight for the AWARE squad |
| **Suppression** | A near miss | Any | `bullet_incoming` | Deliberate. The danger queue's own distance does not apply |
| **Recovery from suppression** | Time | Any. An unplaced shooter gives the ordinary rate | `suppression_recovery_factor`, `suppression.sqf` | Deliberate: perceived threats only |
| **Stance** | A near miss | Any. Beyond 250 m the first one asks for 5 s prone in place of 5 to 10, and none if running | `bullet_incoming`, `stance_set` | Reads as deliberate (a milder start), without a comment. From 2014 |
| **Leader's crouch at a shot** | A heard shot | Hearing range, silenced | `hearing_leader` | Deliberate |
| **Cover away from the fire** | Near miss or hit | Any, but the bearing must be good to about 11°. At 300 m and more, skill 0.45 is needed; at 80 m any will do | `fire_bearing_record`, `geometry.sqf`; `cover_anchor`, `utility.sqf` | Deliberate and recorded as a known limit |
| **Return fire, near miss** | The soldier sees the shooter and has him placed | Silenced. Beyond weapon range. Bursts at one he cannot see: 50 to 300 m | `react_return_fire`, `suppression.sqf` | Range: setting. Silencer: left over from 2014 |
| **Return fire, hit** | The same | Weapon range is not checked here. A silencer does not stop it | `eh_hit` | Disagrees with the near miss |
| **Squad support fire** | The victim has the shooter placed and a helper sees him | Silenced. Helper over 500 m from the enemy or 250 m from the victim | `react_watch_six`, `suppression.sqf` | Range: settings. Silencer: left over from 2014 |
| **Turning to look** | Nothing | Never happens for an unplaced shooter | (none) | A gap, noted once before |
| **Knowing the shooter** | Arma's own senses. bCombat confirms a sighting only | Confirmation: 150 m, never a silenced enemy | `reveal`, `geometry.sqf` | Not revealing is deliberate. Leaving out a *seen* silenced enemy is left over |
| **Scouts sent to the sound** | A heard shot from out of view | 250 m, silenced | `hearing_leader` | Deliberate, setting |
| **Smoke** | He saw the enemy within the last second | 75 to 250 m, never against an unseen shooter | `smoke_fix`, `grenades.sqf` | Deliberate: "An exposed soldier who has just seen the shooter may choose smoke" |
| **End of a cover hold** | 4 to 6 s without a near miss, and no fresh *knowledge* of an enemy | An unplaced shooter is never fresh, so only the quiet seconds count | `cover_exit_reason`, `task.sqf` | Deliberate in part: a test asserts that a bearing alone does not keep a hold. The effect under slow fire is not discussed |
| **Return to the route** | Hold over | The same clock | `cover_exit_reason` | As above |
| **Cover at a halt, initiative, grenades** | COMBAT, and a known enemy | None for an unplaced shooter. None in AWARE | `maintenance_tick`, `maintenance.sqf`; `halt.sqf` | COMBAT: cost and mission respect. Knowledge: deliberate |

### Clocks that do not hear a hit

`bcombat_suppression_time` is set by near misses only. A hit sets `bcombat_last_hit`. As far as is known a round that hits gives no near miss (one sample, open). These places read the first clock and not the second, so a hit does not count as fire for them:

- the quiet window in `cover_exit_reason`
- `initiative_last_activity`
- `halt_block`, the check "under fire"
- `cover_attack_choice` and `cover_reassess`

`contact.sqf`, `voluntary.sqf` and `position.sqf` read both. The hit still raises suppression, which holds a soldier in cover while it is above 25, so the fault is partly hidden. This is the closest relative on master of the fault that prompted this study.

## Scenarios

Marks: **[r]** read, **[i]** inferred, **[?]** open. All squads are AI-led and within the detail distance. Group behaviour is not locked by the mission.

**Alarm and order.** Arma has an alarm of its own, which also makes a squad read as COMBAT. The [study on the hand-back branch](#sources) found that near misses from 120 m raised it in 2 of 9 squads, a hit in 9 of 9 and shots heard from 250 m in none of 9. It lapsed 9 to 14 s after the last round. A COMBAT *order* from bCombat, once given, stays for good on master. While the alarm is up, `danger` gives no order, so a squad can fall back to AWARE afterwards **[i]**.

### A rifle at 300, 400 and 600 m

**Squad SAFE, on a MOVE route**

| Step | 300 m | 400 m | 600 m |
| --- | --- | --- | --- |
| Shot fired | Heard. SAFE to AWARE, leader crouches, all more alert **[r]** | 5.56 and 7.62 mm: just heard, as at 300 m. 6.5 mm: at the very edge **[r]** | Not heard **[r]** |
| Round passes | Squad already AWARE, so no ambush reaction **[i]**: needs `behaviour` to read AWARE by then **[?]** | The same if it was heard, or else as at 600 m | Ambush reaction: COMBAT, 50 suppression to the man, 50 alertness to the rest **[r]** |
| The man shot at | Suppressed, prone for about 5 s if not running, may go to cover **[r]** | The same. Skill below 0.45: looks only 5 m around for cover **[r]** | The same |
| The others | No order. They go on along the route in AWARE **[i]**. Arma may drop or stop them **[?]** | The same | In COMBAT, moving in Arma's bounds **[i]** |
| When it ends | Man: 15 to 30 s after his last near miss **[r]** | The same | COMBAT stays **[r]** |

**Squad AWARE.** The shot adds a little alertness at 300 m, next to nothing at 400 m, nothing at 600 m. Near misses put single men down. No COMBAT order at any of the three ranges **[r]**. The squad goes on unless Arma stops it **[?]**.

**Squad already in COMBAT.** Maintenance runs, so formation renewal and long strides are allowed **[r]**. Cover at a halt and initiative still need a known enemy **[r]**. Return fire waits until somebody sees the shooter. At 400 and 600 m the soldier's weapon range decides **[r]**, and a burst at an enemy out of view is not allowed beyond 300 m **[r]**. An [earlier study](unseen_suppress.md) found that such bursts mostly fire no round anyway.

**On the route or halted.** A soldier on an ordinary MOVE route may break off for cover, then rejoins. A strict personal order keeps him going **[r]**. A halted AWARE squad gets no halt cover, because that needs COMBAT **[r]**. It stays where it stands, and each man reacts only to his own near misses **[r]**.

**A hit in place of a near miss.** The hit man takes cover if his bearing is good enough. The direct COMBAT order is refused beyond 250 m **[r]**. The danger queue then gives it anyway for skill below about 0.65 **[r]**, if Arma reports the hit there at that distance **[?]**, and if Arma's alarm is not already up **[i]**. A man killed does the same through his squadmates, for skill below 0.8 **[r]**.

### A machine gun at the same ranges

The gates are the same: apart from the silencer, nothing depends on the weapon that shoots **[r]**. The differences:

- It is heard slightly further, to 412 to 460 m, still not at 600 m **[r]**.
- It is reported once a second at most, so a burst does not sound worse than single shots **[r]**.
- Near misses come faster. Suppression climbs, and the prone time is renewed for as long as the fire lasts **[r]**.
- More rounds mean more chances for one to pass close enough for gate 2. Beyond 250 m that changes nothing **[r]**.
- A pause of 4 to 6 s does not free a man whose suppression is still above 25 **[r]**. So the early leaving from cover is a sniper's problem more than a machine gunner's **[i]**.

### A suppressed rifle at 80 and 200 m

| Step | 80 m | 200 m |
| --- | --- | --- |
| Shot fired | Nothing: no alertness, no crouch, no scouts **[r]** | The same |
| First near miss, squad SAFE | COMBAT and ambush reaction **[r]** | The same |
| First near miss, squad AWARE | COMBAT only if gate 2 passes. At skill 0.5 that is a round within 0.3 m from the front or 2.6 m from behind **[r]** | The same |
| Hit, squad AWARE | COMBAT is ordered **[r]** unless Arma's alarm got there first **[?]** | The same |
| Cover | On the right side, any skill **[r]** | On the right side from skill 0.24 **[r]** |
| Looking for him | No order **[r]**. Arma may turn them **[?]** | The same |
| Shooter in plain view, near miss | bCombat orders no return fire and no support fire **[r]**. Arma's own soldier may still shoot **[?]** | The same |
| Shooter in plain view, hit | Return fire is allowed **[r]** | The same |

That a hidden silenced shooter stays unknown at 40 to 200 m was measured earlier ([checkpoint record](../checkpoint_roadmap_2026_12.md)).

### Behind hard cover or in the open

- **In the open:** full suppression. The man looks for cover if the bearing or his knowledge allows.
- **Behind hard cover:** just over half the suppression. At skill 0.5 no near miss from level ground ever raises the squad **[r]**. He can stay where he is. Rounds that strike the cover may not count as near misses at all **[?]**.
- **Leaving it:** after the minimum hold, 4 to 6 s without a near miss and suppression at 25 or less, the hold ends with "threat lost" **[r]**. A shot every 3 s keeps him there. A shot every 10 s does not **[i]**. In a halt hold he may stay longer for a *known* enemy only **[r]**.

**Does anyone lie down for good?** Not by this code. Each near miss adds up to 10 s prone. Then he crouches, and he is free again 15 to 30 s after the last one **[r]**. A steady shooter can hold him down for as long as he fires. That reads as intended.

## What a player would see as wrong

1. **The patrol walks on under sniper fire.** An AWARE squad, or a SAFE one that heard the rifle, is shot at from 300 m or more. One man drops, the rest keep going. It ranks first because it is common, plain to see, and strips the whole squad of its fighting behaviour.
2. **Nobody deals with the silenced shooter, even in plain view.** No one is told to turn, and bCombat's return and support fire are forbidden. Players use silencers a great deal, and at 80 m it looks blind. How bad it is depends on what Arma does alone.
3. **The man gets up between shots.** Under slow fire from a shooter he cannot see, he leaves good cover after 4 to 6 s and walks into the next round.
4. **The nearer, louder rifle gets the weaker reaction.** A SAFE squad goes to COMBAT for a shot from 600 m and only to AWARE for one from 300 m. Strange, but a player would have to compare the two.
5. **Poor soldiers do not run from distant fire.** Below skill 0.45 at 300 m they look only 5 m around. It can pass for confusion.
6. **A player beyond 1,250 m shoots at soldiers who ignore his near misses.** Rare, and the cost saving is deliberate.

## Where the texts promise more than the code

| Text | Code |
| --- | --- |
| "Maximum distance to a heard gunshot or spotted threat that escalates an AI-led SAFE or AWARE group into COMBAT behaviour." (Combat Escalation Distance) | A spotted threat has no limit. Near misses and hits have it, and are not named. The SAFE ambush ignores it |
| "Allow soldiers taking incoming fire with line of sight to pause and return direct fire immediately" (Immediate Return Fire) | Not if the shooter's weapon is silenced |
| "Allow squadmates who can see the shooter to open return fire when another member of their group comes under fire." (Squad Mutual Support Fire) | Not if silenced. The man under fire must also have placed him |
| "Alert AI group leaders to nearby unsuppressed gunshots and grenade explosions, escalating SAFE/AWARE groups" (Enhanced Gunshot & Grenade Hearing) | An AWARE squad is escalated within 250 m only |
| "Requires a fresh personal sighting and current visibility." (Confirm Visible Contacts) | Also an unsilenced weapon, and 150 m |
| "Alertness for squadmates of a soldier fired upon while the group is in SAFE behaviour." (SAFE Ambush Alertness) | Skipped if the squad heard the shot first |
| "A soldier can return fire or help a squadmate who's taking fire." (features.txt) | Not against a silencer |

## What the tests cover

| Gate | Covered by | Real enemy at a real distance? |
| --- | --- | --- |
| 250 m, heard shot | `test_mp_hearing`, live fire at 120 m | Yes, inside the gate only |
| 250 m, near miss or hit | `test_mission_compat` at 50 m; `test_mp_hearing` with a null enemy | No. A null enemy skips the gate |
| Penalty above 5 for an AWARE squad | None | No |
| SAFE ambush | `test_mission_compat`, called directly at 50 m | No. The order "heard, then passed" never happens |
| Hearing fades with range | `test_alertness`, one point at 360 m with the range forced to 450 | Alertness only, not behaviour |
| Near-miss sensor | `test_bullet_sensor`, live rounds from 35 m | Yes, short range |
| Milder first stance beyond 250 m | None | No |
| Fire bearing and cover | `test_fire_bearing`, live rounds from hidden silenced shooters at about 100 m; `bench_fire_bearing` at 100 and 250 m | Yes. Cover only, not behaviour or return fire |
| Silencer, return and support fire | `test_t9_suppression` and `test_lof_safety` always pass "not silenced"; `test_tasks` checks the detection | No |
| Silencer, confirming a contact | None | No |
| Bursts to 300 m | None at the limit | No |
| Hold under slow fire, hits on the quiet clock | None. `test_fire_bearing` asserts that a bearing alone does not keep a hold | No |

**The pattern:** the tests cover each part at short range. No test asks what the squad does when the shooter is far away or silenced.

## What I would change, and what not

No fix is designed here. Each line says what would have to be shown.

**Worth changing**

- **Let a near miss or a hit raise the squad at any distance.** Show an AWARE patrol at 300, 400 and 600 m that stops walking on, and the pace in towns afterwards. COMBAT slows a squad and is never given back on master, so this should wait for the hand-back.
- **Take the skill out of that decision, or loosen it.** Show how often squads of skill 0.5 and 0.7 are raised, and that a stray round does not raise everyone.
- **Let the ambush reaction follow a shot the squad has just heard.** Show the same SAFE squad at 300 and 600 m reacting alike.
- **Drop the silencer rule where the soldier sees the shooter and has him placed.** Show rounds returned with and without a silencer, and that a *hidden* silenced shooter still draws none.
- **Count hits in the quiet clocks.** Show a covered man who is hit staying as long as one who is missed.
- **Look toward the fire bearing.** Show that he sees the shooter sooner, turns no faster than a player would, and does not turn out of cover to do it.
- **Hold longer under slow fire from an unplaced shooter.** Show fewer exposures against a shot every 10 s, and squads that still get going again.
- **Correct the setting texts.** Needs only a reading.

**Leave alone**

- Do not reveal the shooter from a near miss. The soldier has not perceived him.
- Do not fire at a bearing. The point is a direction, not a place.
- Do not throw smoke at an unseen shooter.
- Do not make silenced shots heard at range, or raise COMBAT for every shot heard beyond 250 m. Distant fights would set off the whole map.
- Do not remove the detail distance. It pays for the rest.

## What reading could not settle

Probes, in the order I would run them:

1. **Walking on.** AWARE and SAFE squads on a MOVE route, live rifle at 300, 400 and 600 m, with and without bCombat. Log order, alarm, stance and ground gained. Log which comes first, the heard shot or the near miss, and what `behaviour` reads then.
2. **The silenced shooter in plain view,** at 80 and 200 m, against the same rifle without a silencer. Count rounds returned and the time to turn, with and without bCombat.
3. **What a hit delivers at 300 m.** Does the man get a near miss too? Do hit and casualty reach the danger queue? Who raises COMBAT, the order or the alarm?
4. **The slow sniper.** One shot every 5, 10 and 15 s at a man in cover. When does he leave, and with what reason?
5. **What Arma does alone** after near misses from an unplaced shooter: turning, stopping, going prone, and what `targetKnowledge` holds.
6. **How near misses score.** The spread of penalties at skill 0.35, 0.5 and 0.7 in ordinary fights, to see how often gate 2 opens.
7. **Subsonic rounds and rounds that strike cover.** Do they give a near miss?
8. **A shooter beyond 1,250 m** from his targets, as the only player.

One thing these may explain. The hand-back study saw no squad get bCombat's order from near misses at 120 m, skill 0.5, and gave no reason. Gate 2 would do it **[i]**.

## Sources

- Code and settings at `3807f2d4`: `hearing.sqf`, `event_handlers.sqf`, `suppression.sqf`, `fsm.sqf`, `geometry.sqf`, `utility.sqf`, `task.sqf`, `halt.sqf`, `initiative.sqf`, `grenades.sqf`, `maintenance.sqf`, `config.sqf`.
- Magazine speeds from the base game's `weapons_f` configuration. Muzzle items were not listed.
- `docs/research/combat_alarm.md` on the unmerged branch `claude/combat_handback` (`28bd50b8`), for Arma's alarm.
- [First contact](first_contact.md), [bursts at an enemy out of view](unseen_suppress.md), [towns](town_fluidity.md), [command ownership](../command_ownership.md) and the [checkpoint record](../checkpoint_roadmap_2026_12.md).
- The [gameplay modernisation plan](../gameplay_modernisation_roadmap.md) already asked: "Revisit the silencer veto on scripted return fire when the observer already sees the shooter clearly."
