# Holds and places

[Questions and answers](../../holds_and_places.md) · [draft plan](../../../plans/blind_hold_return.md) · Load the [testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md) first.

Three readers and three probes. Nothing here changes a file under `addons/`. Every Arma run takes its turn in the [host's queue](../../../../.agents/skills/arma-queue/SKILL.md) through the harness and runs at normal speed. Raw logs stay outside Git. Run the readers with `python3 -I`, since they read logs.

| File | What it is |
| --- | --- |
| [held_holds.py](held_holds.py) | Reader of teamfight logs already held: every cover hold, whether the soldier had a sighting during it, how it ended and what came next |
| [place.sqf](place.sqf) | The rays: what a threat point sees of a man at a spot, 2.5 m to either side of it and on three rings round it. Loaded by the lanes and by the dry run |
| [read_places.py](read_places.py) | Every rule that turns those rays into a kind of place. On its own it names the lanes |
| [lanes.sqf](lanes.sqf) | Calibration: 26 places built to a known shape on the VR map, and a check of the ray normal on placed objects or on a map's own |
| [holds_probe.sqf](holds_probe.sqf), [wire.py](wire.py) | The dry run inside the teamfight benchmarks. It follows every hold and writes what the soldier and his side know and what the place offers. It gives no command and writes no variable of the mod |
| [read_holds.py](read_holds.py) | Reader of the dry run: the place at the start of each hold, and what a soldier without a sighting had within reach when it ended |
| [knowledge.sqf](knowledge.sqf) | Engine probe: one spotter, squadmates and other squads behind walls, what each holds of the enemy and when |
| [read_knowledge.py](read_knowledge.py) | Reader of that probe |
| [run.py](run.py), [server.sqf](server.sqf) | Runner for `lanes.sqf` and `knowledge.sqf`: one fresh mission each, with the mod at `27917665` or without it and CBA (`--plain`), with a Headless Client (`--hc`) |

## Holds in fights already held

```sh
python3 -I docs/research/probes/holds_and_places/held_holds.py DIR
```

`DIR` is searched for `base-s*.log` of `run_tests.py ab` runs of the 24 against 24 benchmarks with the full observer. The report's figures are 138 fights of one build: `broken_ground_24v24` 63, `village_24v24` 74 and one fight of a third scene. `--list N` prints single holds, `--json FILE` writes all of them.

The logs of the moving-start fights cannot answer the question. They follow a cover request until the hold begins and list each soldier's shots, without a sighting or the end of a hold.

## The lanes

```sh
python3 docs/research/probes/holds_and_places/run.py docs/research/probes/holds_and_places/lanes.sqf 1 --out OUT/lanes
python3 docs/research/probes/holds_and_places/run.py docs/research/probes/holds_and_places/lanes.sqf 1 --world Altis \
  --set "HP_centre=[25690,21270];" --out OUT/lanes
python3 -I docs/research/probes/holds_and_places/read_places.py OUT/lanes/*.rpt
```

The first run builds the 26 places and reads the normals on the placed objects. The second reads the normals on Altis' own houses, walls, fences, rocks, trees and bushes round the village of the Altis benchmark. A mission takes under ten seconds of game time.

## The dry run in fights

The dry run needs a checkout of its own, because `wire.py` puts two files into the benchmark folder and adds three lines to two benchmark files. Use a detached worktree and never the branch being worked on.

```sh
git worktree add --detach RUNNER 27917665
python3 docs/research/probes/holds_and_places/wire.py RUNNER
cd RUNNER
python3 tools/run_tests.py ab --base 27917665 --head 27917665 -k bench_teamfight \
  --scenario broken_ground_24v24_w,broken_ground_24v24_e,village_24v24_w,village_24v24_e \
  --repeat 3 --randomize-order --order-seed 20271213
python3 tools/run_tests.py ab --world Altis --base 27917665 --head 27917665 -k bench_teamfight_altis \
  --scenario altis_village_24v24_w,altis_village_24v24_e --repeat 5 --randomize-order --order-seed 20271214
cd -
python3 -I docs/research/probes/holds_and_places/read_holds.py RUNNER/.hemttout/test/ab/RUN [more runs]
```

Both arms of such a run are the same build with the same probe, so every fight counts: 24 on the VR map and 20 on Altis a command. The report rests on two such grids, with seeds 20271211 and 20271212 for the first. The first grid ran before the wall profile was added to `place.sqf`, so the counts "by the walls alone" come from the second.

The reader prints one block a scene. `--list N` prints single holds with their place in words.

**What the dry run reads.** The soldier's owner record (`bcombat_owner`) and decision log each frame, to see a hold begin and end. `targetKnowledge` of every living enemy for him, his squad and his side. `bcombat_fnc_get_threat_anchor`, called unchanged, for the place he takes the enemy to be. The enemy's true place is read for the log alone and stands beside each answer from the perceived one.

**What it costs.** Rays are queued and worked off within 4 ms a frame. In 88 fights the dry run took 0.8 to 8.7 s of a 150 s fight in total, the longest single measurement 74 ms, and every fight kept `simWall` 1.00.

## What a squad knows

```sh
P=docs/research/probes/holds_and_places
python3 $P/run.py $P/knowledge.sqf 3 --out OUT/quiet-mod
python3 $P/run.py $P/knowledge.sqf 3 --plain --out OUT/quiet-plain
python3 $P/run.py $P/knowledge.sqf 3 --set 'HP_arm="fire";' --out OUT/fire-mod
python3 $P/run.py $P/knowledge.sqf 3 --plain --set 'HP_arm="fire";' --out OUT/fire-plain
python3 $P/run.py $P/knowledge.sqf 1 --set 'HP_arm="expiry";' --timeout 900 --out OUT/expiry-mod
python3 $P/run.py $P/knowledge.sqf 1 --plain --set 'HP_arm="expiry";' --timeout 900 --out OUT/expiry-plain
python3 $P/run.py $P/knowledge.sqf 2 --hc --set 'HP_hcRole="near";' --out OUT/hc-near-quiet-mod
python3 $P/run.py $P/knowledge.sqf 2 --hc --set 'HP_hcRole="spot";' --out OUT/hc-spot-quiet-mod
python3 -I $P/read_knowledge.py OUT [--raw]
```

The Headless Client runs were made with and without `--plain` and with `HP_arm="fire";` as well, 2 missions each. A mission holds four fields 3 km apart, one for each variant of the arm: the spotter leads his squad or not, with radios or without, and in the fire arm the spotter fires or the enemy does. It takes 100 s, the expiry arm 430 s.

## Limits of the method

- A cell of the profile is a line of six points, not a body. "A man's width hidden" is three such lines 0.25 m apart.
- Steps to the side are straight and across the line to the threat. A way round a corner to a spot on a ring counts as blocked.
- The threat's place is one point, the one the soldier holds for one enemy. A place can be hidden from it and open to the enemy beside him.
- The observer's "sighting" in the held logs is stricter than the soldier's own `targetKnowledge`. The report gives both for the fights that have both.
