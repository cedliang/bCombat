# A • Rifle transitions and animation lengths

Follow the [shared instructions](../README.md). From this worktree's root

```sh
python3 docs/research/probes/body_floor/a/run.py
```

Compare the three generated TSVs in `.hemttout/test/body-a/` with the copies here. The run prints the achieved caps, census, number of declarations, successful reads, tiny values, misses and mismatches. `--read` just recounts both logs. Two fresh plain VR servers, no CBA, bCombat or connected player. No fire. Sixteen local riflemen in separate groups 20 m apart from (3000,3000), MOVE disabled, reused in config order. The harness also reported its usual pre-mission Linux content notice.

## Read in configuration

[States](states.tsv) and [links](links.tsv) come from the effective CfgMovesMaleSdr States of the running game. Of 5,575 enumerated classes the explicit name filter in [probe.sqf](probe.sqf) retains 62. It selects stopped and forward raised and lowered rifle states starting upright, kneeling or prone, plus associated connectors and step-overs. It misses other weapons, directions, gestures, action-map aliases and differently named connectors. The 452 declarations retain their field and direction as written, including self-links and repetitions. No weight is treated as a time.

From `amovppnemstpsraswrfldnon` the outgoing InterpolateTo list includes two rise clips. Append `_amovpknlmstpsraswrfldnon` or `_amovpercmstpsraswrfldnon`. Each in turn lists the corresponding raised forward Mrun. Neither raised run appears directly on that prone state. A separate `_amovpercmsprslowwrfldf` leads via ConnectTo to its `_2` and from there via InterpolateTo to `amovpercmevasraswrfldf`. These are candidate paths. The engine's choice of path is unconfirmed here.

## Run on the server

[Duration cells](cells.tsv) are the third field of getUnitMovesInfo on first observing each requested state after switchMove, one read per man within a 0.32 s observation window. Use BF_clock at issue. Discard displacement for this inventory because replacing one state mid-clip contaminates the next start. No body completion, clean exit or player speed is inferred. For each cap the control compares 16 copies of the same state with contrasting durations in different states and compares each read with the configured speed (reciprocal when positive, magnitude when negative, tolerance 0.0001 s).

At requested 30 and 60 fps (observed 30.12 and 62.06), all 992/992 reads at each cap agreed with the rule. No misses, no harness script diagnostics. Six stationary states accounted for 96/992 tiny values per cap. Each value below is the median, minimum and maximum in 16/16 reads at **each** cap.

| Action | Floor field (s) | Arma's soldier (s) | bCombat today (s) | Gap (s) | Drive | Risk |
| --- | --- | --- | --- | --- | --- | --- |
| Prone to kneeling / upright clip | 1.01235 / 1.65432 | No order | No mod | Unknown | switchMove exposed both states | Motion can blend out early |
| Prone sprint connector, first / second clip | 1 / 10 | No order | No mod | Unknown | Same | Adding the fields cannot predict the start |
| Upright / kneeling raised run cycle | 1.46083 / 1.66667 | No order | No mod | Unknown | Same | One cycle is not a distance threshold |
| Stationary states | 1e-10 | No order | No mod | Unknown | Same | Unusable as a duration |

No frequency or saving follows from metadata. Smallest execution check is to queue the desired run from a settled source stance and record actual state changes and distance crossings, as in the movement parts.
