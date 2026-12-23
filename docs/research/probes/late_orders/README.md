# Replay the late orders study

[Results](../../late_orders.md) · [Harness](../../../../tools/AGENTS.md) · [Testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md)

The probes here answer questions the ordinary suite cannot. None is registered in the suite.

## Probes

| File | Question |
| --- | --- |
| [test_zz_late_order.sqf](test_zz_late_order.sqf) | After a group comes back from the headless client, does the soldier walk the order he is then given, with bCombat on (the expiry fixture's own steps) and off (the same lane without bCombat's calls)? Six lanes per round. Rounds (`BCT_lateRounds`): bCombat on or off, extra seconds on the headless client, `"hc"` (the round trip), `"local"` (no transfer, a `doFollow` to the leader instead) or `"stay"` (no transfer, the order at the cap), whether the enemy stays after the cap, and whether bCombat's `reveal` of a fresh sighting is allowed. Logs the soldier's knowledge of the enemy at the send and on the headless client. Needs `--hc`. |
| [test_zz_attack_stop.sqf](test_zz_attack_stop.sqf) | Does a `doStop` end a soldier's `moveTo` while the engine has him in its own `ATTACK`, and does a `doFollow` in the same frame (bCombat's cover cleanup and hand-back) undo it? `test_attack_cover` K2's fight, one way of interrupting per lane (`BCT_attackStopWays`, listed in the file's header), rotated over `BCT_attackStopRounds` rounds. Some ways first give the `moveTo` a second time, as the cover move does. bCombat is off except in the `bcombat` lanes. In the other lanes the subordinates' danger FSM is off too. No headless client needed. |
| [read.py](read.py) | Reads both from saved RPT logs. Standard library only. |

The trace both use is committed with the suite: [`tests/handback_trace.sqf`](../../../../tools/test_harness/bcombat_test.VR/tests/handback_trace.sqf). It logs, on each machine, every change of the soldier's locality, command, planned destination, animation, forced speed, stance, behaviour, bCombat task, fire pause, movement hold, danger-FSM state, assigned target, `PATH`/`MOVE` locks and rounds in his weapon, plus his distances every half second. `test_hc_locality` prints it in its "new destination and real progress" message and as `[expiry transfer] ...` lines.

## Register a probe for one launch

The runner packs the mission from the working tree when the launch starts, which can be long after it was queued when launches wait for one another: keep the registration until the run has printed `Packing`. Copy the probe into the mission, add its line to the registry after `test_hc_locality`, launch, then remove both. Never commit the registration.

```sh
T=tools/test_harness/bcombat_test.VR
P=docs/research/probes/late_orders
cp $P/test_zz_late_order.sqf $P/test_zz_attack_stop.sqf $T/tests/
# after the test_hc_locality line of $T/initServer.sqf add
#   ["test_hc_locality_zz_late_order", "tests\test_zz_late_order.sqf"],
#   ["test_zz_attack_stop", "tests\test_zz_attack_stop.sqf"],
# -k matches substrings: this runs test_hc_locality and then the late order probe in one fresh mission
python3 tools/run_tests.py --no-build --hc -j 1 -k test_settings_init,test_hc_locality --save-log tmp/lo/hl.rpt --timeout 1200
python3 tools/run_tests.py --no-build -j 1 -k test_settings_init,test_zz_attack_stop --save-log tmp/lo/as.rpt --timeout 1500
git checkout $T/initServer.sqf && rm $T/tests/test_zz_late_order.sqf $T/tests/test_zz_attack_stop.sqf
```

## Read

```sh
R="python3 -I docs/research/probes/late_orders/read.py"
$R tmp/lo/hl.rpt               # one line per lane, then the fixture check's failures per case
$R tmp/lo/hl.rpt --why         # per lane: when he and his group were back, an early enemy detection on the headless client,
                               # stops on each machine, when the order was planned, shots, frame rates
$R tmp/lo/hl.rpt --trace 0_4   # one lane's trace on both machines
$R tmp/lo/hl.rpt --fixture     # test_hc_locality's own hand-back
$R tmp/lo/as.rpt --attack      # per way: how often the moveTo ran on to the spot
$R tmp/lo/as.rpt --attack --trace 1_2
```
