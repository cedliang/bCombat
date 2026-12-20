"""Unloaded and loaded controller summaries. Retain qualification and physical follow-through."""

from collections import defaultdict
from pathlib import Path
from statistics import mean
import sys
from check import verify
from measure import export, events, xy, phase, episodes, ATTACK, eyes


def team(m, raw):
    lanes = defaultdict(list)
    for r in raw:
        if r[0] == "team":
            lanes[r[2], r[3]].append(r)
    for (kind, i), seq in lanes.items():
        start = next((r for r in seq if r[4] in ATTACK), None)
        yield dict(
            run=m["run"],
            case=m["params"][1],
            kind=kind,
            i=i,
            ever=start is not None,
            at=start[1] if start else -1,
            assigned=start[5] if start else -1,
            focus=start[6] if start else -1,
            parent=start[7] if start else -1,
            mode=start[12] if start else "",
            group=start[11] if start else "",
            enabled=seq[-1][13],
            target=seq[-1][14],
            shots=seq[-1][9],
            north=seq[-1][10][1],
        )


def return_order(m, raw):
    for kind in sorted(set(r[2] for r in raw if r[0] == "screen")):
        seq = [r for r in raw if r[0] == "screen" and r[2] == kind and r[3] == 1]
        before = next(r for r in reversed(seq) if r[1] < 12)
        during = [r for r in seq if 12 <= r[1] < 23]
        end = seq[-1]
        assert before[19] and not end[19]
        yield dict(
            run=m["run"],
            kind=kind,
            pre=before[4],
            after=during[0][4],
            beforeRelease=next(r for r in reversed(during) if r[1] < 17)[4],
            afterRelease=next(r for r in during if r[1] >= 17)[4],
            masked=all(r[4] in ATTACK for r in [before] + during),
            visible=any(xy(r[11], [65, -5]) < 2 for r in during),
            final=end[4],
            plan=xy(end[11], [65, -5]) < 2,
            gain=xy(before[10], [65, -5]) - xy(end[10], [65, -5]),
        )


def screen(m, raw):
    lanes = defaultdict(list)
    for r in raw:
        if r[0] == "screen":
            lanes[r[2], r[3]].append(r)
    for (kind, i), seq in lanes.items():
        before = [r for r in seq if r[1] < 12]
        mid = [r for r in seq if 12 <= r[1] < 36]
        late = [r for r in seq if 36 <= r[1] < 46]
        end = seq[-1]

        def fresh(r):
            return r[8] > 0 and 0 <= r[1] - r[8] <= 1 and r[22] > 0.5

        def attacked(r):
            return r[4] in ATTACK

        ids = [r for r in mid if fresh(r) and r[1] >= 14]
        yield dict(
            run=m["run"],
            case=m["params"][1],
            kind=kind,
            i=i,
            prior=attacked(before[-1]),
            cmd=before[-1][4],
            post=mid[0][4],
            during=any(map(attacked, mid)),
            atEnd=attacked(mid[-1]),
            assign=mid[-1][5],
            focus=mid[-1][6],
            mode=mid[-1][14],
            locked=not mid[-1][16],
            off=not mid[-1][15],
            crowd=not mid[-1][17],
            preShots=before[-1][9],
            shots=mid[-1][9] - before[-1][9],
            after=late[-1][9] - mid[-1][9],
            seen=fresh(before[-1]),
            blocked=mid[0][22] <= 0.5,
            again=bool(ids),
            first=ids[0][1] if ids else -1,
            visible=mean(fresh(r) for r in mid if r[1] >= 14),
            afterSeen=any(map(fresh, late)),
            displacement=xy(mid[-1][10], before[-1][10]),
            gain=before[-1][25] - mid[-1][25],
            peak=max(xy(r[10], before[-1][10]) for r in mid),
            final=end[4],
            moveGain=xy(before[-1][10], [65, -5]) - xy(end[10], [65, -5]),
            plan=xy(end[11], [65, -5]) < 2,
            lastAttack=max((r[1] for r in seq if attacked(r)), default=-1),
            ever=any(map(attacked, seq)),
            wp=before[-1][24],
        )


def trip(m, raw):
    seq = events(raw)
    for lane in (r for r in seq if r.kind == "lane"):
        slot, origin, goal, wall = lane.data
        track = [r for r in seq if r.i == lane.i and r.st]

        def event(name):
            return next((r for r in track if r.kind == name), None)

        name, arm, hop = m["params"][1].split("_")
        out = dict(run=m["run"], arm=arm, hop=hop, slot=slot, i=lane.i)
        offer = event("offer")
        engage = event("engage")
        trips, holds = episodes(track, out, 80, {})
        polls = [r for r in track if r.kind == "poll" and r.t >= offer.t]
        block = [r for r in polls if 21 <= r.t < 27]
        pvt = event("private")
        settled = next((r for r in track if phase(r) == "holding"), None)
        atk = [r for r in polls if r.st.cmd in ATTACK]
        issued = next((r for r in track if phase(r) == "moving"), None)
        assert all(
            r.st.local and r.st.attack in (-1, lane.i) and r.st.assigned in (-1, lane.i) for r in polls
        )
        yield dict(
            **out,
            offer=offer.st.cmd,
            admitted=event("result").data[0],
            launched=bool(trips),
            via=issued.data[3] if issued else "",
            cmd=issued.st.cmd if issued else "",
            trigger=(
                "hop"
                if engage.st.hop
                else "walk"
                if engage.st.moving
                else "stop"
                if engage.st.stop
                else "other"
            )
            if engage
            else "",
            arrival=bool(trips and trips[0]["arrived"]),
            visit=min(xy(r.st.pos, goal) for r in polls) <= 2,
            at=settled.t if settled else -1,
            attack=bool(atk),
            onHop=any(r.st.hop for r in atk),
            onMove=any(r.st.moving and not r.st.hop for r in atk),
            first=atk[0].t if atk else -1,
            hold=any(r.st.stop for r in atk),
            brake=any(r.st.brake for r in polls),
            drift=max((r["underAttack"] for r in holds), default=0),
            match=trips[0]["matchedLoss"] if trips else -1,
            why=trips[0]["reason"] if trips else "",
            fire=any(r.st.task.endswith("_fire") for r in atk),
            peek=any(r.st.peek for r in atk),
            shots=sum(r.kind == "shot" and r.data[1] and r.t >= 10 for r in track),
            visible=mean(lane.i in eyes(r)[1] for r in block),
            sheltered=mean(eyes(r)[0][lane.i] >= 2 for r in block),
            private=pvt.st.cmd if pvt else "",
            final=polls[-1].st.cmd,
            gain=xy(pvt.st.pos, pvt.data[0]) - xy(polls[-1].st.pos, pvt.data[0]) if pvt else 0,
            plan=bool(pvt and xy(polls[-1].st.plan[0], pvt.data[0]) < 2),
            endBrake=polls[-1].st.stopped,
            flags=polls[-1].st.flags,
        )


def micro(m, raw):
    by = defaultdict(list)
    for e in raw:
        if e[0] == "sample":
            by[e[2], e[3]].append(e)
    for (kind, i), seq in by.items():
        a = [r for r in seq if r[1] < 6]
        b = [r for r in seq if 6 <= r[1] < 16]
        c = [r for r in seq if 16 <= r[1] < 22]
        yield dict(
            run=m["run"],
            case=m["params"][1],
            kind=kind,
            i=i,
            pre=a[-1][4],
            mid=b[-1][4],
            any=any(r[4] in ATTACK for r in a + b),
            attack=any(r[4] in ATTACK for r in b),
            assigned=mean(r[5] for r in b),
            focus=mean(r[6] for r in b),
            know=b[-1][7],
            shots=b[-1][9] - a[-1][9],
            recovery=c[-1][9] - b[-1][9],
            mode=b[-1][14],
            group=b[-1][13],
            enabled=b[-1][15],
            flags=b[-1][16],
            after=c[-1][4],
            final=seq[-1][4],
            travel=xy(a[-1][10], b[-1][10]),
        )


if __name__ == "__main__":
    folder = Path(sys.argv[1])
    folder.mkdir(exist_ok=True, parents=True)
    tables = defaultdict(list)
    for d in sys.argv[2:]:
        for path in sorted(Path(d).glob("*.rpt")):
            m, s = verify(path)
            fn = {"trip": trip, "screen": screen, "team": team}.get(m["params"][1].split("_")[0], micro)
            if m["params"][1].endswith("_return"):
                fn = return_order
            tables[fn.__name__].extend(fn(m, s))
    for name, table in tables.items():
        export(folder, name, table)
