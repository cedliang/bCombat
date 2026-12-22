# Replay the suite reliability study

[Results](../../suite_reliability.md) · [Harness](../../../../tools/AGENTS.md) · [Testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md)

Most of the evidence comes from the conditions the runner now records for every test and from `tools/suite_history.py`. The probes here are only for questions the ordinary suite cannot answer. None is registered in the suite.

## Probes

| File | Question |
| --- | --- |
| [archive.py](archive.py) | How many saved full runs passed, which tests failed, and how that splits by shard count and day? Reads `run_tests.py` console logs. |
| [test_zz_engine_attack.sqf](test_zz_engine_attack.sqf) | Does the engine alone form an `ATTACK` on the old codex lanes and on the same lanes 860 m north? Switches bCombat off, logs each lane's command, visibility and object counts. |
| [test_zz_idle.sqf](test_zz_idle.sqf) | Does 60 s of mission time between two tests clear the effect? |
| [test_zz_log.sqf](test_zz_log.sqf) | Which groups, dead and agents are left before the next test? |
| [test_zz_groups.sqf](test_zz_groups.sqf) | Does deleting the empty groups left behind clear the effect? (It did not.) |
| [test_zz_anim.sqf](test_zz_anim.sqf) | Are this mission's soldiers in the drag pose, from creation, on every side, and does `switchMove` or the release action free them? |
| [test_zz_handback.sqf](test_zz_handback.sqf) | After a group returns from the headless client, does the soldier walk a fresh order, with bCombat off and on? Needs `--hc`; run with `-k test_settings_init,test_zz_handback`. |
| [reorder.py](reorder.py) | Writes an `initServer.sqf` whose registry runs the given tests first, in the given order. |

The withheld-round check of `test_fire_bearing` needs no file: delete the line `[_e1, _s1] call _fireRound;` directly after `private _f1Fired = time;` in a copy of the test.

## Register a probe for one launch

The runner packs the mission from the working tree when it starts, so a probe needs registering only until packing is done. Copy it into `tools/test_harness/bcombat_test.VR/tests/`, add its line to the registry in `initServer.sqf` where it should run, launch, then remove both. Never commit the registration.

```sh
T=tools/test_harness/bcombat_test.VR
P=docs/research/probes/suite_reliability
cp $P/test_zz_engine_attack.sqf $T/tests/
cp $T/initServer.sqf /tmp/initServer.keep.sqf
# add   ["test_zz_engine_attack", "tests\test_zz_engine_attack.sqf"],   after the test_attack_codex line
python3 tools/run_tests.py --no-build -j 1 --repeat 3 --save-log /tmp/probe.rpt -k test_hold_fire,test_smoke_evidence,test_chase_orders,test_fire_bearing,test_lean,test_zz_engine_attack
cp /tmp/initServer.keep.sqf $T/initServer.sqf && rm $T/tests/test_zz_engine_attack.sqf
grep "zz probe\|zz anim\|zz engine\|zz handback" /tmp/probe.rpt
```

`test_zz_idle` and `test_zz_groups` go between the predecessors and the test under study. `test_zz_anim` goes first in the registry and is run with `-k test_zz_anim,test_attack_cover --repeat 8`.

## Replaying a shard in its own order

A shard without the headless client runs its tests in registration order, so `-j 1 -k <the shard's tests>` replays it. The summary's *Shard breakdown* lists them. The headless-client shard runs its HC tests first, then the others by weight, then `test_hc_locality` and `test_mp_hearing`. Reorder the registry for that launch:

```sh
T=tools/test_harness/bcombat_test.VR
LIST=test_settings_init,test_hc_cover_launch,...,test_hc_locality      # the shard as listed, in order
cp $T/initServer.sqf /tmp/initServer.keep.sqf
python3 -I docs/research/probes/suite_reliability/reorder.py /tmp/initServer.keep.sqf $T/initServer.sqf $LIST
python3 tools/run_tests.py --no-build --hc -j 1 --repeat 3 --timeout 1500 -k "$LIST" &
sleep 15; cp /tmp/initServer.keep.sqf $T/initServer.sqf; wait
```

`-k` matches substrings, so `test_lof_safety` also selects `test_lof_safety_crossing`. Such extras keep their own registry positions after the moved block.
