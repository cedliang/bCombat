# Replay the late orders study

[Results](../../late_orders.md) · [Harness](../../../../tools/AGENTS.md) · [Testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md)

The probes here answer questions the ordinary suite cannot. None is registered in the suite.

## Probes

| File | Question |
| --- | --- |
| [test_zz_late_order.sqf](test_zz_late_order.sqf) | After a group comes back from the headless client, does the soldier walk the order he is then given, with bCombat on (the expiry fixture's own steps) and off (the same lane without bCombat's calls)? Six lanes per round. Rounds (`BCT_lateRounds`): bCombat on or off, extra seconds on the headless client, `"hc"` (the round trip), `"local"` (no transfer, a `doFollow` to the leader instead) or `"stay"` (no transfer, the order at the cap), whether the enemy stays after the cap, and whether bCombat's `reveal` of a fresh sighting is allowed. Logs the soldier's knowledge of the enemy at the send and on the headless client. Needs `--hc`. |
| [test_zz_attack_stop.sqf](test_zz_attack_stop.sqf) | Does a `doStop` end a soldier's `moveTo` while the engine has him in its own `ATTACK`, and does a `doFollow` in the same frame (bCombat's cover cleanup and hand-back) undo it? `test_attack_cover` K2's fight, one way of interrupting per lane (`BCT_attackStopWays`, listed in the file's header), rotated over `BCT_attackStopRounds` rounds. Some ways first give the `moveTo` a second time, as the cover move does. bCombat is off except in the `bcombat` lanes. In the other lanes the subordinates' danger FSM is off too. No headless client needed. |
| [test_zz_stop_resume.sqf](test_zz_stop_resume.sqf) | What ends a cover `moveTo` under an `ATTACK` for good? K2's fight in many squads side by side, watched for 20 s after the interruption. `BCT_resumeWays` picks the ways of interrupting (listed in the header, bCombat's own cleanup among them), `BCT_resumeLanes` the number of squads. Logs one line per lane: how near he came to the spot, when, what his command was and how many rounds he fired. No headless client needed. |
| [test_zz_weak_prone.sqf](test_zz_weak_prone.sqf) | Does a soldier told to lie down with `setUnitPosWeak "Down"` stay down, and what does `test_initiative`'s fixture answer from each pose? `BCT_proneWays` picks the ways (in the header). No headless client needed. |
| [test_zz_eye_line.sqf](test_zz_eye_line.sqf) | How steady are the sight checks that `test_lean` and `test_edge_response` make once? 25 sites a round, every frame for 6 s. Run it with and without `--hc`. |
| [test_zz_haze.sqf](test_zz_haze.sqf) | Does a fight leave something behind that blocks an AI's sight with no object in the way, and for how long? Register it right after `test_lean`, with the harness's own clearing of smoke in `initServer.sqf` commented out. Also logs the smoke shells left and fires control rounds. Run it with and without `--hc`. |
| [test_zz_screen.sqf](test_zz_screen.sqf) | How many frames may pass between creating a soldier and hiding him before he sees an enemy 34 m off? The wall and the locks each follow after a chosen number of frames. |
| [test_zz_buried.sqf](test_zz_buried.sqf) | What shows that an order lies under an `ATTACK`, without interrupting it? Every `CommandChanged` of the group and the soldier's readable state before and after a `doMove`, `commandMove`, `doStop`, `commandStop` or `doFollow`. Then an interruption that shows what lies below, and the time until the `ATTACK` is back. |
| [test_zz_covered.sqf](test_zz_covered.sqf) | Does a `doMove` given under an `ATTACK` survive until the `ATTACK` ends? `BCT_coveredWays` picks, per squad: bCombat on or off, what he got before the order, how long until the end, how it ends (death, capture, YELLOW, `enableAttack false`, the target far off, an interruption, or a `doStop` or `doFollow` over the order) and how the `ATTACK` came about. |
| [test_zz_soft_release.sqf](test_zz_soft_release.sqf) | Is there a command that lifts a `doStop` and leaves a `doMove` alone? No enemy, bCombat off. |
| [test_zz_pulse_fire.sqf](test_zz_pulse_fire.sqf) | How many rounds does the interruption cost, with and without the `doFollow` of a hand-back? bCombat off, or on with `BCT_pulseOn`. |
| [test_zz_pulse_dofire.sqf](test_zz_pulse_dofire.sqf) | Does a script's `doFire` outlive the interruption? Rounds under BLUE afterwards. |
| [read.py](read.py) | Reads the first two from saved RPT logs. Standard library only. |

The last five log one bracketed array per soldier (`[buried]`, `[covered]`, `[soft]`, `[pulsefire]`, `[pulsedofire]`), described in each header. None needs a headless client.

The trace the first three use is committed with the suite: [`tests/handback_trace.sqf`](../../../../tools/test_harness/bcombat_test.VR/tests/handback_trace.sqf). It logs, on each machine, every change of the soldier's locality, command, planned destination, animation, forced speed, stance, behaviour, bCombat task, fire pause, movement hold, danger-FSM state, assigned target, `PATH`/`MOVE` locks and rounds in his weapon, plus his distances every half second. `test_hc_locality` prints it in its "new destination and real progress" message and as `[expiry transfer] ...` lines.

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
