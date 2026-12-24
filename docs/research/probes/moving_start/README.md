# Moving starts

[Question, criteria and answer](../../moving_start.md) · Load the [testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md) first.

## Fights

[fights/run.py](fights/run.py) plays the ambush of the [first-contact arms](../first_contact/arms/arms.sqf) with a shipped squad in every field and follows each cover request frame by frame. [fight.sqf](fights/fight.sqf) names the records.

```sh
python3 docs/research/probes/moving_start/fights/run.py 16 --kind cover --range 80 --fps 60 --out OUT
```

The runner enters the shared queue of the main checkout by itself when there is one. Nothing under `addons/` is changed: the mission wraps `bcombat_fnc_owner_log` and `bcombat_fnc_hop_probe`, calls them as they are and reads what they return.
