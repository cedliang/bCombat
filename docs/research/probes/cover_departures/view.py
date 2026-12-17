"""Build a self-contained viewer for selected actors and missions, from the verified RPTs."""
import argparse
import json
from pathlib import Path

from journal import Mission
from measure import mask, switches


def episode(m, i, t):
    frames, events = [], []
    def xy(pos):
        return [round(p-v,2) for p,v in zip(pos[:2],m.start.data[0][:2])]
    for p in zip(*m.polls):
        e = p[i]
        s = e.state
        frames.append([e.t, [xy(x.state.pos)+[int(bool(x.sees)),int(x.state.stop)] for x in p],
                       s.pose,s.cmd,s.plan[1],s.task.removeprefix("bcombat_fnc_task_"),
                       s.level,s.stop,s.own,mask(e.sees),mask(e.screens),mask(e.useful),
                       s.attack if e.t<m.gone.t else -1, s.plan[0][:2], s.goal[:2]])
    for e in m.tracks[i]:
        if e.kind=="owner":
            note = " · ".join(str(k) for k in e.data if k)
        elif e.kind=="shot" and m.impacts(e):
            note = f"Shot linked to E{mask(m.impacts(e))} · screened from {mask(e.screens)}"
        elif e.kind=="impact" and e.data[1]>=12 and e in m.hits.get(e.data[0],[])[:1]:
            note = f"Incoming impact from E{e.data[1]-12}"
        elif e.kind=="claim":
            note = f"Movement claimed · saved {e.data[2][:2] or 'no point'}"
        elif e.kind=="choice":
            scores = {}
            for action,score in e.data[10]:
                scores[action] = max(scores.get(action,-1e5),score)
            options = ", ".join(f"{name} {value:.1f}" for name,value in scores.items())
            note = f"E{e.data[1]} · {e.data[9]} won · {options}"
        else:
            continue
        events.append([e.t,note])
    for r in switches(m):
        if i in (r["i"],r["to"]):
            events.append([r["at"],f"E{r['shooter']} switched from {r['i']} to {r['to']}"])
    events.extend([[m.private.t, f"Individual move · soldier {m.private.i}"],
                   [m.turn.t,"Group turns west"],[m.gone.t,"Opponents removed"]])
    walls = [xy(e.data[1])+[e.data[0]] for e in m.events if e.kind=="wall"]
    return dict(run=m.run,actor=i,case=m.case,frames=frames,events=sorted(events,key=lambda x:x[0]),
                walls=walls,start=t,control=m.control,opening=m.opening)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("out",type=Path)
    p.add_argument("traces",nargs="+",help="path.rpt,actor,initialSecond")
    args = p.parse_args()
    data = []
    for trace in args.traces:
        path,i,t = trace.split(",")
        data.append(episode(Mission(Path(path)),int(i),float(t)))
    page = Path(__file__).with_name("timeline.html").read_text()
    blob = json.dumps(data,separators=(",",":")).replace("<","\\u003c")
    args.out.write_text(page.replace("/* LOG */",blob))


if __name__=="__main__":
    main()
