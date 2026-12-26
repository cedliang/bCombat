# Whose sight dates the squad's knowledge

[Back from a blind hold](../../../plans/blind_hold_return.md) · [what a squad knows](../../holds_and_places.md) · [a target he has not seen himself](../report_target/README.md)

`squad_clock.sqf` asks whether the engine's own list of targets can stand in for the sight times of a soldier's living squadmates. A spotter in the open sees an enemy, a squadmate stands behind a wall. After 12 s the spotter is walled in too, and he stays, dies or leaves the squad. The columns are named at the top of the script.

```bash
python3 docs/research/probes/holds_and_places/run.py docs/research/probes/blind_hold/squad_clock.sqf 1 --plain --out <folder>
```

Engine 2.22.154089, one mission, one field a case, 25 December 2026. Ages are seconds since the sight time.

| Case, 30 s after the wall | Spotter's own | Squadmate's own | Squadmate's list |
| --- | --- | --- | --- |
| Spotter stays | 26.1 | none | 25.1 |
| Spotter dead | 29.3 | none | 28.3 |
| Spotter in another squad | none | 29.2 | 28.2 |

The list is the squad's youngest sight time less 1 s, a dead member's included. A spotter who leaves passes his sight time on to the soldier who stays. `targetsQuery` cost 1.0 µs, `targetKnowledge` 7.5 µs.

The soldiers have damage switched off: without it all three were found knowing nothing, most likely killed by the walls set down beside them.

# A man who stands up does not see an enemy who stands still

`still_enemy.sqf`: a soldier kneels behind a barrier with his squadmate in the open beside him, stands up with a clear line to an enemy 75 m away and may fire. Same command with `--timeout 180`. Plain Arma, engine 2.22.154089, one mission, nine soldiers a case, 25 December 2026. Seconds from standing to his first round, and rounds in 20 s:

| Case | First round | Rounds |
| --- | --- | --- |
| The enemy walks | 0.6 to 2.4 | 30 to 33 |
| The enemy stands still | 9.3 to 10.3 | 19 to 22 |
| Still, and `reveal` at 4 | 9.6 to 10.6 | 18 to 21 |
| Still, and `doFire` | 9.3 to 10.3 | 20 to 23 |
| Still, and the soldier is set 0.5 m aside | 4.3 to 5.1 | 29 to 30 |

Arma looks again at once when the enemy moves, and otherwise only every ten seconds or so. Rising is no movement to it. `checkVisibility` shows the line at once, so a look can count as "saw" without a round. With bCombat the same holds: in six looks at a walking enemy the soldier's own sight came after 0.1 to 0.5 s and his first round after 0.9 to 1.7 s, in six at a still one neither came in the 5 to 6 s of the look, and leaving `AUTOTARGET` on, `reveal` and `doFire` changed nothing.

# Reading a comparison

`compare_holds.py` sets one side of a one-build comparison against the other, fight by fight, by the measures in the plan. It takes the folders of the runs.

`who_died.py` pools paired fights of one build and says where their soldiers died: in a hold, just after one, after a look, or without ever having held. `standing.py` says how soldiers of a squad without orders spend a fight, by command, screen and view.
