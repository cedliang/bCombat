# Runs to cover that are called off

Two readers for the [study](../../called_off_runs.md). They read logs that other work left behind and start no game.

- [fights.py](fights.py): `ab` runs of `bench_teamfight` with action records. How runs end, where a run that is called off leaves the soldier and what happens to him in the next ten seconds, the wait before the first step, the runs that ran out of time, and runs under a dead leader.
- [ambush.py](ambush.py): logs of the [moving start's fights](../moving_start/README.md). The same for the walking and the standing squad in the ambush, with what he does until he is 2 m nearer. `--arm new` reads the squads with the takeover or the upright start in place of the control squads.

```sh
P=docs/research/probes/called_off
python3 -I $P/fights.py .hemttout/test/ab/ab1-093312a11c25 .hemttout/test/ab/ab1-1a880caa063f
python3 -I $P/ambush.py ARMS60 ARMS60B FIN60 ARMS30 ARMS30B FIN30 T1
```

**Limits.** The observer of the large fights looks once a second, so "at the end" is within a second of it. It names no leader while a squad's leader is dead, and that is how a run under a dead leader is told. The ambush logs only know when the first leader died, not who leads after him.
