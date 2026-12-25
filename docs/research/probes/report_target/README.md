# A target he has not seen himself

[Back from the corner routine](../../../plans/corner_routine.md) · [a man who stands up does not see an enemy who stands still](../blind_hold/README.md)

A soldier's squad has seen an enemy and he has not. He stands up with a clear line and leave to fire. Does `doTarget` make him fire before he has seen the man himself, and does it make him see or fire sooner? `report_target.sqf` gives him nothing, the orders bCombat gives on a clear line (`glanceAt`, `doWatch` and `doTarget` at the enemy), or `doWatch` at the place he believes the enemy at.

```bash
python3 docs/research/probes/holds_and_places/run.py docs/research/probes/report_target/report_target.sqf 2 --plain --timeout 240 --out <folder>
```

Plain Arma, engine 2.22.154089, two missions, six soldiers a case, 26 December 2026. *Facing* is the enemy's bearing from the way he faces as he stands up.

**He never fired at a man he had not seen.** 209 of the 216 fired, and at each first round his own knowledge held a sight time, with the order as without it. The other seven, all with `doWatch` at a place, neither saw nor fired in 20 s.

Seconds from standing to his first round, least to most:

| Metres | Enemy | Facing | Nothing | Target order | Watch the place |
| --- | --- | --- | --- | --- | --- |
| 35 | still | 0° | 0.3 to 2.1 | 0.2 to 1.8 | 0.3 to 2.1 |
| 35 | still | 80° | 1.2 to 2.5 | 1.6 to 1.7 | 0.9 to 2.4 |
| 35 | walks | 0° | 0.2 to 2.3 | 0.3 to 0.7 | 0.4 to 1.9 |
| 35 | walks | 80° | 1.4 to 2.4 | 1.6 to 1.8 | 1.1 to 2.2 |
| 75 | still | 0° | 10.8 to 11.5 | 10.8 to 11.4 | 10.4 to 11.8 |
| 75 | still | 80° | 10.6 to 11.8 | 10.4 to 11.2 | 10.7 to 11.7 |
| 75 | walks | 0° | 1.3 to 1.9 | 1.6 to 1.8 | 0.9 to 2.2 |
| 75 | walks | 80° | 1.6 to 3.1 | 1.6 to 1.8 | 1.2 to 2.5 |
| 150 | still | 0° | 11.0 to 11.5 | 10.6 to 11.6 | 12.4 to 13.0, 3 of 6 |
| 150 | still | 80° | 10.6 to 11.9 | 4.0 to 11.9 | 12.7 to 13.5 |
| 150 | walks | 0° | **7.7 to 9.5** | **0.6 to 0.8** | 10.2 to 13.1 |
| 150 | walks | 80° | **7.7 to 10.0** | **0.7 to 1.7** | 3.7 to 3.9, 2 of 6 |

- His own sight is what lets him fire. Up to 75 m the target order brings it no sooner.
- **At 150 m it does, if the enemy moves:** his own sight came 0.2 to 0.7 s after the order, and 1.7 to 8.5 s after he stood up without it.
- An enemy who stands still beyond 50 m is seen only at Arma's next test, some 10 s on, whatever he is told.
- `doWatch` at the place is no substitute. At 150 m it was the slowest.

Not asked: how much of this is the target and how much the look at the man himself, since `doWatch` at an enemy names him as well. The soldiers are ordinary riflemen at the harness's skill, on open VR ground.
