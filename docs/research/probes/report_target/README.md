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

# The same with bCombat's own look

`look_gate.sqf`: a holder behind the barrier looks over it on his squad mate's report, dev feature Cover on. When does the enemy become his target? *Line* is the rule until 26 December 2026: a clear line to where the enemy really is, up to 8 m from the place reported. *2 m* is the same with the allowance of master's own opening. *Own sight* is the rule since: a sight time of his own not over 1 s old.

```bash
python3 docs/research/probes/holds_and_places/run.py docs/research/probes/report_target/look_gate.sqf 4 --ref HEAD --timeout 420 --out <folder>
python3 docs/research/probes/holds_and_places/run.py docs/research/probes/report_target/look_gate.sqf 2 --set "HP_ranges=[100,150];" --ref HEAD --timeout 420 --out <folder>
```

Engine 2.22.154089, 26 December 2026. 16 looks a case at 35 and 75 m, 8 at 100 and 150 m. Seconds from the choice, median.

| Metres | Enemy | First round: line | 2 m | own sight | Rounds in 20 s: line | 2 m | own sight |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 35 | still | 2.2 | 2.5 | 1.6 | 34 | 34 | 38 |
| 35 | walks | 1.3 | 1.2 | 1.2 | 40 | 42 | 43 |
| 75 | still | 15.6, 13 of 16 | 14.2, 11 of 16 | 11.5 | 7 | 7 | 16 |
| 75 | walks | 2.1 | 2.2 | 1.6 | 26 | 26 | 28 |
| 100 | still | 4.8 | 5.8 | 6.8 | 20 | 21 | 21 |
| 100 | walks | 2.5 | 2.3 | 2.1 | 20 | 20 | 20 |
| 150 | still | 4.0 | 3.5 | 5.2 | 14 | 14 | 13 |
| 150 | walks | 2.3 | 1.8 | 2.7 | 15 | 14 | 13 |

- **Waiting for his own sight costs up to 2 s at 100 m and beyond and nothing nearer.**
- **At 75 m against a man who stands still it is better.** The six seconds he has to fire used to run from the clear line and were over before he had seen anybody: he came down after 7 s, and Arma shows him the man after 11.
- The first version of the rule asked for the flag "he knows the man" as well. It comes about 1.5 s after the sight time, by when he could have fired, and cost him 1.0 to 1.4 s at 35 m. The rule reads the sight time alone.

The enemy is unarmed, and nobody shoots at the holder.
