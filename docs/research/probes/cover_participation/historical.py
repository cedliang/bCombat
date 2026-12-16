"""Reconstruct the corrected v1.26 formation panel. No new simulation or policy."""
import argparse
from bisect import bisect_left, bisect_right
from collections import defaultdict
import csv
from hashlib import sha256
from itertools import combinations, groupby
from math import dist
from pathlib import Path
from statistics import mean
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "reachable_cover"))
from measure import checked, one, require, write_table
from read_street import decisions, requests

PIN = "7415479a31629e1e1a6db5feb1dc6d0693707124"
MOD = "445da94faaaf3f3ae8f332da91d2e590fa25884e37068887073ed508775e4f5d"
END = 60


def timed(values, a, b):
    return values[bisect_left(values, a):bisect_left(values, b)]


def shot_class(samples, times, t):
    """Require a real bracket, even when the clock coincides with a poll."""
    i = bisect_right(times, t)
    if i == 0 or i == len(times) or samples[i-1][10] != samples[i][10]:
        return "uncertain"
    return "open" if samples[i][10] else "screen"


def runs(samples, predicate):
    for keep, group in groupby(samples, predicate):
        if keep:
            rows = list(group)
            yield rows[0][3], rows[-1][3], rows


def first_screen(samples):
    return next((a for a, b, _ in runs(samples, lambda r: not r[10]) if b-a >= .999), None)


def quiet_windows(a, b, shots):
    edges = [a, *timed(shots, a, b), b]
    return [(l, r) for l, r in zip(edges, edges[1:]) if r-l >= 10]


def follow(samples, t, horizon=10):
    """A 3 m net gain at any sample after the first post-event poll. Keep censored successes."""
    seq = [s for s in samples if s[3] >= t]
    window = []
    for s in seq:
        window.append(s)
        if s[3] >= t + horizon:
            break
    complete = bool(window and window[-1][3] >= t + horizon)
    start = window[0][6] if window else None
    when = next((s[3]-t for s in window if s[3] <= t+horizon and start-s[6] >= 3), None)
    return dict(complete=int(complete), gain3=when, gainEnd=start-window[-1][6] if window else None,
                renewed=int(any(s[13] for s in window[1:])), endGap=window[-1][9] if window else None)


def actor(key, samples, shots, passes, hostile, buddies):
    times = [r[3] for r in samples]
    require(len(times) == 240 and times[0] == 0 and all(s[4] and s[11] == 3 for s in samples),
            "incomplete field")
    dt = [b-a for a,b in zip(times, times[1:]+[END])]
    require(max(dt) <= .5 and min(dt) > 0, "bad field coverage")

    def duration(predicate):
        return sum(d for s, d in zip(samples, dt) if predicate(s))

    def still(s):
        return s[7] < .3

    def pressured(s):
        return bool(timed(hostile, s[3]-3, s[3]+.0001))

    pauses = []
    for a, b, seq in runs(samples, lambda s: still(s) and not s[10]):
        if b-a < .999:
            continue
        for l, r in quiet_windows(a, b, shots):
            within = [s for s in seq if l <= s[3] <= r]
            pauses.append(dict(**key, begin=l, until=r, span=r-l, enemy=len(timed(hostile, l, r)),
                               team=len(timed(buddies, l, r)), near=len(timed(passes, l, r)),
                               claimed=mean(s[13] for s in within), moving=mean(s[12] for s in within),
                               stop=mean(s[8] == "STOP" for s in within),
                               openAtEnd=int(r == times[-1]), nextShot=next((t-r for t in shots if t>=r),None)))
    labels = [shot_class(samples, times, t) for t in shots]
    screen = first_screen(samples)
    gaps = [b-a for a,b in zip([0]+shots, shots+[END])]
    metrics = dict(**key, gain=samples[0][6]-samples[-1][6], gapMax=max(dt),
                   exposed=duration(lambda r:r[10]), openStill=duration(lambda r:r[10] and still(r)),
                   openStillPressure=duration(lambda r:r[10] and still(r) and pressured(r)),
                   screenStill=duration(lambda r:not r[10] and still(r)),
                   screenStillPressure=duration(lambda r:not r[10] and still(r) and pressured(r)),
                   screenClaim=duration(lambda r:not r[10] and r[13] and not r[12]),
                   screenMove=duration(lambda r:not r[10] and r[12]),
                   first=screen, sustained=int(screen is not None), first10=int(screen is not None and screen<=10),
                   paused=len(pauses), quiet10=int(bool(pauses)),
                   quietPressure=int(any(p["enemy"] and p["near"] and p["team"] for p in pauses)),
                   quietS=sum(p["span"] for p in pauses), openPause=int(any(p["openAtEnd"] for p in pauses)),
                   longest=max((b-a for a,b,_ in runs(samples,lambda r:still(r) and not r[10])),default=0),
                   longestNoShot=max(gaps), shots=len(shots), active=int(bool(shots)), near=len(passes),
                   shotScreen=labels.count("screen"), shotOpen=labels.count("open"),
                   shotUnknown=labels.count("uncertain"), acted=int("screen" in labels),
                   after=int(screen is not None and any(t>=screen for t in shots)),
                   distant=duration(lambda r:r[9]>20), claimedEnd=int(samples[-1][13]),
                   enemyEvents=len(hostile), teammateEvents=len(buddies))
    return metrics, pauses


def mission(path):
    meta, data = checked(path)
    require(meta["build"]["mod_sha256"] == MOD, "wrong historical mod")
    zero = one(data, "field")[1]
    name, rotation, shadow = meta["params"][1], meta["params"][3], int(meta["design"][2])
    rows, shots, near = defaultdict(list), defaultdict(list), defaultdict(list)
    for e in data:
        if e[0] == "live":
            rows[e[1]].append(e)
        if e[0] in ("pass","fired") and 0 <= (t := round(e[2]-zero, 5)) < END:
            if e[0] == "pass":
                near[e[1]].append(t)
            elif not e[3]:
                shots[e[1]].append(t)
    offers = list(decisions(meta, data))
    calls = list(requests(meta, data, offers))
    actors, quiet, events, spacing = [], [], [], []
    for site, arm, flip in meta["design"][3]:
        contrast = "AJJA"[(site+rotation-1)%4]
        require(arm == ("A" if name == "lotsAA" else contrast), "arm assignment")
        team = dict(scene=name, shadow=shadow, run=meta["run"], rotation=rotation,
                    site=site, arm=arm, contrast=contrast, layout=flip)
        west = list(range(10*site,10*site+6))
        enemies = sorted(t for i in range(10*site+6,10*site+9) for t in shots[i])
        for i,j in combinations(west,2):
            together = [(a,b) for a,b in zip(rows[i], rows[j], strict=True) if a[12] or b[12]]
            close = [a[3] for a,b in together if dist(a[5][:2],b[5][:2]) < .6]
            spacing.append(dict(**team, i=i, j=j, moving=len(together), close=int(bool(close)),
                                at=close[0] if close else None))
        for i in west:
            key = dict(**team, id=i)
            seq = rows[i]
            mates = sorted(t for j in west if i!=j for t in shots[j])
            m, q = actor(key, seq, shots[i], near[i], enemies, mates)
            actors.append(m)
            quiet.extend(q)
            for req in (r for r in calls if r["id"]==i):
                choice = next((d for d in offers if d["id"]==i and d["index"]==req["decision"]), {})
                a = req["at"]
                report = a+req["end"] if req["end"] is not None else None
                released = a+req["release"] if req["release"] is not None else None
                start = report if req["result"]=="holding" else None
                # Do not credit activity on later requests to an earlier hold.
                stop = next((r["at"] for r in calls if r["id"]==i and r["at"]>a),END)
                stop = min(stop, released if released is not None else END, END)
                held = [s for s in seq if start is not None and start<=s[3]<stop]
                actions = timed(shots[i], start, stop) if start is not None and start<stop else []
                times = [s[3] for s in seq]
                horizon = follow(seq, released) if released is not None else dict(
                    complete=None,gain3=None,gainEnd=None,renewed=None,endGap=None)
                events.append(dict(**key, at=a, alternative=choice.get("otherChoice"), added=req["newChosen"],
                     trigger=req["trigger"], method=req["method"], report=report, result=req["result"],
                     reason=req["reason"], release=released, censored=req["unreleased"], samples=len(held),
                     seconds=stop-start if start is not None else None,
                     screened=mean(not s[10] for s in held) if held else None, shots=len(actions),
                     bracket=sum(shot_class(seq,times,t)=="screen" for t in actions),
                     passes=len(timed(near[i],start,stop)) if held else None,
                     enemy=len(timed(enemies,start,stop)) if held else None,
                     team=len(timed(mates,start,stop)) if held else None, **horizon))
    return actors, quiet, events, spacing


def compare(actors, pairs):
    measures = [k for k in list(actors[0])[list(actors[0]).index("gain"):] if k not in ("first","gapMax")]
    for trial in pairs:
        run = [s for s in actors if s["run"]==trial["run"]]
        a,j = [[s for s in run if s["contrast"]==arm] for arm in "AJ"]
        require(len(a)==len(j)==12,"missing actors")
        result = {k:trial[k] for k in ("run","scene","shadow")}
        for k in measures:
            result[k] = mean(s[k] for s in j)-mean(s[k] for s in a)
        require(abs(result["gain"]-float(trial["gain"]))<.0001 and
                abs(result["shots"]*6-float(trial["shots"]))<.0001,"archived team contrast")
        yield result


def table(path, rows):
    write_table(path, [{k:round(v,5) if isinstance(v,float) else v for k,v in row.items()} for row in rows])


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("archive", type=Path)
    p.add_argument("out", type=Path)
    args = p.parse_args()
    with (args.archive/"catalog.csv").open() as stream:
        items = [s for s in csv.DictReader(stream) if s["series"]=="openVerified"]
    require(len(items)==32 and len({s["run"] for s in items})==32 and
            {(s["scene"],int(s["detail"]),int(s["rotation"])) for s in items}==
            {(name,h,r) for name in ("lots","lotsAA") for h in (0,1) for r in range(1,9)}, "panel coverage")
    actors, quiet, releases, spacing = [], [], [], []
    for s in items:
        path = args.archive/s["path"]
        require(path.is_relative_to(args.archive/"openVerified") and s["fixture"]==PIN and
                sha256(path.read_bytes()).hexdigest()==s["digest"],"archive mismatch")
        for dest, values in zip((actors,quiet,releases,spacing),mission(path),strict=True):
            dest.extend(values)
    with (args.archive/"results/openVerified/pairs.csv").open() as stream:
        source = list(csv.DictReader(stream))
    require({s["run"] for s in source}=={s["run"] for s in items} and len(source)==32,"paired evidence")
    paired = list(compare(actors,source))
    args.out.mkdir(parents=True, exist_ok=False)
    for name, data in (("actors",actors),("quiet",quiet),("requests",releases),("spacing",spacing),("paired",paired)):
        table(args.out/f"{name}.csv",data)
    summaries = []
    for key in ("lots","lotsAA"):
        for h in (0,1):
            batch = [p for p in paired if p["scene"]==key and int(p["shadow"])==h]
            subset = [a for a in actors if a["scene"]==key and a["shadow"]==h]
            for k in list(batch[0])[3:]:
                vals = [v[k] for v in batch]
                left, right = (mean(a[k] for a in subset if a["contrast"]==c) for c in "AJ")
                summaries.append(dict(scene=key,shadow=h,metric=k,A=left,second=right,
                                      delta=mean(vals),low=min(vals),high=max(vals),
                                      negative=sum(x<0 for x in vals),positive=sum(x>0 for x in vals)))
    table(args.out/"summary.csv",summaries)
    print("Matched the two arms in each of 32 missions,",
          len(actors),"soldiers,", len(quiet),"long quiet intervals,", len(releases),"requests.")


if __name__ == "__main__":
    main()
