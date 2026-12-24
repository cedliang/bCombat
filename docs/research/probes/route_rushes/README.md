# What lies ahead of a soldier under a move order

For [Short rushes along the route](../../../plans/route_rushes.md). Orders nothing.

- [rushes.sqf](rushes.sqf) — looks every 4 s at each soldier under a move order who is shot at or whose squad knows an enemy, and writes the screened spots ahead of him. For a scratch build alone: add it to the end of `addons/main/lib/places.sqf`, build, and take it out again. It is not to be committed there.
- [rushes.py](rushes.py) — reads the looks against the plan's rule and tells what such soldiers do today.

```sh
cat docs/research/probes/route_rushes/rushes.sqf >> addons/main/lib/places.sqf
S=broken_ground_24v24_w,=broken_ground_24v24_e,=village_24v24_w,=village_24v24_e
python3 tools/run_tests.py ab --base . --head . -k bench_teamfight --scenario "=$S" --repeat 3 -j auto --action-records both --randomize-order
python3 -I docs/research/probes/route_rushes/rushes.py .hemttout/test/ab/<run> [...]
```

The same with `-k bench_close_fight --scenario =close_attack_24v24_w,=close_attack_24v24_e`, and with `-k bench_teamfight_altis --scenario =altis_village_24v24_w,=altis_village_24v24_e --world Altis`. Both sides are the same build and both count.
