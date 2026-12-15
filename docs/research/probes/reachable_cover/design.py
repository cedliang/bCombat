"""Study pins and deterministic assignments. No gameplay dependency."""
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
GAME = "9ad144b48a22e056dc0c54e07a79a71dbecd2601"
HARNESS = "80981489783ef70dcf991b51c2dc90b2c79fa459"
SHARED = ["addons", ".hemtt", "tools", *("docs/research/probes/" + name for name in
          ("run.py", "records.py", "server.sqf", "cover_freeze"))]
CONCRETE = "Land_CncWall4_F"
STONE = "Land_Stone_8m_F"
ARMS = ("A", "B", "C", "D", "E", "F", "H", "I", "G", "K", "S")
COST = ("costWall","costTown","costDense","costOpen","costStay")
PANELS = ("course", "concrete", "stone", "survey", *COST)


def sign(r):
    return 1 if r % 2 else -1


def layout(panel, r, k):
    """The two matched sets use the same handedness in a mission."""
    i = (2 * ((r - 1) // 2) + k) % 18
    if panel == "course":
        return [CONCRETE, (4.5, 5.5, 8)[i % 3], (-1.2, 0, 1.2)[(i // 3) % 3],
                (90, 270)[i // 9], 0]
    if panel in ("concrete", "stone"):
        return [CONCRETE if panel == "concrete" else STONE, 6, 0,
                (90, 270)[(i // 3) % 2], (-20, 0, 20)[i % 3]]
    raise ValueError(panel)


def assignments(panel, r, arms):
    """Rotate modulo nine so each role visits all sites even within a travel direction."""
    if panel in COST:
        if not 2 <= len(arms) <= 12 or len(arms) != len(set(arms)):
            raise ValueError("Supply distinct profiles")
        return list(arms)
    if len(arms) != 4 or len(set(arms)) != 4:
        raise ValueError("Choose four distinct treatments")
    if panel == "survey":
        return []
    sets = [[k, a, *layout(panel, r, k)] for k in range(2) for a in arms]
    # Repeat first treatment at another site. The new unit has its own engine state.
    extra = (r // 2) % 2
    sets.append([extra, arms[0] + "_repeat", *layout(panel, r, extra)])
    order = [sets[(i + (r - 1) * 4) % 9] for i in range(9)]
    return order
