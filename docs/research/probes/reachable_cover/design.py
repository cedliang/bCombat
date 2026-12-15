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
ARMS = ("A", "B", "C", "D", "E", "F", "H", "I", "G", "K", "S", "N", "M", "P", "J")
COST = ("costWall","costTown","costDense","costOpen","costStay")
REFERENCE = ("refWall","refTown","refDense","refPair")
GROUP = ("group","groupReverse","groupWide")
SMOKE = ("smokeEmpty","smokeTurn")
BURST = (*GROUP,*SMOKE,"controls","townBurst","stay","detour","straight")
GATE = ("streetGate","streetGateDamage")
LOTS = ("lots","lotsAA")
CONFIRM = ("streetCheck","streetCheckDamage",*GATE)
STREET = ("street","streetDamage","streetAA",*CONFIRM,*LOTS)
MATERIALS = ("Land_Mil_WallBig_4m_F", "Land_HBarrier_5_F", "Land_Wall_IndCnc_4_F",
             STONE, "Land_HBarrier_3_F", "Land_HBarrierWall4_F")
PANELS = (*STREET,*BURST,*REFERENCE,"course","concrete","stone","survey","models","obstruction",
          "materials","bearings",*COST)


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
    if panel in ("materials","bearings"):
        return [MATERIALS[i % 6],6,0,(90,270)[(i//6) % 2],0 if panel == "materials" else (-15,15)[(i//6) % 2]]
    if panel == "obstruction":
        return [CONCRETE,6,0,(90,270)[(i//4) % 2],0,("lane","taken","return","long")[i % 4]]
    raise ValueError(panel)


def assignments(panel, r, arms):
    """Rotate modulo nine so each role visits all sites even within a travel direction."""
    if panel in STREET:
        # Each town sees both treatments at each fixed start. No claims of paired simulation seeds.
        order = ["A","G","G","A"] if panel != "streetAA" else ["A"]*4
        if panel in CONFIRM:
            order = ["G","K","K","G"] if panel not in GATE else ["J","K","K","J"]
        if panel in LOTS:
            order = ["A","J","J","A"] if panel=="lots" else ["A"]*4
        return [[i,order[(i+r-1)%4],((r-1)//4)%2] for i in range(4)]
    if panel in COST:
        if not 2 <= len(arms) <= 12 or len(arms) != len(set(arms)):
            raise ValueError("Supply distinct profiles")
        return list(arms)
    if len(arms) != 4 or len(set(arms)) != 4:
        raise ValueError("Choose four distinct treatments")
    if panel in BURST:
        subjects = []
        for site in range(4):
            if panel == "townBurst":
                index = (r-1) % 4
                if ((r-1)//8) % 2:
                    index = 3-index
                subjects.append([site,arms[index],panel,sign(r),((r-1)//4)%2])
            else:
                kind = ("continue","stop","locked","straight")[(r-1)%4] if panel=="controls" else panel
                flip = sign(1+(r-1)//4) if panel=="controls" else sign(r)
                arm = arms[(site+r-1+(r-1)//4)%4]
                subjects.append([site,arm,kind,flip,((r-1)//2)%2])
        return subjects
    if panel in ("survey","models",*REFERENCE):
        return []
    sets = [[k, a, *layout(panel, r, k)] for k in range(2) for a in arms]
    # Repeat first treatment at another site. The new unit has its own engine state.
    extra = (r // 2) % 2
    sets.append([extra, arms[0] + "_repeat", *layout(panel, r, extra)])
    order = [sets[(i + (r - 1) * 4) % 9] for i in range(9)]
    return order
