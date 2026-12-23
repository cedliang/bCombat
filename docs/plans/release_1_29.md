# Release 1.29

[Roadmap](../decision_roadmap.md) · [Changelog](../../changelog.txt) · Released 23 December 2026 on the maintainer's decision · Annotated tag `v1.29` · Previous release [v1.28](fighting_from_cover.md#release-and-integration)

A release checkpoint for what was accepted on master since v1.28. The mod in this release is the build the maintainer merged on 23 December with only the version number changed.

## What ships

| Change | Merge | The maintainer's playtest | Record |
| --- | --- | --- | --- |
| ATTACK travel and hold decisions, the longer stay in cover and fire-pause ownership | `3092c49` | Played as a combined build and accepted | [ATTACK integration](attack_tactical_authority_synthesis.md#integration-on-master), [cover reassessment](cover_reassessment.md), [fire pause ownership](fire_pause_ownership.md) |
| A better place to fight (voluntary positioning) and long strides in COMBAT | `8b239cc` | Played together at `0f287bd`: "plays well", both accepted | [Voluntary positioning](voluntary_positioning_synthesis.md#integration-on-master), [long strides](long_strides.md#integration-on-master) |
| Keep Moving Under Fire | `9dedbdf` | Played at `7198291`: liked the movement, named the turning as the fault. The fix was merged on review, without a second playtest | [Steady travel](steady_travel.md#integration-on-master) |
| Suite fixes and the teamfight harness: tests, tools and documents only | `a238276`, `f1ae7de` | None needed | [Suite reliability](../research/suite_reliability.md), [teamfight benchmarks](teamfight_benchmarks.md) |

Release preparation `33f8b25` changed the version, the settings test, the readme and the behaviour guide. `a6e1bad` changed three headings in the readme. Neither changes gameplay or a default. Under `addons/` the release differs from `c95a855`, the master of the [successor round](../workpad/successor_round.md)'s panels, in `script_version.hpp` alone.

## What does not ship

- `claude/route_shorten_cap` at `7435f69`, which bounds a stall of up to a tenth of a second while a run to cover is planned in a town. Reviewed and recommended, waiting for the maintainer.
- `claude/route_planner_agent` and `claude/combat_handback`, which wait for a playtest.
- `claude/harness_speed`, tools only, handed back on the day of the release and not yet reviewed.
- The [four closed prototypes](../research/closed_contact_prototypes.md).

## Known issues in this release

- **A soldier's skill can stay lowered after suppression.** Aiming accuracy and spotting distance, for the rest of the mission, for a few soldiers in a large fight. Present since v1.24 and named in the changelog. Not fixed. See the [roadmap](../decision_roadmap.md#what-to-do-next).
- **The turning fix of Keep Moving Under Fire has not been watched by the maintainer.**
- **A Civilian present trigger over a firefight can fire** while a route round an obstacle is planned. Named in the changelog and readme.
- **Master stands still more than v1.25 in a 24 against 24 assault** and gains less ground, while losing no more men. This is the open behaviour question of the roadmap, not a regression of this release against v1.28.

## Verification on the release build

All on `33f8b25`, on the development host, 23 December. Logs are local under `tmp/release_129/`.

- **Tier 1 and 2.** `hemtt check` and `hemtt build --no-bin` are clean. `run_tests.py self-test` passes. `test_teamfight_tools.py` passes 9, one skipped for want of Node, and `test_analyze_benchmarks.py` passes 55, both on the merge that the release contains.
- **Tier 3, two full runs with a Headless Client at `-j 4`, started 45 s apart on the same machine.**
  - The first passed **91 of 91**, zero script errors, `test_hc_locality` passed.
  - The second passed **89 of 91**, zero script errors, `test_hc_locality` passed, and so failed as a run. `test_cover_launch_waypoints` missed the hop at the first issue ("pending plan at actual first issue", "uninterrupted launch"). `test_halt_player_squad` case G reported "replacement needs a pending Halt" with a sighting 31.3 s old, where the fixture needs it under 30 s.
- **The two failures alone, eight fresh missions each, with a Headless Client:**

| Test | Release build `33f8b25` | Build before the release work (`addons/` equal to `c95a855`) |
| --- | --- | --- |
| `test_cover_launch_waypoints` | 5 of 8 | 3 of 8 |
| `test_halt_player_squad` | 8 of 8 | 8 of 8 |

- **Both are old intermittent failures with the same messages.** `test_cover_launch_waypoints` is recorded as failing on any build when it starts under load ([long strides](long_strides.md), [native lean](native_lateral_adjustment.md)), and every failure here started at mission second 0. The Halt case is the fixture's own timing, first recorded in [fire pause ownership](fire_pause_ownership.md). No gameplay or assertion was changed to obtain a pass.
- **The full suite also passed 91 of 91 on the trial merge of the teamfight harness**, before the version change.
- **Behaviour.** No new comparison was run for the release. The evidence for each change is in its record above. The panels of 23 December compare this mod, under its earlier version number, with v1.25 and with plain Arma.

## Package

`hemtt release` at `a6e1bad`. The package is local under `releases/` and is not in the repository.

| File | SHA-256 |
| --- | --- |
| `bcombat-1.29.0.zip` | `9be830096222107686eb7a553546e06d4334aa8074ebf06c383604ee42ee7867` |
| `@bcombat/addons/bcombat_main.pbo` inside it, 62 files, version 1.29.0 | `c8271c2bdcb7c3ff1704f4921f4e96cb77afae3e92f414a20bfd89dd21e4e1a7` |

The archive holds the PBO, its signature and key `bcombat_1.29.0`, the readme, changelog, behaviour guide, `mod.cpp`, the logo and the example configuration.

## Open checks

- **The [manual release matrix](../../tools/AGENTS.md#manual-release-matrix) is not recorded for this build.** The maintainer's playtests above are the human evidence. Which of single-player, hosted multiplayer with a remote player, join in progress and Zeus takeover they covered was not written down.
- **No dedicated server with players has run this build.**
- **Three tests are unreliable when several missions start at once** and need their own fix: `test_attack_cover`, `test_initiative` and `test_cover_launch_waypoints`.
