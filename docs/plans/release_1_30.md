# Release 1.30

[Roadmap](../decision_roadmap.md) · [Changelog](../../changelog.txt) · Released 26 December 2026 on the maintainer's decision · Annotated tag `v1.30` · Previous release [v1.29.1](release_1_29_1.md)

A release about getting to cover and fighting from it. It holds the two lines of work that reached `master` behind dev features since v1.29.1, the body and the fight from cover, and the changes merged beside them. **The maintainer played both lines on `master` on 26 December,** on Altis in several scenes, mostly semi-dense towns, saw no fault and asked for them to be adopted and released. The corner routine looked good and was rare. No dev feature is left: the self-test's release guard passes.

**Not played by the maintainer:** the lower rise for a look, which he asked for after playing, and the repairs made during the adoption.

## What ships

| Change | Merge | Record |
| --- | --- | --- |
| A soldier fights from the corner of a house or the end of a wall: he kneels just inside the edge, comes out by a lean or a step, fires a burst and goes back. Part of **Driven Movement**, with **Initiative in Lulls** | `26279745`, adopted in `7ebc38e5` | [Corner routine](corner_routine.md), [adoption](dev_adoption.md) |
| A soldier in cover who sees no enemy goes by what his squad has seen: he rises for a look where a squad mate has just seen someone, no higher than he must, and holds his cover while the squad has contact. Part of **Initiative in Lulls** | `26279745`, adopted in `7ebc38e5` | [Blind hold](blind_hold_return.md), [how far he rises](dev_adoption.md#how-far-he-rises-for-a-look) |
| The run to cover as a player would make it: stopped, turned and sent in one go from a run; a wounded soldier with sound legs dashes; an upright run over a short straight way; one more stride where he would stop short; a walk that ends behind the cover; a follower who runs although his leader runs too | `fdcd322a`, `175268b4`, `f42da69b`, `7b6b8af5`, `56a3403b` | [Body adoption](body_adoption.md) |
| **Direct Cover Hops** is **Driven Movement**, `bcombat_allow_driven_movement` | `7b6b8af5` | [Body adoption](body_adoption.md) |
| A soldier can no longer stay stuck at the end of a dash when the frame work behind it falls silent. The step and the corner have the same guard | `a6667818`, `7ebc38e5` | [Adoption](dev_adoption.md#the-step-and-the-corner-without-their-frame-handler) |
| bCombat gives back the COMBAT behaviour it gave an AI-led squad on a Move waypoint | `aa1a1bad` | [COMBAT hand-back](combat_handback.md) |
| An order ends the pause a soldier makes to fire | `5ff1ca44`, `dcf466ec` | [Fire pause ownership](fire_pause_ownership.md) |
| A grenade is no longer thrown into the top of a wall close in front | `2b80572f` | [Changelog](../../changelog.txt) |
| A mission's `forceWalk` is kept: no dash, he walks to cover. A soldier taken by a player or Zeus while he leans does not stay leaned | `7ebc38e5` | [Adoption](dev_adoption.md#twelve-points-from-an-outside-check) |
| **Developer Visual Overlays** draws the path a soldier is on and the routine he is in. Its variable is `bcombat_diagnostic_overlays` | `22ee4148`, `07447234` | [Changelog](../../changelog.txt) |
| Tools, tests and documents: the queue for Arma runs, a build against itself with a switch, the standard panel, action records for a run to cover, new scenes, the studies of 24 to 26 December | several | [Research index](../research/README.md) |

Release preparation `04393ee7` changed the version, the settings test and the readme, and turned the changelog's unreleased entries into those of v1.30. The version reads `1.30` in the start hint, the log line and `CfgPatches`.

## What it costs, as measured

Everything on against neither line, 160 mirrored pairs of 24 against 24 ([adoption record](dev_adoption.md#before-and-after-in-fights)):

- **Attackers gain less ground on broken ground:** 10.5 m less of about 66 at 60 frames a second (95% interval 5.1 to 16.0 m). They hold cover and fight from it instead.
- **Attackers alive, all scenes:** −0.023 (−0.064 to +0.018). Dead a fight: +0.23 ±0.31 of 48. Neither is shown to differ from nothing.
- The first of two sets crossed two harm lines on broken ground at 60 frames a second (attackers alive −0.096, ground −16 m). The second set, as shipped and with 40 pairs a scene, crossed none.
- **How often:** a corner was offered in 57% of the holds that looked for one on broken ground, 64% in the VR village and 11% in the Altis village. A look on a report came 0.6 to 1.9 times a fight.

## What does not ship

- `claude/handback_keeps_order`: the end of a cover hold keeps a mission's move order given under Arma's attack order. Reviewed, waiting for a playtest.
- `claude/close_contact`, `claude/contact_posture`, `claude/leaderless_cover`, `claude/wounded_cover_time`: deferred as before.
- Nothing of the [next round](../workpad/workplan.md#planned-further-26-december): a corner taken more often in towns, a watching corner, places chosen for their routine.

## Known issues in this release

The known issues of [v1.29.1](release_1_29_1.md#known-issues-in-this-release) stand, except the kept COMBAT order, which is repaired. New or newly written down:

- **The corner is rare on real ground.** In the Altis village 11% of holds that looked found one. Houses a soldier can enter and the ends of long walls are not yet candidates for cover.
- **A look on a report borrows `AUTOTARGET`,** as every fire task does: a mission's own lock set during those seconds is undone at the end.
- **After a way back from a hold that failed, a soldier can keep the hold's `STOP` a step beside his cover.** 13 of 1,157 ways back in 80 fights.
- **bCombat switched off while a soldier holds behind a leader who stands still** leaves bCombat's `STOP` on him until the mission or a player moves him. Older than this release.
- **A player who takes a soldier during a kneeling look or in mid-step:** the kneel may stay, and he may end up to about 3.5 m from where he was going.
- **A soldier led by a player gets neither routine.** That is the present rule, and the next round changes it.
- **Eight places where a decision may use more than the soldier perceived** were named by an outside audit, the throw of a hand grenade at an enemy who moved out of sight first among them. Recorded in the [work plan](../workpad/workplan.md#queued-not-started), not sized.

## Verification on the release build

On the development host, 26 December. Logs are local.

- **Tier 1 and 2:** `hemtt check` and `hemtt build --no-bin` clean and `run_tests.py self-test` passing, on the merge `7ebc38e5` and again on `04393ee7`, where the release guard applies.
- **Tier 3 on the tree of `7ebc38e5`:** the whole suite with a Headless Client, once, 140 of 140, no script error, `test_hc_locality` passed. Once is the gate, by [the rule agreed that day](../coordinator.md#how-much-checking).
- **On `04393ee7`,** which differs in the version files, the settings test, the readme and the changelog heading: `test_settings_init` and `test_tasks` pass.
- **Behaviour:** the panels of the [adoption](dev_adoption.md#before-and-after-in-fights) and of the [body adoption](body_adoption.md). No new comparison was run for the release.
- **Seen once and left open:** [three points in the tests](dev_adoption.md#checks), among them a soldier walked off his corner by an attack order of Arma's in one run of `test_corner`.

## Package

`hemtt release` at `04393ee7`. The package is local under `releases/` and is not in the repository.

| File | SHA-256 |
| --- | --- |
| `bcombat-1.30.0.zip` | `4b5724d5418c5be2982db552e6b4fca5d6218e3ece96104fa4ab858b426f4c54` |
| `@bcombat/addons/bcombat_main.pbo` inside it, version 1.30 | `e9e2685c0db0d64988202badc352fab5c51da71595d2383ea3f37a173a69b1fc` |

The archive holds the PBO, its signature and key `bcombat_1.30.0`, the readme, changelog, behaviour guide, `mod.cpp`, the logo and the example configuration.

## Open checks

- **The lower rise and the adoption's repairs in play.** Watch a soldier lying behind low cover when a squad mate reports an enemy: he should kneel if that shows him the place, and stand only once he has seen the enemy himself and cannot fire from the knee.
- **A hosted fight with Zeus and ACE,** deferred by the maintainer until nearer a Workshop release, with the open checks of [v1.29.1](release_1_29_1.md#open-checks).
- **Dense towns in numbers.** No benchmark has them yet.
- **No dedicated server with players has run this build.**
- **Before a Workshop publication:** the clean-up of host names and paths in the commit history.
