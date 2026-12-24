# Long strides in combat

[Movement fluidity](../decision_roadmap.md#movement-fluidity) · [Merged, released in v1.29](#integration-on-master), 22 December 2026 · Base `f65a95a` · Work `claude/combat_strides`, gameplay `2e68e9e`, `6a40580`, `99febf8` and `e687c6a`

## Decision and scope

The maintainer asked for v1.25's pace in COMBAT in dense towns, without v1.25's loss of moved waypoints. How often a squad is in COMBAT is a separate question.

A soldier who has stopped on an AI-led squad's MOVE route now plans his next stretch in AWARE and is put back in COMBAT as soon as the path arrives. He gets no movement order. [The study](../research/combat_strides.md) explains why this works, what else was tried and what it costs.

Unchanged: cover, contact and fire decisions, player-led squads, lone soldiers, every waypoint type except MOVE, and all group settings.

## Evidence before implementation

- **Confirmed** — In COMBAT Arma plans one short trip at a time, a median of 7 to 27 m for a leader and 6 to 15 m for a follower, then waits. Planned in AWARE, the leader's path runs on to the waypoint and the follower's to his place in formation. He keeps walking that path after he is back in COMBAT.
- **Confirmed** — Writing COMBAT over COMBAT does nothing, so the gain comes from the planning and not from being poked.
- **Confirmed** — `setCombatBehaviour` on one soldier does not pin him. A later order for the squad's behaviour reaches everybody. The one race is an order for AWARE that lands while he is planning, because it cannot be told apart from ours by looking at him alone.
- **Confirmed** — A soldier's `behaviour` is the stronger of two things: the behaviour he was ordered into, read with `combatBehaviour` on the soldier, and Arma's own alarm for his squad, read with `combatBehaviour` on the group. The alarm goes up in contact and lapses after about 28 s of quiet. An order stays. Under the alarm a soldier reads COMBAT whatever he was ordered, so planning in AWARE does nothing then.
- **Confirmed** — `CombatModeChanged` never fired for a change of behaviour. So the restore asks the squadmates.

## What was built

| Situation | Result | Reason |
| --- | --- | --- |
| Follower standing still away from his place in formation | Plans his way there in AWARE, walks it in COMBAT | The case this is for |
| Leader stopped a moment ago | Left to Arma | His stops are what lets the squad catch up |
| Leader has stood on the spot for 20 s | Plans the route ahead in AWARE, walks it in COMBAT | Cuts the long stops short |
| Suppression above 25, a shot in the last three seconds, an attack focus or a usable view of his target | No planning | The fight comes first |
| Arma has alarmed the squad | No planning until the alarm lapses | It would change nothing, and the restore would turn a temporary COMBAT into a lasting one |
| Waypoint moved, deleted or changed to HOLD | Nothing to undo | The waypoint was never copied |
| Plan leads anywhere else than the live waypoint | No planning | Somebody else gave that order |
| Squad ordered into AWARE or STEALTH while he plans | The order wins | One squadmate always stays in COMBAT to show it |
| Soldier changes machine while planning | The new owner puts him right | The departing machine raises `bcombat_strideLeft` |

[`lib/stride.sqf`](../../addons/main/lib/stride.sqf) holds all of it. [Maintenance](../../addons/main/lib/maintenance.sqf) asks last in its pass, after pursuit, halt, contact and initiative, because those read the soldier's behaviour. While the setting is on it replaces the [formation refresh](movement_fluidity.md). [Command ownership](../command_ownership.md#22-outside-the-task-registry-side-systems) lists the guards and the release.

**Settings.** **Long Strides in Combat** (`bcombat_allow_long_strides`, on) under Cover & Stance, and **Long Strides Leader Pause** (`bcombat_stride_leader_pause`, 20 s, 10 to 30) in the Advanced menu. The range was 0 to 60 during the study and the playtest. The maintainer narrowed it on 22 December and kept 20 s.

**Spread.** Nobody measures it and nobody is called back. The first version (`2e68e9e`) made the leader wait while a man was more than 25 m behind. The maintainer preferred spread to come out of the walking itself, with something like 100 m as the point where the approach would come into question. What is left is one limit on a stop Arma makes anyway.

**Order history.** This needs none, because it gives no order. Of the approaches that do give one, a single record of bCombat's own move, checked against the live waypoint, was enough. No case needed a stack.

## Results

[Full tables and method](../research/combat_strides.md#confirmation).

| Quiet travel in COMBAT, 72 squads each | v1.25 | Combined | 20 s, default | 12 s |
| --- | ---: | ---: | ---: | ---: |
| Mean gain in 150 s, m | 114 | 55 | 117 | 158 |
| Farthest from the leader, m | 105 | 43 | 51 | 92 |
| The same after a 400 s march, m (24 squads) | 268 | 47 | 86 | 118 |
| Leaders on the moved waypoint, % | 0 | 100 | 100 | 100 |
| Passages through walls per squad in 200 s | 0.2 | 0.3 | 1.1 | 1.9 |

**Why 20 s.** It matches v1.25's pace, which was the request, and stays under the rough 100 m mark in town and on the march. At 12 s squads are faster and stretch to about that mark or past it.

**Contact.** Exposure and shots show no clear change. Movement in contact was 3.7 points lower at 20 s, with an interval that includes zero (−7.7 to 0.4). Once the opponents are gone, four or more men move 42% of the time against 25%.

**Known costs**

- Followers go through more house walls. Arma's rough long paths do it, and in COMBAT it seldom corrects them. The best fix tried removed about a third and needs a personal order, so it is [left out](../research/combat_strides.md#through-walls). The maintainer is not bothered by the passages (22 December 2026), so no fix is planned.
- After a deleted waypoint men finish the path they are on, as every squad in AWARE already does. 10 of 42 stopped within 70 s, against 20 of 42 on the combined build.

**Automated checks on `99febf8`.** Tier 1 and 2 pass. Tier 3 with a headless client: 87 of 88 passed with no script errors, and `test_hc_locality` passed. `test_attack_cover` K2 failed. It also fails now and then on untouched `f65a95a` (3 of 16 runs there and 2 of 16 here). Settings, long strides and formation refresh passed again on `e687c6a`, which only changes the default.

Two other tests were compared with the untouched build after single failures. `test_cover_launch_waypoints` fails on both when it starts under heavy load. `test_c3_hop_guards` G8 failed in 7 of 81 runs here and 1 of 80 there. Its soldier is alone and in AWARE, where strides stop at their first checks, and [an earlier record](peek_ownership.md) has the same failure. It stays an open item.

## Integration on master

**22 December 2026 · merged, unreleased.** The maintainer asked for one build with long strides and [voluntary positioning](voluntary_positioning_synthesis.md#integration-on-master), played it, reported that it plays well and accepted both changes. `claude/positioning_strides_playtest` at `0f287bd` merged `dab6cb5` into `9c64f6f`. Merge `8b239cc` brought it into master. v1.28 remains the last release.

**What changed in the merge.** The positioning build had folded halt, contact and initiative into `bcombat_fnc_try_combat_actions`. Its combat block is unchanged. The stride request is the last statement of that block, after the restart for a soldier without a command. The formation refresh yields while the setting is on.

**The two do not compete for a soldier.** Strides need a MOVE waypoint, a MOVE command and no alarm. A free voluntary trip needs no active waypoint, an empty command and a fresh personal sighting. A transfer between holds runs under a bCombat claim, which strides refuse.

**Checks.** On `0f287bd`: HEMTT check and build, harness self-test and the full suite with a Headless Client passed, 89 of 89 with no script errors and locality passing. `addons/` and `tools/` on master match that revision exactly, and a build of master gives the same PBO, SHA-256 `86d4d99bed716a895b114b40c67c1c7680818d4aa295fb7dc7769cc352327429`. The coordinator's [review](../workpad/long_strides.md) repeated the hop guard case that had failed more often on this branch. On dev2 it failed 3 of 96 times on the base and 1 of 96 with strides, so it is a timing-sensitive test.

**Not checked.** No automated scene exercises both changes on one soldier in sequence, such as a release from a hold under a live waypoint followed by a stride. The human playtest is the only evidence for the combination.

## Remaining work

- [x] Playtest. The maintainer played it combined with voluntary positioning and accepted it. See [integration](#integration-on-master).
- [x] Default pause. The maintainer keeps 20 s for now, adjustable from 10 to 30 s.
- [ ] Watch in ordinary play: a waypoint deleted on the way, men through house walls, squads stretched past 100 m and any flicker of stance as a soldier starts.
- [ ] Measure how long Arma's alarm lasts while a living enemy stays out of sight. It sets how soon after a fight strides begin.
- [ ] Dedicated server with a real headless client handover during a march. The locality tests cover the hand-back, not a long mission.
- [x] The formation refresh stays. Strides replace it while on, so the default build no longer renews a follower's order behind a moving leader, which v1.28 did in COMBAT including during contact. The maintainer decided on 22 December to keep the code and try it during contact, where strides cannot act. `bench_stride` hooks it and `test_formation_refresh` also covers `bcombat_fnc_formation_engaged`, which strides use.
