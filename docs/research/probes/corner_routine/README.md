# Two arms within one fight: the corner routine

For [the plan](../../../plans/corner_routine.md). A whole fight says little about a feature that one hold in six gets and that helps both sides. So the soldiers whom the routine would move are compared with each other in the same fights: a coin decides who is played as built and who goes on as without it.

The scripts are of the time when the routine stood behind the dev features `bcombat_dev_body` and `bcombat_dev_cover`. Since the [adoption](../../../plans/dev_adoption.md) both lines are on by default and the two switches are gone. On such a build leave out the lines that read or set them, and the `--force-setting` below.

- [arms.sqf](arms.sqf) — the coin. It is put at the end of `addons/main/lib/corner.sqf` in a scratch build and never committed there.
- [known.sqf](known.sqf) — the same coin for corners against the other enemies he knows of ([plan](../../../plans/corner_known_enemies.md)), with the dev features Body and Cover both on. Read with `arms.py`, which then tells the corners apart by whom they are for, who sent him and who else could see him there, and with [known.py](known.py) for the looks, their cost and the turns.
- [arms.py](arms.py) — hits dealt, hits taken, men killed and own death in the 30 s after the toss, with 95% intervals by soldier.
- [others.sqf](others.sqf) — how often a look that finds no corner would find one against another enemy he knows of. Put in the same way, changes nothing.
- [hush.sqf](hush.sqf) — the coin for holding his fire while hidden: the soldiers go to the corner alike, and one half may fire. Put in the same way, read with `arms.py`, and its own lines `[CRH]` count the rounds fired while hidden.
- [stride.sqf](stride.sqf), read with [stride.py](stride.py) — a coin for every step: the stride alone, with `MOVE` off, or with a path to the mark. Only fights show the difference.
- [test_probe_hold_fire.sqf](test_probe_hold_fire.sqf), [test_probe_stride_free.sqf](test_probe_stride_free.sqf) — whether his fire and Arma's planner can be kept off without switching a feature of his off. Tests for the harness: copied into its `tests` folder, named in `initServer.sqf`, run with `--pool -k test_probe_`, never committed there. The second one found nothing wrong with a stride alone, because its soldiers had not walked to their place before. `stride.sqf` is the answer that counts.
- [test_probe_hold_leak.sqf](test_probe_hold_leak.sqf) — how tight the hold of his fire by the shot timer is, with more men and for longer. Run in the same way.
- [guard.sqf](guard.sqf), read with [guard.py](guard.py) — what the look for enemies who have a held man in view costs, how often it finds one during a step, and a coin for every step: his fire given back, or held all the same. Put at the end of `corner.sqf`, both dev features on.
- [test_probe_launcher.sqf](test_probe_launcher.sqf), read with [launcher.py](launcher.py) — a soldier with a launcher, or with a rifle only, hidden at a corner when a vehicle comes. Lanes, run like the other tests here.
- [aimed.py](aimed.py) with [test_probe_aimed.sqf](test_probe_aimed.sqf) — [why the run that was aimed at the corner lost](../../../plans/corner_routine.md#why-the-aimed-run-lost), from fights already held. `aimed.py data` writes the recorded places to `aimed_data.txt`. The probe stands them on the same ground and asks the engine for the lines, without a fight. `aimed.py read` puts its answers and the logs together. The data file goes beside the probe into the harness's `tests` folder and is not committed. It reads the observer's own lines of the [team fight benchmark](../../../../tools/AGENTS.md).

For [the merged build](../../../plans/corner_routine.md#the-merged-build), this routine beside the body's run to cover. Both dev features on. The first three are tests for the harness, copied in like the others here:

- [test_probe_meeting.sqf](test_probe_meeting.sqf), read with [meeting.py](meeting.py) — where he stands at the hold, a second later and at the seat, and what an enemy sees of him on the way, with and without the parts of the run that decide where he stops.
- [test_probe_unled.sqf](test_probe_unled.sqf) — what the routine does while the squad has no leader, whether a step works under the speed cap of that hold, and the kneel against the rule that lays a holder down.
- [test_probe_step_order.sqf](test_probe_step_order.sqf) — a `doMove` or a `moveTo` in the middle of a step, in every part of it: is it carried out?
- [held.sqf](held.sqf), read with [held.py](held.py) — every hold of a fight: how he came there, whether the routine found a corner, how he stood, with and without a leader. Put at the end of `corner.sqf`, only looks.

```sh
cat docs/research/probes/corner_routine/arms.sqf >> addons/main/lib/corner.sqf
S=close_free_24v24,close_attack_24v24,broken_ground_24v24
python3 tools/run_tests.py ab --base . --head . -k bench_close_fight,bench_teamfight --scenario "$S" --repeat 4 \
    --force-setting bcombat_dev_body=true --randomize-order --order-seed 21 --action-records both
git checkout addons/main/lib/corner.sqf
python3 -I docs/research/probes/corner_routine/arms.py .hemttout/test/ab/<run>
```

Both sides of `ab` are the same build here and both count. With `--scenario` name the scenes with their ends, `_w` and `_e`.

What the coin holds still: all that leads up to it is alike in both arms and gives no command, the soldiers are of one kind, and the fight is the same. What it does not: a soldier of one arm can shoot the soldier of the other, or draw fire away from him, and one man can be tossed for several times.

The first run of 25 December 2026 tossed the coin earlier, when a corner was offered to a holder or to a run (this file at `54662181`). It is the one that showed that moving the end of a run to the corner costs men. Since then the coin comes at the moment he would go to the corner.
