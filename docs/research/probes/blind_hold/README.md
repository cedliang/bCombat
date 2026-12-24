# Whose sight dates the squad's knowledge

[Back from a blind hold](../../../plans/blind_hold_return.md) · [what a squad knows](../../holds_and_places.md)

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
