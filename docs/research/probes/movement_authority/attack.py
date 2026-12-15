"""Owner-side evidence while the engine shows ATTACK. Record misses before comparing outcomes."""
import math
from statistics import median


def require(ok, why):
    if not ok:
        raise ValueError(why)


def dist(a, b):
    return math.dist(a[:2], b[:2])


ATTACK = {"ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"}


def validate(m):
    sites, seed, misses = (m.unique(key) for key in ("site", "seed", "miss"))
    require(set(sites) == set(range(9)) == set(seed), "incomplete site panel")
    require(len(set(v[1] for v in sites.values())) == 9, "reused contact")
    require(set(m.inputs).isdisjoint(misses) and m.inputs.keys() | misses.keys() == sites.keys(), "accounting")
    for key, row in m.inputs.items():
        require(row[-1] == sites[key][1], "wrong stimulus")
        if m.case in {"prior", "unwind", "masked", "veiled"}:
            require(seed[key][0][row[0]] == "STOP", "STOP absent before contact")
    return misses


def hidden(m):
    misses = validate(m)
    for k in sorted(m.inputs):
        j, act, how, goal, other, sibling, enemy = m.inputs[k]
        z = m.marks(k, "original", "buried", "pre", "post", "beforeReturn", "afterReturn", "withdraw", "end")
        t, f, s, *_ = z["pre"]
        cut = z["beforeReturn" if m.case == "unwind" else "withdraw"][1]
        # Include the immediate post-order read and subsequent engine frames, never the return command.
        history = [x for x in m.samples[k] if f <= x[2] < cut and x[0] in {"frame", "post"}]
        require({x[2] for x in history} == set(range(f, cut)) and z["post"][1] == f and z["end"][0] -
                z["withdraw"][0] >= 13.95, "missing dense observation")
        require(z["original"][2][0] in ATTACK and enemy in z["original"][2][14:16], "assignment")
        events = m.commands(k, f, cut)
        paths = [p for p in m.paths[k] if f <= p[1] < cut]
        tail = [x for x in m.samples[k] if x[2] > z["withdraw"][1]]
        states = [x[3] for x in history]
        end = z["end"][2]
        changed = [i for i in range(len(s)) if any(v[i] != s[i] for v in states)]
        # Unknown also includes an order which may never have taken effect.
        western = [x for x in tail if x[3][0:2] == ["MOVE","LEADER PLANNED"] and dist(x[3][2], goal) < 0.1]
        surfaced = [e for e in m.commands(k, z["withdraw"][1]) if e[3] == "MOVE" and
                    e[5][1] == "LEADER PLANNED" and dist(e[5][0], goal) < 0.1]
        eastern = any(x[3][0] == "MOVE" and dist(x[3][2], other) < 0.1 for x in tail)
        yield dict(key=k, action=act, handback=how, role=j, misses=len(misses), start=z["original"][2][1],
                   firstStop=z["buried"][2][0], seconds=round(history[-1][1]-t, 3), frames=cut-f,
                   valid=s[0] in ATTACK and enemy in s[14:16],
                   layered=all(v[0] in ATTACK and enemy in v[14:16] for v in states),
                   same=not changed, changed=str(changed), commands=len(events),
                   labels=" ".join(e[3] for e in events), paths=len(paths),
                   revealed=bool(western), east=eastern, final=end[0], parent=end[8],
                   gained=round(dist(s[18], goal)-dist(end[18], goal), 2),
                   callback=round(surfaced[0][1]-t, 3) if surfaced else "-",
                   emergence=round(western[0][1]-t, 3) if western else "-",
                   late=round(z["end"][0]-z["withdraw"][0], 2))


def masked(m):
    missing = validate(m)
    results = m.unique("result")
    require(results.keys() == m.inputs.keys(), "launch accounting")
    for k, (j, act, cover, pos, goal, admitted, enemy) in m.inputs.items():
        seen, owns = results[k]
        z = m.marks(k, "pre", "withdraw", "end")
        t, f, s = z["pre"][:3]
        require(s[0] in ATTACK and enemy in s[14:16] and z["end"][0] - t > 24, "launch setup")
        inserted = all(phase in z for phase in ("insert", "immediate", "resume"))
        valid = inserted and (not cover or (admitted and bool(seen) and seen[0]))
        stable = same = assigned = targeting = False
        labels = "-"
        if inserted:
            when, start, before = z["insert"][:3]
            now, stop, after = z["resume"][:3]
            require(z["immediate"][1] == start and now - when >= 0.19 and now < z["withdraw"][0],
                    "insert timing")
            stable = all(x[0] in ATTACK for x in (before, after))
            assigned = all(enemy in x[14:16] for x in (before, after))
            targeting = all(all(x[17][4:]) for x in (before, after))
            same = before[:3] == after[:3]
            labels = " ".join(e[3] for e in m.commands(k, start, stop))
        owner = [x for x, in m.owners[k] if x[1] == "cover" and x[0] >= t]
        launches = [x for x in owner if x[2] == "moving"]
        if launches and inserted:
            require(launches[0][0] >= z["resume"][0], "launch before injection")
        states = [x[3] for x in m.samples[k] if x[0] == "frame"]
        west = any(s[0:2] == ["MOVE", "LEADER PLANNED"] and dist(s[2], goal) < 0.1 for s in states)
        end = z["end"][2]
        yield dict(key=k, role=j, misses=len(missing), action=act, cover=cover, valid=valid, stable=stable, same=same,
                   assigned=assigned, targeting=targeting, commands=labels, accepted=admitted, launch=launches[0][4] if launches else "-",
                   peak=round(max(x[18][0]-pos[0] for x in states), 2), west=west, gain=round(pos[0]-end[18][0], 2),
                   final=end[0], claim=owns, verdict=" ".join(e[2] for e in owner))


def check_leg(s, old, t, goal, enemy, far):
    d = dist(s[18], s[2])
    v = math.hypot(*s[19])
    delta = dist(old[1], s[18])
    require(s[0] in ATTACK and enemy in s[14:16] and s[1] == old[2][1] == "LEADER PLANNED", "attack plan")
    require(t-old[0] >= 0.499 and abs(dist(s[18],goal) - math.sqrt(260)) < 0.02, "window or geometry")
    for distance, speed in ((d,v), (dist(old[1],old[2][0]),old[3])):
        require((30 < distance < 1200 and speed > 1 and delta >= 0.49) if far else
                (distance < 8 and speed < 0.31 and delta <= 0.31), "stationary / moving control")
    return d, v


def veiled(m):
    missing = validate(m)
    walls = m.unique("screen")
    require(set(walls) == set(range(27)), "screen inventory")
    for k,(j, t, goal, old, offered, admitted, enemy) in m.inputs.items():
        z = m.marks(k, "pre", "withdraw", "end")
        s = z["pre"][2]
        check_leg(s, old, t, goal, enemy, True)
        require(offered == (m.arm != "native" and (k+m.cycle)%3 != 0), "unexpected treatment")
        require(21 <= z["withdraw"][0]-t+0.001 <= 21.5 and z["end"][0]-t >= 37.95, "withdraw timing")
        frames = [x for x in m.samples[k] if x[0] == "frame"]
        require(frames and frames[0][1]-t < 0.5 and frames[-1][1]-t >= 37.5 and
                max(y[1]-x[1] for x,y in zip(frames,frames[1:])) <= 0.5, "sampling window")
        before = [x for x in frames if x[1] <= t+21]
        after = [x for x in frames if x[1] > z["withdraw"][0]]
        owner = [x for x, in m.owners[k] if x[1] == "cover" and x[0] >= t]
        issued = [x for x in owner if x[2] == "moving"]
        require(offered or not owner, "unplanned task in control")
        require(not admitted or any(x[2] == "requested" for x in owner), "missing request")
        finished = next((x for x in owner if x[0] <= t+21 and x[2] in ("holding","arrived","abandoned")), None)
        stop = next((x for x in after if x[3][0] == "STOP"), None)
        end = after[-1][3]
        yield dict(key=k, role=j, misses=len(missing), offered=offered, accepted=admitted, launched=bool(issued),
                   method=issued[0][4] if issued else "-", initialPlan=round(dist(s[18],s[2]), 2),
                   speed=round(math.hypot(*s[19]), 2), pullStart=round(dist(s[18],old[1]), 2),
                   arrival=bool(finished and finished[2] in ("holding", "arrived")),
                   outcome=finished[2] if finished else "-", reason=finished[5] if finished else "-",
                   delay=round(1000*(issued[0][0]-t)) if issued else "-",
                   visit21=any(dist(x[3][18],goal)<=2.2 for x in before),
                   farthest=round(max(dist(x[3][18],s[18]) for x in before), 2),
                   attackAtWithdrawal=z["withdraw"][2][0] in ATTACK, beforeStop=any(x[3][0]=="STOP" for x in before),
                   afterStop=bool(stop), firstStop=round(stop[1]-t,2) if stop else "-", final=end[0],
                   settled=round(dist(end[18],after[-20][3][18]), 2),
                   releases=" ".join(x[4] for x in owner if x[2]=="released"))


def veil_summary(rows):
    for offer in (False, True):
        sub = [r for r in rows if r["offered"] == offer]
        print("offered", offer, "n", len(sub), "launched, arrived, visit, attack at withdrawal, later stop, final stop",
              *(sum(x[k] for x in sub) for k in ("launched","arrival","visit21","attackAtWithdrawal","afterStop")),
              sum(x["final"] == "STOP" for x in sub))


def travel(m):
    misses = validate(m)
    for k, (j, t, goal, old, admitted, enemy) in m.inputs.items():
        z = m.marks(k, "pre", "end")
        s = z["pre"][2]
        far = m.case == "march"
        d, v = check_leg(s, old, t, goal, enemy, far)
        owner = [x for x, in m.owners[k] if x[1] == "cover" and x[0] >= t]
        issued = [x for x in owner if x[2] == "moving"]
        first = issued[0] if issued else None
        finished = next((x for x in owner if x[2] in ("holding", "arrived", "abandoned")), None)
        require(not admitted or any(x[2] == "requested" for x in owner), "admission log")
        if finished and finished[0] > t + 21:
            finished = None
        end = finished[0] if finished else t + 21
        rows = [x for x in m.samples[k] if x[0] == "frame"]
        if m.light:
            require(all(local for i, _, _, local, _ in m.by["position"] if i == k), "lost owner")
            track = [(at, pos) for i, at, pos, local, active in m.by["position"] if i == k and local]
        else:
            track = [(x[1],x[3][18]) for x in rows]
        require(track and track[0][0] - t < 0.5 and track[-1][0] - t >= 20.5, "incomplete travel")
        require(max(y[0]-x[0] for x,y in zip(track,track[1:])) <= 0.5, "sparse travel")
        active = [dist(pos,goal) for at,pos in [(t,s[18]),*track] if at <= end]
        best, loss, pull = active[0], 0, 0
        for error in active:
            best = min(best,error)
            loss = max(loss,error-best)
            if active[0] - best >= 3:
                pull = max(pull,error-best)
        hooks = [x for i,*x in m.by["issue"] if i == k]
        post = [x for i,*x in m.by["issued"] if i == k]
        if first and not m.light:
            require(hooks and post and len(hooks) == len(post), "travel instrumentation")
        active_rows = [r for r in rows if r[1] <= end]
        events = [e for e in m.commands(k) if e[1] <= end]
        away = 0
        # Largest loss while continuously reporting the requested point at observer cadence.
        minimum = math.inf
        for row in active_rows:
            state = row[3]
            if dist(state[2],goal) > 0.25:
                minimum = math.inf
                continue
            error = dist(state[18],goal)
            minimum = min(minimum,error)
            away = max(away,error-minimum)
        yield dict(key=k, role=j, misses=len(misses), submit=round(t,3), accepted=admitted, launched=bool(first),
                   delay=round(1000*(first[0]-t)) if first else "-", initialPlan=round(d,1),
                   sameLeg=dist(old[2][0],s[2]) <= 0.25,
                   closing=round(dist(s[2],old[1])-d, 2), issueFrame=hooks[0][1]-z["pre"][1] if hooks else "-",
                   issuePlan=round(dist(hooks[0][4][0],hooks[0][5]), 2) if hooks else "-",
                   issueSpeed=round(math.hypot(*hooks[0][6]), 2) if hooks else "-",
                   speed=round(v,2), canSuspend=hooks[0][2] if hooks else "-",
                   issueCmd=hooks[0][3] if hooks else "-", method=first[4] if first else "-",
                   immediateMatch=dist(post[0][4][0],goal)<0.1 if post else "-",
                   retryLogged=any(x[5]=="given again" for x in issued), commands=len(events) if not m.light else "-",
                   attackOnly=all(x[3][0] in ATTACK for x in active_rows) if active_rows else "-",
                   arrival=bool(finished and finished[2] in ("holding", "arrived")),
                   lost5=loss >= 5, matched5=away >= 5 if rows else "-",
                   outcome=finished[2] if finished else "unresolved", reason=finished[5] if finished else "-",
                   duration=round(end-t,2), closest=round(best,2), visit=best<=2.2, loss=round(loss,2),
                   afterApproach=pull>=5, matchedLoss=round(away,2) if rows else "-",
                   visit21=min(dist(pos,goal) for _,pos in track)<=2.2,
                   finalAttack=z["end"][2][0] in ATTACK)


def attack_summary(case, rows):
    groups = {}
    for r in rows:
        groups.setdefault(r["run"], []).append(r)
    print("valid stimuli by mission", [(run,len(sub)) for run,sub in groups.items()])
    if case in {"prior","unwind","hidden"}:
        print("action, hand-back, valid, layered, identical, silent, west plan, west gain >3 m, final STOP")
        for a, b in sorted(set((r["action"],r["handback"]) for r in rows)):
            sub = [r for r in rows if r["action"] == a and r["handback"] == b and r["valid"]]
            print(a,b,len(sub),sum(r["layered"] for r in sub),sum(r["same"] for r in sub),
                  sum(not r["commands"] for r in sub),sum(r["revealed"] for r in sub),
                  sum(r["revealed"] and r["gained"]>3 for r in sub),sum(r["final"]=="STOP" for r in sub))
        return
    print("run, accepted, started, hold/arrival, active visit, visit by 21 s, loss >=5 m, pull after approach, log delay ms")
    for key, sub in [*groups.items(),("total", rows)]:
        delays = [x["delay"] for x in sub if x["launched"]]
        print(key, sum(r["accepted"] for r in sub),len(delays),sum(r["outcome"] in ("holding","arrived") for r in sub),
              sum(r["visit"] for r in sub),sum(r["visit21"] for r in sub),sum(r["lost5"] for r in sub),
              sum(r["afterApproach"] for r in sub),median(delays) if delays else "-")
