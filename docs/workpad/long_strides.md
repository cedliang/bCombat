# Long strides: review and fit

22 December 2026 · [Coordinator desk](README.md) · [Movement fluidity](../decision_roadmap.md#movement-fluidity)

**Accepted and merged in `8b239cc` on 22 December, together with voluntary positioning. Unreleased.** The maintainer played the combined build and found that it plays well. The [plan](../plans/long_strides.md#integration-on-master) has the integration record. This note keeps the coordinator's review from before the merge, the costs to watch and the decisions still waiting. The town movement thread delivered the work and has finished. Its claude.ai project is being retired.

| | |
| --- | --- |
| Branch | `origin/claude/combat_strides` at `dab6cb5`. Gameplay is `e687c6a`. The two later commits change documentation only. |
| Base | `f65a95a`, the combined playtest build. It is not in master. |
| Kit | `bCombat-long-strides-e687c6a.zip`, unsigned, in the project library. PBO SHA-256 `4f00c7a472e602af6d27b08590586d1197dfdc4ac8b3b96be813186b7b2a4c32`. A fresh build of `e687c6a` on dev2 has the same hash. |
| Read | [Plan](../plans/long_strides.md), then the [study](../research/combat_strides.md) and the [v1.25 comparison](../research/town_fluidity.md) |

```sh
git fetch --no-tags --no-prune origin claude/combat_strides:refs/remotes/origin/claude/combat_strides
git show origin/claude/combat_strides:docs/plans/long_strides.md
git diff f65a95a e687c6a -- addons tools
```

## What it does

In COMBAT Arma plans one short trip to the next cover and then waits. A path planned while the soldier reads AWARE runs to the waypoint, or to his place in formation, and he keeps walking it after he reads COMBAT again. So a soldier who has stopped on an AI-led squad's MOVE route is set to AWARE for about a quarter of a second, at most one, and then put back. Nobody gets a movement order, so a moved waypoint has nothing to undo. Followers do it whenever maintenance finds them standing. The leader does it once he has stood for 20 s.

On twelve Altis street routes with nobody to fight, 72 squads per build: four or more of six moving rose from 6% of the time on the base to 45% (v1.25 23%), mean gain in 150 s from 55 to 117 m (v1.25 114 m), with squads half as spread as v1.25 and every leader taking a moved waypoint (v1.25 none).

## Where it acts and where it cannot

**It acts only on a squad ordered into COMBAT whose engine alarm has lapsed.** A soldier's `behaviour` is the stronger of his ordered behaviour and Arma's own alarm for the squad. Under the alarm he reads COMBAT whatever he is ordered, so the borrowed AWARE changes nothing. This is how the engine works. No guard can be relaxed to change it.

- **It restores travel between and after fights.** bCombat orders COMBAT on incoming fire and nearby shots (`suppression.sqf`, `hearing.sqf`) and never gives it back. Most squads that have been shot at qualify once the alarm lapses.
- **It leaves the stalled assault as it was.** The [attackers standing on a live route](positioning_playtest.md#the-next-concrete-experiment) still knew of defenders. Contact played the same with and without strides in the study. That decision stays open.
- **Verify.** The study ended contact by deleting the opponents, and the alarm lapsed about 28 s later. How long it lasts while a living enemy stays out of sight is unmeasured. That sets how soon after a real fight strides start. A small VR probe would settle it.

## Review at `e687c6a`

**Read and found sound**

- **Permissions.** `bcombat_fnc_can_stride` needs the setting, a MOVE command under a MOVE waypoint, a soldier standing still, an ordered COMBAT without the alarm, a local AI-led group, `AUTOCOMBAT`, `PATH` and `MOVE` enabled, no forced speed, suppression at most 25, no bCombat movement claim and no engagement. The leader's plan must end on the live waypoint. A follower's must be a formation place more than 3 m away.
- **One writer.** Maintenance asks last in its pass. The formation refresh is off while the setting is on. The old restart needs an empty command and strides need MOVE.
- **Giving it back.** COMBAT returns only if he still reads the borrowed AWARE and a squadmate still shows COMBAT. One squadmate always stays in COMBAT as that witness, so an order for the squad during the window wins. A soldier who changes machine is put right by the new owner.
- **Tests.** `test_long_strides` asserts each guard, that no order is given, AWARE and STEALTH orders and an alarm during the window, a death, a waypoint edit, a pair taking turns and a lone soldier never planning. `test_hc_long_strides` covers the hand-off.
- **Records.** Command ownership, settings descriptions, readme and changelog are updated on the branch.
- **Coverage of the last full run.** Gameplay after the full HC run on `99febf8` differs by one default, the leader pause (12 to 20 s).

**Not rerun by the coordinator.** The thread reports HEMTT and self-test passing and 87 of 88 with HC on `99febf8`, zero script errors and locality passing. `test_attack_cover` K2 failed, at about the base's own rate (3 of 16 there, 2 of 16 here). Run all three tiers again on whatever is integrated.

**The G8 hop guard is a timing-sensitive test, not a strides regression.** The thread saw G8 of `test_c3_hop_guards` fail 7 of 81 runs against 1 of 80 on the base. Those were paired runs on earlier revisions with the base always launched first. G8 polls for a sprint and plans an angled hop at once. `bcombat_fnc_hop_can_join` refuses when the soldier is already too fast for the turn, so a late poll on a loaded host fails it. Its soldier is alone in AWARE, where strides exit at their first check. Repeated on dev2 with `python3 tools/run_tests.py --no-build -k c3_hop_guards --repeat 48`, both builds at once:

| Launched first | Base `f65a95a` | Strides `e687c6a` |
| --- | ---: | ---: |
| Strides | 1 of 48 | 1 of 48 |
| Base | 2 of 48 | 0 of 48 |

That is 3 of 96 on the base and 1 of 96 with strides. Every one was `no room to blend` at the plan. Loosen the test's timing when someone next works on hops. It does not block this branch.

**Costs to keep in view**

- **A mission that orders COMBAT on a waypoint** gets faster, looser squads by default. bCombat cannot tell its own order from the mission's.
- **A deleted waypoint.** Men finish the path they are on. 10 of 42 soldiers had stopped within 70 s against 20 of 42 on the base. Zeus users will meet this.
- **House walls.** About one passage per squad in 200 s against one per three squads. Arma's own long paths do it. The maintainer is not bothered (22 December 2026). A fix with an extra order stays on the thread's local branch `claude/combat_strides_walls` (`1b40102`) on dev.
- **A lone soldier or last survivor never plans this way.** Nobody is left to show an order.
- **Unseen so far.** Every run was a dedicated server at about 30 fps with no client. The quarter second in AWARE has not been watched for a stance or weapon flicker. A real HC hand-off during a march is untested.

## Fit with voluntary positioning

**The two never compete for a soldier.** Strides need a MOVE waypoint, a MOVE command and no alarm. A free voluntary trip on `a08a80d` needs no waypoint, an empty command and a fresh personal sighting. A transfer between holds runs under a bCombat claim, which strides refuse.

**Combined for play on 22 December at the maintainer's request.** `origin/claude/positioning_strides_playtest` at `0f287bd` merges `dab6cb5` into `9c64f6f`. The candidate's combat block is unchanged. The stride request is its last statement and the formation refresh yields while strides are on. `readme.md` keeps both notes. HEMTT, self-test and the full HC suite passed, 89 of 89 with no script errors. The joint checks below are still owed. The kit is `tmp/bCombat-positioning-strides-0f287bd.zip` in the main checkout on dev2. Trial merges made beforehand:

| Onto | Conflicts |
| --- | --- |
| Playtest candidate, gameplay `a08a80d` | `lib/maintenance.sqf` |
| The same with both documentation tips (`9c64f6f`, `dab6cb5`) | also `readme.md` |
| Claude q7 `89bc2a7` | `readme.md` |
| master, whole branch | none, but it brings the combined build `f65a95a` with it |
| master, strides commits only (`f65a95a..e687c6a`) | `tests/test_formation_refresh.sqf` |

- **Both accepted.** Port strides onto the candidate. It is the smaller diff. The candidate folded halt, contact and initiative into `bcombat_fnc_try_combat_actions` and calls the old restart only without a known enemy. Keep that block. Add the stride call as the last statement of the COMBAT block under `!_releasedNow`, and `!bcombat_allow_long_strides` on the formation refresh line. Correct the settings count in `test_settings_init`.
- **Strides alone.** Apply `f65a95a..e687c6a` to master and resolve the formation refresh test.
- **Joint checks still owed on master.** The first maintenance pass after a hold releases under a live waypoint, where the soldier should stride and not wait. A waypoint edit during a stride. The full HC suite. One same-build pair of the 24v24 route-edit scenes.
- **`tools/run_tests.py`** is also changed by the teamfight harness (`bcfa7f0`) and by the unpublished `claude/movement_execution`. Integrate one at a time.

## Decisions waiting

1. **The default leader pause is settled for now.** The maintainer keeps 20 s, with the Advanced slider narrowed to 10 to 30 s. 20 s matches v1.25's pace with half its spread. 12 s is faster and spreads squads to about 90 m.
2. **Should bCombat give its COMBAT order back once the alarm has lapsed?** Coordinator's recommendation, not yet discussed: prototype it on the same base after the strides verdict. In the study, squads out of COMBAT within 110 s rose from 31% to 72% when a test mission stopped the order, and squads walking in AWARE gained 344 m in 150 s against 117 m on strides. The cost in caution is unmeasured. Strides would still serve COMBAT ordered by a mission.
3. **The formation refresh stays (maintainer, 22 December).** A narrower version shipped in v1.28 and ran during contact. It is off while strides are on. First experiment against the stalled advance: let it run only while the alarm is up.

## What to watch in play

Dense town and long road under a Move waypoint, with the setting on and off. Move the waypoint while the squad is spread, then delete one. Let the squad meet somebody in a street and watch how it sets off afterwards, and how long that takes. Look for men through house walls, squads stretched past 100 m, leaders setting off too early after a fight and any flicker of stance as a soldier starts.
