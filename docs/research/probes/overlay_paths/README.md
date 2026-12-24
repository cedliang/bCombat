# Paths for the developer overlay

Which moves raise `PathCalculated` on the soldier himself, what the event carries and how closely he keeps to it. The developer overlay (`lib/debug.sqf`) draws these plans. Arma 2.22.154089, VR, dedicated server, 25 December 2026.

| File | What it does |
| --- | --- |
| [probe.sqf](probe.sqf) | Orders, waypoints, followers and attacks on lanes of their own, for a minute. Logs the first 14 events of each soldier and a line of totals |
| [observe.sqf](observe.sqf) | Added to ordinary tests: counts, by kind of move, how often the overlay knew a path and how near the soldier was to it |
| [run.py](run.py), [server.sqf](server.sqf) | The runner, through the run queue, and the probe's mission |

```sh
hemtt build --no-bin
python3 docs/research/probes/overlay_paths/run.py --out DIR --arms none
python3 docs/research/probes/overlay_paths/run.py --out DIR --tests test_long_strides,test_attack_cover,test_cover_launch,test_steady_travel,test_c3_direct_hop,test_cover_route
grep -F '[OP]' DIR/*.rpt
```

## What was seen

One mission of the probe without mods, one of each test.

| Move | Planning mode | Event | What it holds |
| --- | --- | --- | --- |
| `doMove`, waypoint leader | `LEADER PLANNED` | One a plan, 0 to 4 frames after the order in AWARE, about 0.3 s in COMBAT | The whole way in AWARE and SAFE, 400 m too. In COMBAT about 25 m, and the next 25 m on arrival there |
| `moveTo` of a stopped soldier | `LEADER PLANNED` | The same | The whole way |
| Followers in COMBAT, SAFE and CARELESS | `FORMATION PLANNED` | Yes. In SAFE and CARELESS up to 100 a minute, in COMBAT 7 to 14 | The way to their place in the formation, a few points |
| Followers in AWARE in step with their leader, `doFollow`, a new formation | `DoNotPlanFormation` | **None** | Arma steers them without a path |
| Engine `ATTACK` | `LEADER PLANNED`, sometimes `FORMATION PLANNED` | Yes | About 25 m at a time. A soldier who attacks from where he stands raises an event with a path of no length, about four times a second |
| `doStop`, standing, turning | `DoNotPlan` | None | |

- **He keeps to it.** In the tests, soldiers on an Arma plan (either planned mode) were moving in 1,755 samples. The overlay had a path in 1,615 of them (92%), and in each of those the soldier was within 1.5 m of it. The rest are mostly the first moments of an order, or a soldier the listening started on too late.
- **An old plan is wrong at once.** A follower who went from `FORMATION PLANNED` to `DoNotPlanFormation` was over 3 m from his last plan in 139 of 178 samples. So a plan counts only while the mode, and for a soldier's own order the destination, is the one it was made for.
- The points are **ASL**, start within 0.7 m of the soldier and, on an order of his own that is planned whole, end within 1 m of the destination. The event can repeat an old plan when he arrives.
- `calculatePath` fires twice, an ordinary order once.
- **Handler numbers stay.** With three handlers of one kind on a soldier, removing the first left the third answering to its own number (`AnimChanged`, `getEventHandlerInfo`). So listeners that come and go do not disturb each other.

Not looked at: soldiers in buildings and real terrain.
