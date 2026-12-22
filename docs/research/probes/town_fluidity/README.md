# Town movement replay kit

[v1.25 comparison](../../town_fluidity.md) · [Moving faster in COMBAT](../../combat_strides.md) · [Research queue](../../README.md)

Opt-in Altis missions on fresh Linux dedicated servers. Nothing here joins the default suite, and no gameplay file changes. The game volume is mounted read-only and the containers have no network.

| File | Role |
| --- | --- |
| [launch.py](launch.py) | Builds each arm from Git, packs one mission per run and shuffles arms inside each block |
| [server.sqf](server.sqf), [observe.sqf](observe.sqf), [swap.sqf](swap.sqf) | Boot checks, squads and recorder, recovery routines added or removed on the test soldiers |
| [travel.sqf](travel.sqf), [contact.sqf](contact.sqf), [aware.sqf](aware.sqf) | The scenes |
| [survey.sqf](survey.sqf), [sight.sqf](sight.sqf), [routes.py](routes.py), [routes.sqf](routes.sqf) | Town survey, opponent posts and the twelve routes made from them |
| [read.py](read.py), [analyse.py](analyse.py) | One row per squad, then paired comparisons by mission |
| [orders.py](orders.py), [stalls.py](stalls.py) | What followed each recovery order, and what held squads in their longest stalls |
| [fluid.sqf](fluid.sqf), [slots.py](slots.py) | Prototypes for moving faster in COMBAT, as mission code or as a small config addon |
| [challenge.sqf](challenge.sqf), [challenge.py](challenge.py) | Nine kinds of later order given to a squad on the move, and which of them won |
| [mode.sqf](mode.sqf) | What a brief AWARE on one soldier does to later behaviour orders. Read the `[TF] mode` lines by hand |
| [march.sqf](march.sqf) | The crossing carried on for another 900 m, to see whether a squad keeps stretching |
| [moving_spot.py](moving_spot.py) | Whether soldiers stand still more while their planned spot is moving |
| [paths.sqf](paths.sqf), [walls.py](walls.py) | Every path the squads get, and where soldiers went through something solid |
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
| `strides` | `99febf8` | None. The combined build with [long strides](../../../plans/long_strides.md) and the 12 s leader pause that revision had |
| `strides_20` | `99febf8` | Leader pause 20 s, today's default |
| `strides_rest` | `99febf8` | Leader pause so long that the leader's stops stay Arma's own |
| `strides_alarm` | `6a40580` | None. Before it told an ordered COMBAT from Arma's own alarm |
| `strides_again` | `1b40102` | None. Plans and follows again before a wall. Tried and left out |
| `strides_paths`, `strides_again_paths`, `combined_paths`, `v125_paths` | as above | Logs every path |
| `combined_aware` | `f65a95a` | Later orders only. The squads travel in AWARE |
| `strides_gap` | `2e68e9e` | None. The first version, whose leader waited for a man more than 25 m back |
| `p_…` | `f65a95a` | One prototype each. The names and their settings are at the top of [fluid.sqf](fluid.sqf). `p_slot<percent>` adds the fifth formation value, with `L` for the leader's place too |
| `native` | none | CBA with an empty mod folder |

Every loaded arm also gets the same three distance settings, because no player is present, and a logging call after each recovery command.

## Run it

Use the image and seeded volume from the [testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md). The [report](../../town_fluidity.md#reproduction) has the exact commands for every batch. A smoke run takes about five minutes:

```sh
python3 docs/research/probes/town_fluidity/launch.py .hemttout/test/town/smoke travel --arms v125 combined --blocks 1 -j 2
python3 docs/research/probes/town_fluidity/read.py .hemttout/test/town/smoke --json .hemttout/test/town/smoke.json
python3 docs/research/probes/town_fluidity/analyse.py .hemttout/test/town/smoke.json
```

The later orders take under three minutes a mission. `read.py` skips them, so score them on their own:

```sh
python3 docs/research/probes/town_fluidity/launch.py .hemttout/test/town/orders challenge --arms v125 combined strides --blocks 9 -j 9
python3 docs/research/probes/town_fluidity/challenge.py .hemttout/test/town/orders
```

The launcher keeps finished missions, so repeating a command resumes it. A failed mission is saved under its own name and never replaced.
