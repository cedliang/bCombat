# Taken over, given back, ordered to walk

Two probes for [the adoption of the corner routine and the blind hold](../../../plans/dev_adoption.md#twelve-points-from-an-outside-check), run with the runner of [holds_and_places](../holds_and_places/README.md) on 26 December 2026, on the VR map with bCombat at `81df18d0`.

```bash
python3 docs/research/probes/holds_and_places/run.py docs/research/probes/taken_and_given_back/control.sqf 1 --hc --ref 81df18d0 --timeout 400 --out <folder>
python3 docs/research/probes/holds_and_places/run.py docs/research/probes/taken_and_given_back/control.sqf 1 --hc --ref 81df18d0 --timeout 400 --set "HP_steps_only=true;" --out <folder>
python3 docs/research/probes/holds_and_places/run.py docs/research/probes/taken_and_given_back/forced_walk.sqf 1 --ref 81df18d0 --timeout 300 --out <folder>
```

## control.sqf: a soldier who leans or steps while a player takes him

On a Headless Client, which has a player object. He is taken for 5 s by `remoteControl` (as the Zeus module does it), by `selectPlayer`, or by the module's owner variable alone, and given back.

- **Leaned out, as built then:** `bcombat_lean` was gone at once after `remoteControl` and `selectPlayer`. 8 s after his release he was still leaned, he walked leaned on an order (`aadjpknlmrunsraswrfldf_left`), and he was leaned when he stopped. With the owner variable alone the record waited and the lean was undone.
- **With a record that waits,** all three were undone. That is how `lean_exit` works since the adoption.
- **In the middle of a step of 2.8 m** (three each). The step ends as he is taken, and nobody moves him while he is held. After his release:

| Taken by | From the mark as he is given back | He then moved | From the mark 10 s later |
| --- | ---: | ---: | ---: |
| Nobody, the step ended | 2.2 m | 0.0 m | 2.2 m |
| `remoteControl` | 2.1 m | 1.3–1.5 m, back past his start | 3.4–3.6 m |
| `selectPlayer` | 2.1 m | 1.6–2.0 m, on to the mark | 0.6–0.7 m |
| The owner variable alone | 1.7–1.9 m | 0.0 m | 1.7–1.9 m |

## forced_walk.sqf: a mission's forceWalk

Six soldiers each, 10 m. The top speed over 0.3 s, m/s.

| | Free | `forceWalk true` |
| --- | ---: | ---: |
| `doMove`, upright | 6.98 | 1.93 |
| `doMove`, crouched | 4.07 | 1.52 |
| bCombat's run to cover, upright | 5.26 | 5.26 |
| bCombat's run to cover, crouched | 4.07 | 4.07 |
| A step at a corner | 1.51 | 1.50 |

The run broke the order, the step is a walk anyway. Since the adoption a forced walk refuses the run and ends one, and he goes on by a `doMove`.
