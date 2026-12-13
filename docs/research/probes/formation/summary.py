"""Summaries are per actor or cohort within a fresh mission. Arrival and exposure are distinct."""
from collections import Counter,defaultdict
from datetime import datetime
from math import dist
from statistics import median
import sys

from measure import mission,persons,episodes,first


def regroup(actor,leader):
    # Matching sample times are verified by the reader. Time the start of the qualifying interval.
    paired = zip(actor["restart"],leader["restart"])
    good = {a.frame for a,b in paired if a.pos[1]-actor["release"][1] >= 20
            and b.pos[1]-leader["release"][1] >= 20 and a.gap <= 20}
    return next((period[0].t-actor["restart"][0].t for period in
                 episodes(actor["restart"],lambda s:s.frame in good)),None)


def describe(r):
    actors = persons(r)
    for a in actors:
        lead = actors[4*a["site"]]
        sequence = a["samples"]
        pre = a["approach"]
        post = a["restart"]
        late = a["late"]
        clean = [s for s in late if s.slot and not s.alias]
        returned = [p for p in a["pauses"] if p["later"]]
        halted = [s for s in late if s.speed < .3]
        start_motion = first(post,lambda s:s.speed >= .5)
        steady = list(episodes(pre,lambda s:s.wall))
        a.update(run=r["run"],mode=r["mode"],case=r["case"],member=a["actor"]!=0,
                 progress=a["exit"]["north3"], gain20=a["exit"]["north20"],
                 departure=a["exit"]["any3"],regroup=regroup(a,lead),
                 motion=start_motion.t-r["resume"] if start_motion else None,
                 max_gap=max(s.gap for s in post),late_protected=a["wall"]>=.8,
                 wall_still=any(len(w) for w in episodes(pre,lambda s:s.wall and s.speed < .3)),
                 wall_any=bool(steady),pause_count=len(returned),
                 wall_after_gain=any(episodes(pre,lambda s:s.wall and s.speed<.3 and s.pos[1]-pre[0].pos[1]>=3)),
                 longest=max((p["duration"] for p in returned),default=0),
                 held=bool(halted) and len(halted)/len(late) >= .8,
                 alias_count=sum(s.alias for s in sequence),empty_slot=sum(not s.slot for s in sequence),
                 slot_gap=median(dist(s.pos,s.slot) for s in clean) if clean else None,
                 releases=len([x for x in a["log"] if x[2]=="released"]))
    return actors


def span(values):
    data = [x for x in values if x is not None]
    if not data:
        return "missing"
    return " / ".join(f"{x:.2f}" for x in (min(data),median(data),max(data)))


def signature(s):
    return (s.task,s.command,s.ready,s.mode,s.state,s.formation_leader,s.form_leader,s.stance,s.speed < .3)


def wait_readings(xs):
    rows = [s for a in xs for s in a["samples"]]
    fast = [s for s in rows if s.speed >= 1.5]
    moving = [s for s in fast if s.state == "WAIT"]
    print("WAIT throughout",sum(all(s.state == "WAIT" for s in a["samples"]) for a in xs),
          "WAIT samples",sum(s.state == "WAIT" for s in rows),"of",len(rows),
          "at >=1.5 m/s",len(moving),"of",len(fast))
    if moving:
        print("moving while WAIT, speed",span(s.speed for s in moving),
              "mode, ready, command",dict(Counter((s.mode,s.ready,s.command) for s in moving)),
              "plan to slot",span(dist(s.plan,s.slot) for s in moving if s.plan and s.slot))


def waypoint_change(leaders):
    """The index can already equal that of a waypoint which has yet to be added."""
    transitions = Counter()
    duration, delay = [], []
    for a in leaders:
        before = a["approach"][-1]
        issue, later = a["restart"][:2]
        def fields(s):
            return s.waypoint,s.command,s.mode,s.ready
        matched = bool(later.plan) and dist(later.plan,[0,35]) <= .01
        transitions[fields(before),fields(issue),fields(later),matched] += 1
        delay.append(later.t-issue.t)
        if a["claimed"]:
            seen = first(a["restart"],lambda s:s.command == "MOVE" and s.mode == "LEADER PLANNED"
                         and s.plan and dist(s.plan,[0,35]) <= .01)
            print("claimed leader",a["run"],a["site"],
                  "release",[(e[0]-issue.t,e[4],e[5]) for e in a["log"] if e[2]=="released" and e[0]>=issue.t],
                  "epoch at issue",issue.epoch,
                  "first matching MOVE, epoch", (seen.t-issue.t,seen.epoch) if seen else None,
                  "3 m north",a["progress"])
        if before.waypoint == issue.waypoint:
            oldest = before
            for s in reversed(a["approach"]):
                if s.waypoint != issue.waypoint:
                    break
                oldest = s
            duration.append(issue.t-oldest.t)
    print("leader index, command, mode, ready before / at / after issue, plan matches after",dict(transitions))
    print("index unchanged",len(duration),"seconds observed before",span(duration),
          "seconds to next observation",span(delay))


def indicators(xs):
    rows = [s for a in xs for s in a["samples"]]
    waits = [(a,p) for a in xs for p in a["pauses"] if p["later"]]
    matches = [(a,p,ep) for a,p in waits if a["held"] for ep in episodes(p["series"],
               lambda s: signature(s) == signature(a["approach"][-1]))]
    starts = [p["first"] for a,p in waits]
    final = [a["approach"][-1] for a in xs]
    near_plan = sum(all(s.mode == "FORMATION PLANNED" and s.plan and dist(s.plan,s.pos) <= 5
                        for s in p["series"]) for a,p in waits)
    print("ready MOVE at >=1.5 m/s on approach",
          sum(any(s.ready and s.command == "MOVE" and s.speed >= 1.5 for s in a["approach"]) for a in xs))
    print("resumed pauses",len(starts),"seconds",span(p["duration"] for _,p in waits),
          "plan <=5 throughout",near_plan,"same final readings >=2 s",
          len({(a["run"],a["site"],a["actor"]) for a,_,_ in matches}),
          "longest",span(ep[-1].t-ep[0].t for _,_,ep in matches))
    print("samples",len(rows),"empty, near self, name self, other than group, leader fields differ",
          sum(not s.slot for s in rows),sum(s.alias for s in rows),
          sum(s.form_leader==s.actor for s in rows),sum(s.form_leader!=0 for s in rows),
          sum(s.formation_leader!=s.form_leader for s in rows))
    print("within 8 m of distinct slot and over 20 m from leader",
          sum(any(s.slot and not s.alias and s.gap>20 and dist(s.pos,s.slot)<8 for s in a["samples"]) for a in xs))
    print("pre-order postures",dict(Counter(s.stance for s in final)),
          "final plan distance",span(dist(s.plan,s.pos) for s in final if s.plan))
    print("owner events",dict(Counter((x[2],x[3],x[4]) for a in xs for x in a["log"])))


def request_lines(actors):
    # Samples at exactly the logged time cannot establish the order within that frame.
    def bracket(seq,t):
        previous = first(reversed(seq),lambda s:s.t<t)
        later = first(seq,lambda s:s.t>t)
        sides = (previous,later)
        rays = tuple((s.torso,s.eye) if s else None for s in sides)
        gaps = [abs(s.t-t) for s in sides if s]
        return rays,gaps
    inputs,outputs = Counter(),Counter()
    delays = []
    for a in actors:
        events = [e for e in a["log"] if e[1]=="cover" and e[3]=="halt"]
        for i,e in enumerate(events):
            if e[2]!="requested":
                continue
            seq = a["samples"]
            rays,gaps = bracket(seq,e[0])
            recent = [s for s in seq if e[0]-2 <= s.t < e[0]]
            inputs[rays,any(s.wall for s in recent) if recent else None] += 1
            delays.extend(gaps)
            end = first(events[i+1:],lambda h:h[2] in ("holding","abandoned","released","requested"))
            if end and end[2]!="requested":
                rays,gaps = bracket(seq,end[0])
                outputs[end[2],rays] += 1
                delays.extend(gaps)
            else:
                outputs["unresolved",None] += 1
    if inputs:
        print("halt request, before/after rays and any both in prior 2 s",dict(inputs))
        print("first outcome and before/after rays",dict(outputs),"absolute time gaps",span(delays))


def release(runs):
    active = [(a,r) for r in runs for a in persons(r) if a["claimed"]]
    if not active:
        return
    cases = Counter()
    delays = []
    for a,r in active:
        s = a["restart"][0]
        cases[s.command,s.mode,s.stopped,s.form_leader==s.actor,s.alias] += 1
        release = next((e for e in a["log"] if e[2]=="released" and e[0]>=r["resume"]),None)
        if release:
            delays.append((a["actor"],release[0]-r["resume"],a["exit"]["north3"]))
    print("claims before new order",len(active),"first sample command, mode, stopped, name self, near self",
          dict(cases),"released",len(delays))
    for ids in ((0,),(1,2),(3,)):
        times = [(d,g) for i,d,g in delays if i in ids]
        if times:
            print("roles",ids,len(times),"release",span(d for d,g in times),
                  "north3 after release",span(g-d for d,g in times if g is not None))


def show(rs):
    order = sorted(rs,key=lambda r:r["worker"]["start"])
    assert len({r["run"] for r in order}) == len(order)
    for a,b in zip(order,order[1:]):
        assert datetime.fromisoformat(a["worker"]["end"]) <= datetime.fromisoformat(b["worker"]["start"])
    cases = defaultdict(list)
    check = defaultdict(set)
    for r in order:
        mode,case,window,cycles,hc = r["meta"]["params"]
        check[mode,case,window].add(r["meta"]["overlays"])
        cases[mode,r["arm"],case.split("_")[1],window].append(r)
    assert all(len(hashes)==1 for hashes in check.values()), "Separate versions of the fixture"
    for key,missions in sorted(cases.items()):
        print(key, "missions", [(r["run"],r["case"][-1]) for r in missions])
        actors = [a for r in missions for a in describe(r)]
        release(missions)
        request_lines(actors)
        waypoint_change([a for a in actors if not a["member"]])
        for member in (False,True):
            print("all members" if member else "all leaders")
            indicators([a for a in actors if a["member"]==member])
        for near in (False,True):
            for member in (False,True):
                xs = [a for a in actors if a["near"]==near and a["member"]==member]
                print("wall" if near else "open","member" if member else "leader","n",len(xs))
                wait_readings(xs)
                print("approach north gain",span(a["entry"]["last"] for a in xs),
                      "ever gained 20 m",sum(a["entry"]["north20"] is not None for a in xs),
                      "stationary behind wall >=2 s",sum(a["wall_still"] for a in xs),
                      "after 3 m gain",sum(a["wall_after_gain"] for a in xs),
                      "displacement before north3",sum(a["progress"]!=a["departure"] for a in xs))
                if near:
                    late = [s for a in xs for s in a["late"]]
                    print("late samples",len(late),"both",sum(s.wall for s in late),
                          "one",sum((s.eye == 1) != (s.torso == 1) for s in late))
                    for a in xs:
                        if member and not a["claim"] and all(
                            s.alias and s.formation_leader == s.form_leader == a["actor"] for s in a["late"]
                        ):
                            print("unclaimed member at own point throughout late window",a["run"],a["actor"],
                                  "owner entries",len(a["log"]),"command, ready, mode, both",
                                  dict(Counter((s.command,s.ready,s.mode,s.wall) for s in a["late"])))
                print("end within 20 m of leader",sum(a["samples"][-1].gap<=20 for a in xs),
                      "late self points",sum(a["approach"][-1].alias for a in xs))
                for name in ("departure","progress","gain20","regroup","max_gap","slot_gap","end_gap"):
                    ys = [a[name] for a in xs]
                    print(name,len(ys)-ys.count(None),span(ys))
                print("stationary, protected, claimed, searched, resumed after pause, episodes",
                      *(sum(a[k] for a in xs) for k in ("held","late_protected","claim","searched")),
                      sum(a["pause_count"]>0 for a in xs),sum(a["pause_count"] for a in xs))
                print("longest seconds", max(a["longest"] for a in xs),
                      "formationTask",dict(Counter(s.task for a in xs for s in a["samples"])))


if __name__ == "__main__":
    if not __debug__ or len(sys.argv) < 2:
        sys.exit("Use python3 summary.py LOG.rpt ... with assertions enabled.")
    show([mission(f) for f in sys.argv[1:]])
