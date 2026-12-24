# Two arms within one fight: the corner routine

For [the plan](../../../plans/corner_routine.md). A whole fight says little about a feature that one hold in six gets and that helps both sides. So the soldiers whom the routine would move are compared with each other in the same fights: a coin decides who is played as built and who goes on as without it.

- [arms.sqf](arms.sqf) — the coin. It is put at the end of `addons/main/lib/corner.sqf` in a scratch build and never committed there.
- [arms.py](arms.py) — hits dealt, hits taken, men killed and own death in the 30 s after the toss, with 95% intervals by soldier.
- [others.sqf](others.sqf) — how often a look that finds no corner would find one against another enemy he knows of. Put in the same way, changes nothing.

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

The first run of 26 December 2026 tossed the coin earlier, when a corner was offered to a holder or to a run (this file at `54662181`). It is the one that showed that moving the end of a run to the corner costs men. Since then the coin comes at the moment he would go to the corner.
