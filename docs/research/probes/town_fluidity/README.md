# Town movement replay kit

[Findings](../../town_fluidity.md) · [Research queue](../../README.md)

Opt-in Altis missions on fresh Linux dedicated servers. Nothing here joins the default suite, and no gameplay file changes. The game volume is mounted read-only and the containers have no network.

| File | Role |
| --- | --- |
| [launch.py](launch.py) | Builds each arm from Git, packs one mission per run and shuffles arms inside each block |
| [server.sqf](server.sqf), [observe.sqf](observe.sqf), [swap.sqf](swap.sqf) | Boot checks, squads and recorder, recovery routines added or removed on the test soldiers |
| [travel.sqf](travel.sqf), [contact.sqf](contact.sqf), [aware.sqf](aware.sqf) | The scenes |
| [survey.sqf](survey.sqf), [sight.sqf](sight.sqf), [routes.py](routes.py), [routes.sqf](routes.sqf) | Town survey, opponent posts and the twelve routes made from them |
| [read.py](read.py), [analyse.py](analyse.py) | One row per squad, then paired comparisons by mission |
| [orders.py](orders.py), [stalls.py](stalls.py) | What followed each recovery order, and what held squads in their longest stalls |
| [replay.py](replay.py), [replay.html](replay.html), [cases.json](cases.json) | Side-by-side map replay and the four cases it shows |

## Arms

| Arm | Build | Change inside the mission |
| --- | --- | --- |
| `v125`, `master`, `combined`, `again` | `527e4d9`, `5f6d839`, `f65a95a`, `f65a95a` | None. The last is the same-build control |
| `v125_nohelper` | `527e4d9` | `bcombat_fnc_unstuck_unit` does nothing |
| `combined_helper` | `f65a95a` | The v1.25 `bcombat_fnc_unstuck_unit`, byte for byte |
| `combined_leader` | `f65a95a` | The same, for squad leaders only |
| `combined_neither` | `f65a95a` | No formation refresh |
| `combined_oldonly` | `f65a95a` | The v1.25 routine and no formation refresh |
| `v125_nocall`, `combined_nocall` | `527e4d9`, `f65a95a` | `bcombat_fnc_danger` does nothing, so only the game's own AUTOCOMBAT switches a squad into COMBAT |
| `native` | none | CBA with an empty mod folder |

Every loaded arm also gets the same three distance settings, because no player is present, and a logging call after each recovery command.

## Run it

Use the image and seeded volume from the [testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md). The [report](../../town_fluidity.md#reproduction) has the exact commands for every batch. A smoke run takes about five minutes:

```sh
python3 docs/research/probes/town_fluidity/launch.py .hemttout/test/town/smoke travel --arms v125 combined --blocks 1 -j 2
python3 docs/research/probes/town_fluidity/read.py .hemttout/test/town/smoke --json .hemttout/test/town/smoke.json
python3 docs/research/probes/town_fluidity/analyse.py .hemttout/test/town/smoke.json
```

The launcher keeps finished missions, so repeating a command resumes it. A failed mission is saved under its own name and never replaced.
