# Readers for the alarm renewal

[Plan and results](../../../plans/alarm_renewal.md)

**The renewal itself is not on `master`.** It was [closed](../../../plans/alarm_renewal.md#review-and-closing) on 24 December 2026 and lives on `claude/alarm_renewal` at `366e34b`. `funnel.py` and `reach.py` read log lines that only that branch writes. `panel.py` and `lanes.py` read any run of the same benchmarks.

All read finished `tools/run_tests.py ab` runs of this branch and need nothing but Python. Run them with `python3 -I`.

| Reader | Answers |
| --- | --- |
| `panel.py RUN [RUN ...]` | The fight per mission pair: sustained stops, late standing, ground, leaders ahead of their squads, survivors, damage, rounds, frame rate. Runs named together are one comparison |
| `funnel.py RUN [RUN ...]` | The renewal's own log lines: asked, held, ordered, and what the man did next, against men in the same state who got no order |
| `reach.py RUN[:base]` | What stands between a standing follower and an order: his refusals joined to the observer's frames |
| `lanes.py RUN` | The contact lanes of `bench_stride`: ground, standing, shots, orders |

`panel.py` uses the readers of the [larger fights baseline](../larger_fights_baseline/README.md) for the definitions they share. Their `paired_floor.py` works on these runs too.

## Running an arm

`ab` applies a forced setting to both builds, so it cannot compare a setting on and off. A build with another shipped default can be compared. From a clean checkout of the branch tip:

```bash
git worktree add --detach tmp/arm1 <tip>
sed -i '/"bcombat_alarm_renewal"/,/CBA_fnc_addSetting/s/standing still"\], 0\]/standing still"], 1]/' tmp/arm1/addons/main/config.sqf
cd tmp/arm1
python3 tools/run_tests.py ab --base <tip> --head . -k bench_teamfight \
  --scenario broken_ground_24v24_w,broken_ground_24v24_e --repeat 5 -j 4 --randomize-order --order-seed <seed>
```

Both sides are then the same code with one number changed. The review names the changed default, and the manifest records the head as an edited checkout.
