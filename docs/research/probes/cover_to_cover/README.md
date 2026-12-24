# What the places near a soldier without orders offer

For [Cover to cover with no order](../../../plans/cover_to_cover.md#the-trace).

- [place_trace.py](place_trace.py) — reads the PLACE and SPOT lines of level 2 (`addons/main/lib/places.sqf`) against the plan's four stop rules. The worth is written again in it, so that other weights can be tried on the same logs.

```sh
S=close_free_24v24_w,=close_free_24v24_e,=waypointless_shift_24v24_w,=waypointless_shift_24v24_e
python3 tools/run_tests.py ab --base . --head . -k bench_close_fight,bench_teamfight --scenario "=$S" --repeat 3 -j auto \
    --action-records both --action-trace --randomize-order
python3 -I docs/research/probes/cover_to_cover/place_trace.py .hemttout/test/ab/<run>
```

Both sides are the same build and both count. For Altis: `-k bench_teamfight_altis --scenario =altis_village_24v24_w,=altis_village_24v24_e --world Altis`. Only squads without a waypoint are looked at.

## What a trip in RED earns

For [the trial of trips in RED](../../../plans/cover_to_cover.md#the-trial-of-trips-in-red).

- [trips.sqf](trips.sqf) — a coin at the moment a soldier would go. For a scratch build alone: add it to the end of `addons/main/lib/places.sqf`, build, and take it out again. It is not to be committed there.
- [trips.py](trips.py) — compares the two arms within the fights. `--funnel` tells what stood in the way of a search, what a search costs and how the trips ended. `--body` tells what the runs took and cost, and whether a step beside the new place shows an enemy.

```sh
cat docs/research/probes/cover_to_cover/trips.sqf >> addons/main/lib/places.sqf
S=close_free_24v24_w,=close_free_24v24_e,=close_red_24v24_w,=close_red_24v24_e
python3 tools/run_tests.py ab --base . --head . -k bench_close_fight --scenario "=$S" --repeat 6 -j auto \
    --force-setting bcombat_dev_cover=true --action-records both --randomize-order
python3 -I docs/research/probes/cover_to_cover/trips.py .hemttout/test/ab/<run> [--funnel]
```

For the village: `-k bench_teamfight_altis --scenario =altis_free_24v24_w,=altis_free_24v24_e --world Altis`.
