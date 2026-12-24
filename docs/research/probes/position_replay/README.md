# Readers for the replay of the position comparison

They read the logs of the [arms probe](../first_contact/arms/arms.sqf) and start nothing. The answer is in [the report](../../position_replay.md).

`PANELS` is the directory that holds `P1a` to `P7b`, `U1a` to `U1d`, `V1a` to `V2b` and `X1a` to `X4b` of the close-contact study. The logs are not in Git. Plain Python 3, no packages. Each reader uses twelve processes and takes between ten seconds and three minutes. `states.py` with `--arms all` takes a quarter of an hour.

| Reader | Tables of the report | Command, from the repository root |
| --- | --- | --- |
| [`runs.py`](runs.py) | 1, 2 and 3 | `python3 -I docs/research/probes/position_replay/runs.py PANELS` |
| | 1, the other groups | the same with `--group U80`, `U200`, `K200,K300` or `tall,advance,six` |
| [`states.py`](states.py) | 4 | `python3 -I docs/research/probes/position_replay/states.py PANELS` |
| | 4, elsewhere and by frame rate | the same with `--group U80`, `tall`, `six`, `K200` or `U200`, or with `--fps 30` or `60` |
| | 4, all arms | the same with `--arms all` |
| [`arms_replay.py`](arms_replay.py) | 3, between arms | `python3 -I docs/research/probes/position_replay/arms_replay.py PANELS --part flip` |
| | 5, and the difference taken apart | `--part weak` |
| | 6 | `--part arms`, `price`, `fit` and `rule` |
| [`damp.py`](damp.py) | 5, suppression. 4, the seven seconds after arriving | `python3 -I docs/research/probes/position_replay/damp.py PANELS` |

[`fights.py`](fights.py) turns one log into soldiers, runs and seconds of state. It holds the groups of panels, the frame floor, the table of prices and the place behind a barrier. [`stats.py`](stats.py) holds the fit inside missions.

**Definitions**

- **Contact** is the ambushers' first round. All times count from it.
- **A request** is a note `cover|requested`. It ends at the first note that he holds or arrived, that the move was abandoned or released, or that another was requested, or at his death.
- **A hit** is a moment at which a hit event fell, up to his death. Several events at the same hundredth of a second are one.
- **He sees him** if a ray to a living ambusher is more than half clear and he knows one at 3.9 or more.
- **On a run** is the time between a request and its end. **At the place** is the time between the note that he holds and the note that lets him go.
- **The place** lies 1.1 m behind the middle of the barrier, up to 0.9 m to the side nearer to him. For the walls that hide a standing man it lies behind the middle. These two figures were set on where the men who arrived came to rest, and nothing else was.
- **The first answered close round** is the first note `answer`, which every bCombat arm writes.

The random draws have fixed seeds, so a second run gives the same figures.
