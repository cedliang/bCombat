"""A static, offline timeline for all pairs. No client-side data loading."""
import json
from pathlib import Path

from readout import screen, sight

LABELS = {"edge":"Working edge", "blind":"Inner wall", "blue":"Exposed · hold fire",
          "opposed":"Working edge · return fire", "auto":"AUTO · return fire", "turn":"Changing bearing",
          "shutter":"View closes and reopens", "rise":"Low barrier · AUTO", "report":"Screened group member"}


def track(key, seq, senses, events, shots, masks, clocks, offers):
    # Each poll is its own record. Reuse a dictionary of repeated command / task descriptions.
    states = []
    points = []
    for p,f,m in zip(seq,senses,masks,strict=True):
        if p.t>=clocks["gone"]:
            break
        u = p.body
        state = [u.stance,u.cmd,u.task.removeprefix("bcombat_fnc_task_"),int(u.claimed),u.peek]
        if state not in states:
            states.append(state)

        def hundredths(value):
            return None if value is None or value<0 else round(value*100)

        points.append([round(p.t*1000), states.index(state), hundredths(f["age"]), hundredths(f["low"]),
                       f["bodyNear"], f["fix"], None if f["view"] is None else f["view"]>.5, f["nominal"],
                       hundredths(f["fireAge"]), round(u.pressure), round(u.pos[0]*100), round(u.pos[1]*100),
                       int(screen(p.view)), int(sight(p.view)), int(m==7), int(max(p.view.eye,p.view.aim)>.5),
                       hundredths(p.view.offset) if f["target"] else None, f["shouldersNear"], int(p.view.attack), int(p.view.assigned)])
    return dict(**key,states=states,p=points,
                hits=[[s["at"],s["matched"],s["screen"]] for s in shots if s["at"]<clocks["gone"]],
                incoming=[e[2] for e in events if e[0]=="shot" and e[3] and e[5]=="primary" and e[2]<clocks["gone"]],
                requests=[[s[2],s[3][3]] for s in events if s[0]=="owner" and s[3][2]=="requested"],
                offers=[[s[4],s[3][3] if s[3] else None,s[5]] for s in offers])


def render(path:Path, tracks):
    dataset = dict(roles=LABELS, tracks=tracks)
    encoded = json.dumps(dataset, separators=(",",":"), allow_nan=False).replace("<",r"\u003c")
    page = (Path(__file__).parent/"timeline.html").read_text()
    path.write_text(page.replace("/*DATA*/",encoded))
