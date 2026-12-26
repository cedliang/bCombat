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
    python3 $P/run.py native command_names.sqf --case names --log names.rpt # what currentCommand returns after each order
    $P/fight.sh BASE HEAD bench_teamfight broken_ground_24v24_w,broken_ground_24v24_e 5 20270601
    python3 -I $P/fight_read.py tmp/fight_bench_teamfight/.hemttout/test/ab/RUN

- `lanes.sqf` plays lanes of one rifleman and one passive enemy. A lane is a label, a count and timed steps. Its header lists the steps and options, `cases.py` builds the cases, `read.py` counts rounds between the steps.
- `run.py` starts one disposable server: `native` without any mod, `bcombat` with CBA and the build of `--ref` at mod defaults.
- `fight.sh` runs base against head and base against itself at the same moment, at the shipped burst lengths. `fight_read.py` counts rounds and hits a soldier per mission pair, for both benchmarks.

## What `currentCommand` returns under a fire or attack order

One run of `command_names.sqf` on plain Arma 2.22, 26 December 2026: three riflemen, one passive enemy at 70 m, the member sampled every 50 ms after each order.

| Order to the member | `currentCommand` |
| --- | --- |
| none, `doWatch`, `doTarget`, `commandTarget` | empty |
| `doFire`, `commandFire`, also in hold fire | empty |
| `doSuppressiveFire`, `commandSuppressiveFire` | `Suppress` |
| `doMove` / `doStop` | `MOVE` / `STOP` |
| Arma's own attack (RED, COMBAT, attack enabled), 30 s, two members | `ATTACK` in 801 of 904 samples, else empty |
| `doFire` or `commandFire` during that attack | `ATTACK` |

- A fire order is not a command in this sense: it leaves `currentCommand` as it was.
- Neither `ATTACKFIRE` nor `ATTACK AND FIRE` appeared, here or in 1,303 run logs kept since 20 December.
- The 2.22 Linux server binary holds `ATTACK AND FIRE` in its table of command names, between `HEAL SELF` and `CARRY SOLDIER` and beside `GET IN`, `GET OUT` and `FIRE AT POSITION`. `ATTACKFIRE` is nowhere in that binary. Found by searching the seeded server volume, mounted read-only, for the strings.
- HEMTT's lint `L-S62` takes the values a command can return from the wiki's page, which lists `ATTACKFIRE` and not `ATTACK AND FIRE`. On this evidence the wiki's name is the doubtful one. What order produces `ATTACK AND FIRE` is not known: *verify* if it ever matters.
