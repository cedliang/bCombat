# Tools for dev features: one-sided comparisons, the panel, the release guard

Tooling · 25 December 2026 · Base `1c7637f1` · Work `claude/dev_compare`

## Decision and scope

Unfinished work now reaches `master` behind a dev feature, a switch that is off by default. Three things were missing:

- `ab` could force a setting on both sides only. Measuring a dev feature needed a second build or a scene that set the switch itself.
- The coordinator's panel was four commands typed by hand, always run to its full length.
- Nothing but memory kept a dev feature out of a release.

Unchanged: the mod, except the name of one setting (below), what an ordinary `ab` run packs, plans and records, and the queue.

## What was built

| Part | What it does |
| --- | --- |
| `ab --head-setting`, `--base-setting` | Force a setting on one side. Each side gets its own copy of the mission, equal but for the settings file |
| `ab --action-records both\|base\|head\|none` | Switches the mod's action records per side. This replaces the calibration scene that ran without records |
| Manifest | `sides` holds each side's settings, records and mission digest, `settings_overridden` the scenes that wrote a one-sided setting themselves. Such a manifest is version 2, so an older checkout refuses it instead of reading a same-build run. An ordinary manifest stays version 1 |
| Analyzers, action-record reader, replay | A side is named with what it had to itself, as in `1c7637f1+bcombat_dev_body=true`. Such a run is never a control, and runs with other setups do not pool |
| `--scenario =name` | Selects one scene by its exact name |
| `tools/panel.py` | The standard panel: four `ab` runs side by side in blocks of five pairs, with the rule written down first |
| `tools/release_guard.py` | Part of the self-test. Fails in a release state while a dev feature is registered, and in any state when the mod raises its own action records |
| `bench_wounded_hop` | One more scene, `body070_asrun`, that leaves the switch to the run |

How to use them is in the [test guide](../../tools/AGENTS.md).

**A scene that writes the variable wins.** The servers already logged what each scene ran with. The run compares that with what each side was given and names the scenes where they differ. This is not a run problem, because most scenes of the wounded hop benchmark do it on purpose.

**The panel's rule.** The difference per mission pair gets a Student interval at 95%, widened for the number of looks planned (level 1 − 0.05 / looks). *Met* means the whole interval lies on the wanted side of zero and the mean change reaches the effect. *Refuted* means the whole interval falls short of the effect. Everything else is *open*. Dividing by the looks is stricter than it needs to be. It was preferred to a sequential boundary because anyone can check it by hand.

**Release state.** A release changes the top heading of `changelog.txt` from `Unreleased` to its version, and the version in `script_version.hpp` and `mod.cpp`, in one commit. The guard calls it a release state when the top heading is a version, or when a version file differs from the changelog's newest version. The second catches half a release. Read over the last 13 release commits, the rule names each one a release.

Dev features are read from the registrations in the section `bCombat Dev`. In a release state no file of the mod may name a `bcombat_dev_` variable either, so a leftover read of a removed switch fails too.

**One name moved out of the way.** `bcombat_dev_mode`, the developer overlays, had the prefix without being a dev feature. It is `bcombat_diagnostic_overlays` now.

## Checks

| Check | Result |
| --- | --- |
| Ordinary `ab` before and after, same command (`bench_steady_travel`, two scenes) | Same mission, configuration, plan, frame, settings and addon digests, manifest version 1 with the same fields. The packed missions hold the same 193 files, equal byte for byte |
| Live run of the switch: `bench_wounded_hop`, dev body on head alone, 12 servers | In `body070_asrun` 0 of 36 soldiers dash on base and 36 of 36 on head. The scenes that set the switch themselves give the same on both sides and are named |
| Records on one side, 2 servers | 0 record lines on base, 576 on head, both at 62 frames a second |
| Release guard | Nine tests on copies of the mod's files, both ways. With a version on top of the changelog the self-test of this checkout failed and named `bcombat_dev_body` |
| The rename | The addon built before and after holds the same 68 files. Three sources differ, and they are equal byte for byte once the new name is put back to the old. Besides them only their three compiled copies differ |
| Small panel: dev body on head alone, two pairs in blocks of one, with the rule that sustained stops on broken ground at 30 frames a second fall by at least 0.1 | 1.9 server hours. Open after the first block, refuted after the second: change −0.015, 97.5% interval −0.092 to +0.062 over four mission pairs. This tests the tool. It is far too small to say what the dev feature does in a fight |
| Suite with the Headless Client | First run 104 of 105: `test_c3_hop_guards` failed its case of a squad leader's attack order before the hop. Alone it passed 5 of 6 and failed another case once (*no room to blend*). It is on the list of tests that fail now and then, and failed 21 of 356 times in the other checkouts' histories, five times with the first message and seven with the second. The second full run passed 105 of 105, with no script errors and `test_hc_locality` passing |

## Limits

- `--action-records` covers every scene of the run. The panel's cost is that of its fights.
- The panel's rule judges one measure in one scene. Two rules on one panel would need a wider interval, and the tool takes one only.
- The guard reads source text. A setting whose name is put together while the game runs would escape it. `test_settings_init` compares the settings the game knows with the same list.
- The self-test runs where someone runs it. Nothing runs it when a release is tagged.

**Next action** — Review and merge.
