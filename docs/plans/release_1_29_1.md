# Release 1.29.1

[Roadmap](../decision_roadmap.md) · [Changelog](../../changelog.txt) · Released 24 December 2026 on the maintainer's decision · Annotated tag `v1.29.1` · Previous release [v1.29](release_1_29.md)

A release of repairs. It holds every fault found and fixed on master in the day after v1.29, and adds no behaviour of its own. **None of these changes was played by the maintainer before the release.** Each was merged on review, on his decision, and the release was his decision too, taken while the last comparison of the release check was still running. A review of the shipped code by a second reader came back during the release and is [recorded below](#a-review-of-the-shipped-code).

## What ships

| Change | Merge | Record |
| --- | --- | --- |
| A soldier keeps his normal aim and spotting distance after suppression. On a Headless Client nearly every suppressed soldier had lost part of them for the mission | `9e7b266` | [Skill baseline](skill_baseline.md) |
| A soldier bCombat told to shoot obeys a later hold fire | `9268903` | [Fire order release](fire_order_release.md) |
| Soldiers bCombat leaves alone act as plain Arma's: switched off or excluded soldiers, soldiers beyond the detail distance, armed captives, fleeing soldiers, hostile civilians, passengers. The danger FSM's fallback is gone | `4e1b0d1`, `bf4a500`, `cdf7d47` | [The evening round](../workpad/evening_round.md), [the removal](../workpad/body_round.md#the-danger-fallback-is-gone-review-and-merge) |
| Route planning for a run to cover uses a hidden helper of bCombat's own and no longer sets off **Civilian present** triggers. An answer that comes late is no longer lost | `ab5f758`, `9ce69fa` | [Route answers](route_answers.md), [the helper on master](../workpad/body_round.md#the-route-planner-on-master) |
| Shortening a planned route is bounded, so a run through a town no longer stalls the game for up to a tenth of a second | `10a1af5` | [Steady travel](steady_travel.md) |
| A captive or animation-locked soldier is left to the mission: no stop animation over a surrender, no forced prone, and the features locked with `ANIM` stay off | `b1ae7f1` | [Framework guards](framework_guards.md) |
| A cover run called off under Arma's attack order stays called off. A cover walk broken off by that order is given again | `8310d7e`, `b0154a6` | [Cover leg end](cover_leg_end.md), [the evening round](../workpad/evening_round.md) |
| A cover retry and a landing review survive one long server frame. A hold is no longer given up because the sweep came round late | `ec7f541`, `9ce69fa` | [Clock margins](clock_margins.md), [cover reassessment](cover_reassessment.md#the-sweeps-own-length) |
| A watch or a stance bCombat meant to end no longer stays with a soldier who changes machine | `f2b122f` | [Locality audit](locality_audit.md) |
| Tools, tests and documents: fresh missions and 60 frames a second for comparisons, the written shard plan, benchmarks at shipped settings, the first-contact benchmark and the close-contact probe, the studies and designs of 23 and 24 December | several | [Research index](../research/README.md) |

Release preparation `ab86d28` changed the version, the settings test and the readme, and turned the changelog's unreleased entries into those of v1.29.1. `2e4290e` corrected one changelog sentence after the review: far from players a soldier no longer stops to fire on meeting an enemy, but one who is hit is still suppressed and may stop to shoot back. The version now reads `1.29.1` in the start hint, the log line and `CfgPatches`, as v1.27.1's did.

## What does not ship

- `claude/handback_keeps_order`: the end of a cover hold keeps a mission's move order given under Arma's attack order. Reviewed twice and playable, waiting for a playtest.
- `claude/combat_handback_playtest`: bCombat gives back the COMBAT order it gave. A reviewer found that it can relax a squad under distant or suppressed fire. Under repair.
- `claude/close_contact` and `claude/contact_posture`, deferred with the [position comparison](position_comparison.md). `claude/leaderless_cover` and `claude/wounded_cover_time`, held for the study of the moving start.
- `claude/ground_map`, a tool, which owes two suite runs.
- The designs for the [position comparison](position_comparison.md) and for [funnel records](funnel_logging.md): nothing of either is built.

## Known issues in this release

- **A mission's move order given under Arma's attack order can be wiped at the end of a cover hold.** 24 of 26 in one benchmark, on v1.29 too. The fix is on `claude/handback_keeps_order`.
- **bCombat keeps the COMBAT order it gave a squad** until the mission changes it, so a squad creeps on after a fight unless Long Strides carries it.
- **A Game Logic present or Anybody present trigger, and Zeus with Auto Add Objects, can see the route helper** for a few frames, up to 20 when planning is slow. Named in the changelog and readme.
- **A pose sent 0.3 to 0.5 s after a script makes a soldier captive or locks his animation can still be lost,** and a lock other than `ANIM` given during a bCombat action can come back on at its end. Named in the changelog.
- **Soldiers who lost skill in a mission already under way do not get it back.**
- **Soldiers bCombat leaves alone fire a little less in the first seconds than they did,** since they no longer stop to fire. That is Arma's own behaviour.
- **Under RED the first round may come a third of a second to a second later** since the fire-order fix. Indicated in one check, not shown.
- **A machine gunner who stops for overwatch opens fire later.** In plain Arma, with the pause's locks on and his leader walking on, the first round came after 2.0 s under the new order against 0.4 s under the old, and he fired 12 rounds against 16 in the first five seconds. Over 20 s he fired as many. [Measured on the day of the release](fire_order_release.md#dotarget-fires-as-soon-and-as-often), one mission.
- **A run to cover under Arma's attack order is now given again up to eight times,** every 1.5 s. In a player's squad this is the documented order of things under the player's Engage, cover first and then the Engage, but it can now last about twelve seconds where v1.29 gave the run up after a few. Not measured in a player's squad.
- **Master stands still more than v1.25 in a 24 against 24 assault.** The open behaviour question of the roadmap, not a change of this release.

## Verification on the release build

On the development host, 24 December. Logs are local under `tmp/ov/release_logs/`.

- **Tier 1 and 2 on `ab86d28`.** `hemtt check` and `hemtt build --no-bin` are clean, and `run_tests.py self-test` passes.
- **Tier 3 on `ab86d28`:** 99 of 99 with a Headless Client, zero script errors, `test_hc_locality` passed. Twelve missions, four at a time, beside two other sessions' runs. `2e4290e` differs in the changelog alone, and its PBO is byte for byte the one built at `ab86d28`.
- **Tier 3 earlier the same day on `750c760`:** 99 of 99 with a Headless Client, zero script errors, `test_hc_locality` passed. The release differs from that revision, under `addons/` and `tools/`, in the version files, the settings test's three asserts and a section of contributor guidance.
- **Behaviour, v1.29 against `750c760` in 24 against 24,** ten matched pairs each on broken ground and in the village (`ab1-3f5c0f7d8f4d`): none of 90 measures has a paired 95% interval that excludes zero. The same build against itself on the same scenes (`ab1-d4a8516c26a9`) has three of 90 that do. So the release's fights lie inside the same-build spread: survivors, damage, ground, standing, the cover funnel and frame rate.
- **The comparison on every other benchmark was stopped** on the maintainer's decision after 23 of its 496 missions, and gives nothing. With one fresh mission a scene it would have taken several hours.
- **The changelog was checked against the merges since v1.29:** every change of behaviour has its entry, and the readme and the settings text agree with the code.

## A review of the shipped code

A second reader went through `addons/` from `v1.29` to `ab86d28` on the day of the release, by reading alone. It found nothing that breaks ordinary play. The coordinator checked its points against the code and, for the one that could have held the release, in Arma.

| Point | Standing |
| --- | --- |
| Machine gunners in an overwatch pause might not fire, since the pause switches `TARGET` off and the order to fire is now `doTarget` | **Cleared in Arma.** 10 of 10 fired under either order, with as many rounds over 20 s. The first round is later, as listed under the known issues |
| The changelog said that far from players a fight plays like the unmodded game | **Corrected** in `2e4290e`. A hit still suppresses the soldier and can start return fire at any distance, and the three-second upkeep still runs |
| A route helper could outlive a Headless Client that drops while the helper exists, and then hold **Anybody present** and **Game Logic present** triggers on. Only the machine that made the helper deletes it | **Open.** The missing cleanup is read from the code. That Arma hands a dropped client's agent to the server was not confirmed. The helper lives for 2 to 20 frames |
| The repeated `moveTo` has no exception for a player's squad, and it postpones the ending "dragged off" and the second search until the repeats are spent | **Open**, listed under the known issues. The benchmark of the repeat had 142 of 144 arrive against about 115 |
| A mission that locks `ANIM` alone during a cover walk and unlocks it later: the task ends, but no stop and no hand-back is given, so he may walk on to the abandoned cover | **Open**, rare. Locks that include `MOVE` or `PATH`, and captives, behave as before |
| The cover search counts the route helper as a man for 2 to 20 frames: a spot within 1.5 m of the soldier reads as occupied | **Open**, small. v1.29 had the same for a shorter time on one machine |
| Two passages of [command ownership](../command_ownership.md) still describe `doFire` in the fire task | Text, to correct |

Also raised and not followed to an outcome: slower return fire after an attack run that a fire task called off, sight checks on the server through a Headless Client's unhidden helper, a game saved during a helper's life, and a late skill write over a real connection.

## Package

`hemtt release` at `2e4290e`. The package is local under `releases/` and is not in the repository.

| File | SHA-256 |
| --- | --- |
| `bcombat-1.29.1.zip` | `c6d80f333f3d8518193971e9298b7aca8e41973c02093f6aa30f0e0dd2a01d50` |
| `@bcombat/addons/bcombat_main.pbo` inside it, version 1.29.1, the same file as built at `ab86d28` | `8dc2a5c52ba705061360693cba4d0573074cedb5f23b2074ddecbf830f5040e2` |

The archive holds the PBO, its signature and key `bcombat_1.29.1`, the readme, changelog, behaviour guide, `mod.cpp`, the logo and the example configuration.

## Open checks

- **No human has played this build.** The [manual release matrix](../../tools/AGENTS.md#manual-release-matrix) is not recorded for it.
- **Zeus taking over and releasing a soldier in contact** since the fallback is gone. Measured without a human: no danger event reaches a remote-controlled soldier in 4 runs of 15 s.
- **A hosted fight with Zeus and ACE** for the route helper, and a mission with presence triggers over a firefight.
- **An armed captive and a hostile civilian-side fighter** meeting an enemy: they should keep moving.
- **Hold fire in play:** soldiers bCombat told to shoot should stop when the group is told to hold.
- **No dedicated server with players has run this build.**
- **From the review, in this order:** stop a Headless Client while a route helper exists and look at the server's agents; give Attack or Engage to a player's soldier who is running to cover and time until he goes, v1.29 against v1.29.1; lock `ANIM` alone during a cover walk and unlock it ten seconds later.
- **`test_attack_codex` fails by turns on a loaded host,** on its own precondition: 2 of 15 missions beside another test on the evening of the release, none of 6 alone. *Corrected after the release: over all run histories it fails no more often on a loaded host (5 of 120 at a load above 25, 55 of 251 under 10). Its failures follow earlier fights on its ground.*
