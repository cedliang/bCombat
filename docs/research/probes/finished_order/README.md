# Probe: finished orders and the fire pause

Record: [fire_pause_ownership.md](../../../plans/fire_pause_ownership.md#how-often-a-finished-waypoint-costs-a-pause). How often does an order that is already carried out keep a soldier in bCombat's own cover stop from a fire pause, in 24 against 24?

```bash
P=docs/research/probes/finished_order
python3 $P/run.py --repeat 3 --randomize-order --order-seed 26121 -j auto   # the eight standard scenes, 48 fights
python3 -I $P/read.py .hemttout/test/ab/<run_id>
```

- `count.sqf` wraps the fire task's look at his orders and writes one `[FO] TASK` line for each fire task, 20 s after it began, and one `SPELL` line for each stretch without a pause. It changes nothing. Its head explains the fields.
- `run.py` puts it into a copy of `bench_teamfight` and runs that through `run_tests.py ab`, with the same build on both sides. Nothing under `tools/` is changed.
- `read.py` prints the counts and compares fire tasks refused a pause with those that took one.
