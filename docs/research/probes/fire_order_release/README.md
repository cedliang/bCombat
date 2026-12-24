# What ends a fire order

Report: [bCombat's fire order ends with hold fire](../../../plans/fire_order_release.md). `P` is this folder. Run from the repository root.

    probe() { python3 $P/run.py "$1" lanes.sqf --case "$2" --params "$(python3 -I $P/cases.py "$2")" --timeout 900 --log "$3" $4; }
    probe native native1 native1.rpt                   # plain Arma: hold fire of every kind, ways to end the order
    probe native native5 native5.rpt                   # doTarget against doFire, 250 m, 400 m and harder cases
    probe native overwatch overwatch.rpt               # doTarget against doFire with TARGET off, as in an overwatch pause
    probe bcombat mod1 base.rpt "--ref 8900e69"        # the real fire task on master
    probe bcombat mod1 head.rpt "--ref ."              # and on the working tree
    probe bcombat first_task head_first.rpt "--ref ."  # the mission's own doFire before the task
    probe bcombat safety head_safety.rpt "--ref ."     # a friend in the lane with line-of-fire safety on
    python3 -I $P/read.py native1.rpt
    python3 $P/run.py native facts.sqf --log facts.rpt # CombatModeChanged, and which queries find a helper object
    $P/fight.sh BASE HEAD bench_teamfight broken_ground_24v24_w,broken_ground_24v24_e 5 20270601
    python3 -I $P/fight_read.py tmp/fight_bench_teamfight/.hemttout/test/ab/RUN

- `lanes.sqf` plays lanes of one rifleman and one passive enemy. A lane is a label, a count and timed steps. Its header lists the steps and options, `cases.py` builds the cases, `read.py` counts rounds between the steps.
- `run.py` starts one disposable server: `native` without any mod, `bcombat` with CBA and the build of `--ref` at mod defaults.
- `fight.sh` runs base against head and base against itself at the same moment, at the shipped burst lengths. `fight_read.py` counts rounds and hits a soldier per mission pair, for both benchmarks.
