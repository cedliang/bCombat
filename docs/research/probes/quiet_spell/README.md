# Five quiet minutes at a town post

[Results](../../quiet_spell.md) · [Town scene](../town_corners/README.md)

From the repository root, on the revision in the report and with a
clean addon and harness. Use a fresh directory. Normal mission time.

```sh
D=docs/research/probes/quiet_spell
O=.hemttout/quiet/panel
python3 -B "$D/test_read.py"
python3 -B "$D/run.py" --out "$O" --slots 1 --town Sofia --arm on
python3 -B "$D/run.py" --out "$O" --resume
python3 -B "$D/read.py" "$O" --csv .hemttout/quiet/ledger
python3 -B "$D/tables.py" "$O"
```

Each of the first two observed slots (1 and 3) in each town gets a
return. Slot 4 gets a MOVE at 210 s. Both arms use both dev switches.
Only the combat cover variable differs. The first mission counts in
the panel. Resume requires its revision, addon digest and fixture to
match. The reader's `--partial` allows examining a subset.

For the [quiet hold comparison](../../../plans/own_halt_cover.md#staying-at-cover-through-a-quiet-spell-27-december-2026),
use a different directory. Both arms use combat cover and the memory
fallback. Only `bcombat_halt_keep` differs. The comparison accepts a
working build and records the addon patch digest alongside the revision.

```sh
O=.hemttout/keep/panel
python3 -B "$D/run.py" --keep --out "$O"
python3 -B "$D/keep.py" "$O"
```

`keep.py` counts the watcher's pulses in the owner log and uses
the fatal Hit when available, otherwise the Killed stance and the
last frame's hold. It resamples whole pairs for the interval tables.

For [looks on memory](../../../plans/look_on_memory.md) the enemy comes back 50, 80
or 115 s after he broke off, on foot from where he hid, and is followed for 120 s.
The MOVE follows after 120 s. Both dev switches are
on, with their variables as built. The three variables of the looks differ together.
`observe.sqf` then logs each look from a hold: what it was chosen on, how old the
sighting was, how it ended, whether it showed a man, and how far the enemy
really was from the place. `look.py` pairs the fights and resamples whole pairs.

```sh
O=.hemttout/look/panel
python3 -B "$D/run.py" --look --out "$O" --repeat 1 2
python3 -B "$D/look.py" "$O"
```

- `run.py` borrows the town coordinates, slots, server entry point and
  queued dispatch. It packs private copies of the reservation purge,
  halt state, grenade and owner checks, weapon caches, memory and
  opening geometry. It checks the edits against the source.
- `scene.sqf` runs the southern column against the perimeter squad,
  withdraws the attackers and returns them or gives the defenders
  their single waypoint. The scene does not consult observer results.
- `observe.sqf` reads hold identities, the owner log, sight, shots,
  hits, nearby rounds and the estimate of each enemy. It mirrors
  renewal up to the first refusal, without executing a renewal.
- `angles.sqf` tests geometry for the old sightings. The direction,
  error samples and possible poses are fixed before checking where
  an enemy really is.
- `read.py` checks the roster clock, settings, hold and memory links.
  It can export the individual samples, estimates, angles and lives.
  `tables.py` prints the tables and per-hold ledger. `test_read.py`
  exercises the reader and private copies without a game server.

Times in the raw log are mission seconds. A soldier is identified
by his zero-based place in the eight-man roster. Shots and deaths
number the column from 8, estimates and memories from 0. Hold
identifiers are local to one fight. A negative age means no date.
An angle's outcome is −1 for no opening, 0 for no man, 1 for a man
and 2 for the remembered man. Generated logs and exports stay local.
