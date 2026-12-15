"""Read both private journals. Match by phase and peer, never by cross-machine frame number."""
from collections import Counter, defaultdict
from manual import parse
import math


def require(ok, why):
    if not ok:
        raise ValueError(why)


def match(s, goal):
    return s[2:4] == ["MOVE", "LEADER PLANNED"] and math.dist(s[4][:2], goal[:2]) < 0.1


def journals(m):
    remote = m.case == 'remote'
    traces = parse([m.path])
    ends = m.unique("peerEnd")
    require(len(ends) == 2 and 2 in ends, "missing HC")
    hc, = ends.keys() - {2}
    require(hc > 2, "invalid HC")
    acknowledgements = [row[:2] for row in m.by["ack"]]
    require(acknowledgements == [[i, hc] for i in range(1, 20 if remote else 99)], "HC acknowledgement gap")
    indices = defaultdict(list)
    calls = defaultdict(list)
    for peer, seq, epoch, step, kind, t, frame, tick, args in m.by["row"]:
        indices[peer].append(seq)
        calls[peer, epoch, step, kind].append(args)
    require(set(indices) == set(ends), "journal endpoints")
    require(traces.keys() == ends.keys(), "missing recorder peer")
    ids = None
    for p, (last,) in ends.items():
        require(indices[p] == list(range(1, last + 1)), "peer journal gap")
        boot, = calls[p, -1, 0, "boot"]
        ready, = calls[p, -1, 0, "ready"]
        loaded = m.arm != "native"
        require(boot[:2] == [p == 2, False] and boot[2][2:5] == [222, 154089, "Stable"] and
                boot[3:5] == [loaded, loaded] and boot[-1] == ("repnode" if remote else "peer"), "peer build")
        require(ready[1:] == ([[3, 20, 0, 261124], "1.26"] if loaded else [[], ""]), "peer addons")
        ids = ready[0] if ids is None else ids
        require(ids == ready[0] and len({s for team in ids for s in team}) == (60 if remote else 12), "peer identity")
        require(traces[p][0][7] == ids[0][1] and traces[p][0][6][4] == ready[2], "recorder identity")
        e, step = (1, 3) if remote else (3, 4)
        detached, = calls[p, e, step, "detached"]
        # The recorder can sample again while its stop request waits for the scheduled cleanup.
        require(len(traces[p]) > detached[0] > 10 and all(detached[1:]) and
                traces[p][-1][6] == [True, True, True], "recorder cleanup")

    def snap(peer, epoch, step, kind, n, owner):
        v, = (x for x in calls[peer, epoch, step, kind] if x[0] == n)
        team = v[-1]
        require(v[1] == (peer == owner) and [s[0] for s in team] == ids[n] and
                all(len(s) == 13 and s[1] == v[1] for s in team), "unstable peer")
        return v, team

    return ends, calls, snap


def paired(m):
    ends, calls, snap = journals(m)
    hc, = ends.keys() - {2}
    ids = calls[2, -1, 0, "ready"][0][0]
    result = []
    steps = [[e, s] for e, n in enumerate((12, 12, 4), 1) for s in range(1, n+1)]
    require([row[:2] for row in m.by["order"]] == steps, "command sequence")
    for epoch, step, owner, issuer, index, action, goal in m.by["order"]:
        other = hc if owner == 2 else 2
        require(owner == [2, hc, 2][epoch-1] and issuer in ends, "locality schedule")
        before = snap(issuer, epoch, step, "pre", 0, owner)[1][index]
        now = snap(issuer, epoch, step, "post", 0, owner)[1][index]
        settled = snap(owner, epoch, step, "settled", 0, owner)[1][index]
        remote = snap(other, epoch, step, "settled", 0, owner)[1][index]
        def labels(p):
            return " ".join(x[1] for x in calls[p, epoch, step, "command"] if x[0] == 0)
        def correct(s):
            if action in {"move", "radioMove"}:
                return match(s, goal)
            if action in {"stop", "radioStop"}:
                return s[2] == "STOP"
            return s[5:7] == [0, 0] and s[2] in {"", "MOVE"}
        result.append(dict(group="command", epoch=epoch, step=step, owner=owner, issuer=issuer, member=index,
                           action=action, local=owner == issuer, pre=before[2], post=now[2],
                           immediate=correct(now), ownerEvents=labels(owner), replicaEvents=labels(other),
                           after=settled[2], correct=correct(settled), replica=remote[2], replicaFit=correct(remote)))
    require(sorted(row[:2] for row in m.by["trip"]) == [[1,1],[1,3],[2,1],[2,3]], "transfer panel")
    for epoch, n, old, new, west, north, east in m.by["trip"]:
        require(n in {1, 3} and old == [2, hc][epoch-1] and new == [hc, 2][epoch-1], "transfer roles")
        if n == 3:
            old = new = 2
        pre, a = snap(old, epoch, 20, "before", n, old)
        post, b = snap(new, epoch, 21, "after", n, new)
        later, c = snap(new, epoch, 21, "later", n, new)
        edit, d = snap(new, epoch, 22, "turned", n, new)
        require(all(x[10] == epoch for x in a), "missing private stamp")
        if n == 1:
            for peer in ends:
                local = calls[peer, epoch, 21, "local"]
                require(all(x[0] in sum(ids[:3], []) for x in local), "unexpected Local actor")
                result.append(dict(group="local", epoch=epoch, owner=new, issuer=peer, local=peer == new,
                                   disagreement=sum(x[2] != x[3] for x in local), callbacks=len(local),
                                   units=len({x[0] for x in local}), flags=sum(x[1] == x[2] == (peer == new) for x in local)))
            for phase, step, current in (("before",20,old), ("after",21,new), ("later",21,new), ("turned",22,new)):
                s = snap(current, epoch, step, phase, 2, current)[1][1]
                replica = snap(old if current == new else new, epoch, step, phase, 2, current)[1][1]
                result.append(dict(group="hold", epoch=epoch, step=step, action=phase, owner=current, after=s[2],
                                   claim=s[11], initialized=s[12], replica=replica[2], replicaClaim=replica[11]))
        sign = 1 if east[0] > north[0] else -1
        for role in range(3):
            def fit(team):
                return team[2][2] == "STOP" if role == 2 else match(team[role], (north, west)[role])
            result.append(dict(group="transfer" if n == 1 else "static", epoch=epoch, owner=new, issuer=old,
                               member=role, pre=a[role][2], beforeFit=fit(a), post=b[role][2], afterFit=fit(b),
                               after=c[role][2], correct=fit(c), stamp=b[role][10], waypoint=post[3],
                               turnWP=edit[3], turn=match(d[role], east), afterTurn=d[role][2], keep=fit(d),
                               dx=round(sign*(c[role][9][0] - b[role][9][0]), 2),
                               dy=round(c[role][9][1] - b[role][9][1], 2),
                               east=round(sign*(d[role][9][0] - c[role][9][0]), 2)))
    keys = dict.fromkeys(k for r in result for k in r)
    yield from (keys | row for row in result)


def peer_summary(rows):
    orders = [r for r in rows if r["group"] == "command"]
    print("local, action, owner events, replica events, owner result, replica result")
    print(dict(Counter((r["local"],r["action"],bool(r["ownerEvents"]),bool(r["replicaEvents"]),
                        r["correct"],r["replicaFit"]) for r in orders)))
    print("group, role, fit before/after/6s, turn at 13s, stamp on gain")
    print(dict(Counter((r["group"],r["member"],r["beforeFit"],r["afterFit"],r["correct"],r["turn"],r["stamp"])
                       for r in rows if r["group"] in ("transfer","static"))))
    loc = [r for r in rows if r["group"] == "local"]
    print("group vs unit mismatches", sum(r["disagreement"] for r in loc), "of", sum(r["callbacks"] for r in loc))
    print("hold: epoch, phase, command, claim", dict(Counter((r["epoch"],r["action"],r["after"],r["claim"])
                                                          for r in rows if r["group"] == "hold")))

def replicas(m):
    ends, calls, snap = journals(m)
    require(len(m.inputs) == 20, "remote control cases")
    roles = set()
    for n, (owner, prior, act, old, north, south) in m.inputs.items():
        other, = ends.keys() - {owner}
        roles.add((owner, prior, act))

        def member(p, t, name):
            return snap(p, 1, t, name, n, owner)[1][1]

        start = member(owner, 1, "before")
        first, last = (member(owner, 2, label) for label in ("early", "late"))
        replica = member(other, 2, "late")
        resumed = member(owner, 3, "direct")
        def events(p):
            return " ".join(x[1] for x in calls[p, 1, 2, "command"] if x[0] == n)

        def effect(s):
            if act == "control":
                return match(s, old) if prior else s[2] == ""
            if act in ("stop", "radioStop"):
                return s[2] == "STOP"
            return match(s, north)

        def northXY(s):
            return len(s[4]) > 1 and math.dist(s[4][:2], north[:2]) < 0.1

        sign = 1 if old[0] > north[0] else -1
        yield dict(key=n, owner=owner, issuer=other, prior=prior, action=act, entry=start[2],
                   valid=match(start, old) if prior else start[2] == "",
                   events=events(owner), remote=events(other), early=first[2], earlyMode=first[3],
                   earlyXY=northXY(first), effectEarly=effect(first), final=last[2], lateMode=last[3],
                   lateXY=northXY(last), effectLate=effect(last), replica=replica[2], replicaFit=effect(replica),
                   old=match(last, old), dx=round(sign*(last[9][0]-start[9][0]), 2),
                   dy=round(last[9][1]-start[9][1], 2), direct=match(resumed, south),
                   south=round(last[9][1]-resumed[9][1], 2))
    require(len(roles) == 20, "reused scenario")


def replica_summary(rows):
    print("prior, action, valid, owner and replica events, owner response, replica response, old plan, north gain >3 m")
    for prior, act in sorted({(r["prior"], r["action"]) for r in rows}):
        sub = [r for r in rows if r["prior"] == prior and r["action"] == act and r["valid"]]
        print(prior, act, len(sub), *(sum(bool(x[k]) for x in sub) for k in
              ("events", "remote", "effectLate", "replicaFit", "old")), sum(x["dy"] > 3 for x in sub))
    print("new owner-issued order and gain >3 m",sum(x["direct"] and x["south"] > 3 for x in rows))
