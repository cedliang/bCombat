"""Summarise alarm-strides probe output: treated stops, paths, squad gains, stimuli and handoffs.

python3 -I docs/research/probes/alarm_strides/read.py tmp/as/b1 [more run directories]
Each directory holds the runner's rows.csv and one .rpt per mission.
"""
import ast
import csv
import json
import re
import statistics
import sys
from collections import defaultdict
from pathlib import Path

BEH = {0: "CARELESS", 1: "SAFE", 2: "AWARE", 3: "COMBAT", 4: "STEALTH", -1: "?"}


def med(xs):
    xs = [x for x in xs if x is not None]
    return statistics.median(xs) if xs else None


def fmt(x, nd=1):
    return "–" if x is None else (f"{x:.{nd}f}" if isinstance(x, float) else str(x))


def lenient(text):
    """A JSON list of lists, or as much of it as the RPT kept: it cuts a line at about 1 kB."""
    try:
        return json.loads(text)
    except ValueError:
        cut = text.rfind("],")
        return json.loads(text[:cut + 1] + "]") if cut > 0 else []


def load(dirs):
    rows, paths = [], []
    for d in dirs:
        d = Path(d)
        f = d / "rows.csv"
        if f.exists():
            with open(f) as fh:
                for r in csv.DictReader(fh):
                    r["_dir"] = d.name
                    rows.append(r)
        for rpt in sorted(d.glob("*.rpt")):
            case = rpt.stem.rsplit("-", 1)[0]
            if not f.exists():
                # The runner writes rows.csv from valid missions only. A mission with a script error still logged its rows.
                for m in re.finditer(r"\[ROW\] (\[.*\])", rpt.read_text(errors="replace")):
                    try:
                        pairs = json.JSONDecoder().raw_decode(m.group(1))[0]
                    except ValueError:
                        continue
                    r = {"case": case, "rotation": rpt.stem.rsplit("-", 1)[1], "_dir": d.name}
                    r.update({k: str(v) for k, v in pairs})
                    rows.append(r)
            for m in re.finditer(r"\[PATHS\] (\d+) (\S+) (\[.*\])", rpt.read_text(errors="replace")):
                for p in lenient(m.group(3)):
                    paths.append({"dir": d.name, "case": case, "cell": int(m.group(1)), "arm": m.group(2),
                                  "t": p[0], "k": p[1], "beh": p[2], "len": p[3], "endWp": p[4], "inWin": p[5]})
    return rows, paths


def J(r, k):
    v = r.get(k, "")
    if v in ("", None):
        return None
    try:
        return ast.literal_eval(v)
    except (ValueError, SyntaxError):
        return v


def events(rows):
    out = defaultdict(list)
    for r in rows:
        if r.get("kind") != "ev":
            continue
        order = r["case"].split("-")[0]
        out[(r["case"], order, r["arm"], r["role"])].append(r)
    print("## Treated stops (control: the same moments, untreated)\n")
    print("| Case | Arm | Role | Stops | Reads at once | Path in window | Window, s | Path length in window, m | "
          "Reads after | Moved 2 m by 5 s | Disp 10 s | Disp 20 s | Gain 20 s | Next stop, s | Walk to it, m |")
    print("| --- | --- | --- | ---: | --- | ---: | ---: | ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |")
    for (case, order, arm, role), evs in sorted(out.items()):
        now = defaultdict(int)
        after = defaultdict(int)
        for e in evs:
            now[BEH.get(int(e["behNow"]), "?")] += 1
            after[BEH.get(int(J(e, "behRestore") or -1), "?")] += 1
        got = sum(1 for e in evs if e["gotPath"] in ("True", "true", "1"))
        wlen = []
        for e in evs:
            ps = J(e, "paths") or []
            win = [p for p in ps if p[0] <= float(e["tEnd"]) + 1e-6] if float(e["tEnd"]) >= 0 else []
            if win:
                wlen.append(win[0][1])
        marks = [J(e, "marks") or [] for e in evs]
        d = lambda i: [m[i][0] for m in marks if len(m) > i]
        g = lambda i: [m[i][1] for m in marks if len(m) > i]
        moved5 = sum(1 for m in marks if len(m) > 2 and m[2][0] >= 2)
        stop = [float(e["stopAt"]) for e in evs if float(e["stopAt"]) >= 0]
        sdisp = [float(e["stopDisp"]) for e in evs if float(e["stopDisp"]) >= 0]
        print(f"| {case} | {arm} | {role} | {len(evs)} | {dict(now)} | {got} | {fmt(med([float(e['tEnd']) for e in evs]), 2)} | "
              f"{fmt(med(wlen))} | {dict(after)} | {moved5} of {len(evs)} | {fmt(med(d(3)))} | {fmt(med(d(4)))} | "
              f"{fmt(med(g(4)))} | {fmt(med(stop))} | {fmt(med(sdisp))} |")
    print()


def squads(rows):
    out = defaultdict(list)
    for r in rows:
        if r.get("kind") == "sq":
            out[(r["case"], r["arm"])].append(r)
    print("## Squads\n")
    print("| Case | Arm | Squads | Alarm up at end | Alarm lapses | Leader gain, m | Mean gain, m | Slowest, m | Leader stops treated |")
    print("| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |")
    for (case, arm), sq in sorted(out.items()):
        up = sum(1 for r in sq if int(r["alarmEnd"]) == 3)
        lapses = 0
        for r in sq:
            log = J(r, "alarmLog") or []
            seen = False
            for t, b in log:
                if b == 3:
                    seen = True
                elif seen:
                    lapses += 1
        num = lambda k: med([v for v in (J(r, k) for r in sq) if isinstance(v, (int, float))])
        print(f"| {case} | {arm} | {len(sq)} | {up} | {lapses} | {fmt(num('leaderGain'))} | "
              f"{fmt(num('meanGain'))} | {fmt(num('minGain'))} | "
              f"{sum(int(r['leaderEvents']) for r in sq)} |")
    print()


def path_table(paths):
    out = defaultdict(list)
    for p in paths:
        if p["t"] < 9:
            continue
        role = "leader" if p["k"] == 0 else "follower"
        out[(p["case"].split("-")[0], p["arm"], role, BEH.get(p["beh"], "?"), p["inWin"])].append(p["len"])
    print("## Paths after contact, by what the soldier read when it arrived\n")
    print("| Order | Arm | Role | Reads | In a window | Paths | Median length, m | 90th pct, m |")
    print("| --- | --- | --- | --- | ---: | ---: | ---: | ---: |")
    for k, v in sorted(out.items()):
        v = sorted(v)
        print(f"| {k[0]} | {k[1]} | {k[2]} | {k[3]} | {k[4]} | {len(v)} | {fmt(med(v))} | {fmt(v[int(0.9 * (len(v) - 1))])} |")
    print()


def stimuli(rows):
    out = defaultdict(list)
    for r in rows:
        if r.get("kind") == "ev" and r.get("stim"):
            out[(r["case"], r["arm"])].append(r)
    if not out:
        return
    print("## Stimulus 1.5 s into the walk after a stop\n")
    print("| Case | Arm | Stimuli | Speed before | Speed +0.5 / +1 / +2 / +3 s (median) | Below 0.5 m/s at +2 s | Reads COMBAT at +1 s | Knows the new man at +3 s |")
    print("| --- | --- | ---: | ---: | --- | ---: | ---: | ---: |")
    for (case, arm), evs in sorted(out.items()):
        outs = [J(e, "stimOut") or [] for e in evs]
        sp = lambda i: med([o[i][0] for o in outs if len(o) > i])
        slow = sum(1 for o in outs if len(o) > 2 and o[2][0] < 0.5)
        comb = sum(1 for o in outs if len(o) > 1 and o[1][1] == 3)
        ka = sum(1 for o in outs if len(o) > 3 and o[3][2] > 0)
        print(f"| {case} | {arm} | {len(evs)} | – | {fmt(sp(0))} / {fmt(sp(1))} / {fmt(sp(2))} / {fmt(sp(3))} | "
              f"{slow} of {len(evs)} | {comb} of {len(evs)} | {ka} of {len(evs)} |")
    print()


def handoffs(rows):
    hs = [r for r in rows if r.get("kind") == "handoff"]
    if not hs:
        return
    print("## AUTOCOMBAT across a change of machine (A treated, B off for good, C untouched)\n")
    print("| Delay after restore, s | Rep | Server before | HC on arrival | HC 3 s later | Server's remote view | Server back | Server back +3 s |")
    print("| ---: | ---: | --- | --- | --- | --- | --- | --- |")
    for r in sorted(hs, key=lambda r: (float(r["delay"]), int(r["rep"]))):
        f = lambda k: J(r, k)
        ac = lambda xs: "".join("1" if x else "0" for x in xs) if isinstance(xs, list) else str(xs)
        hc = lambda xs: "".join(("1" if x[1] else "0") for x in xs) if xs else "–"
        print(f"| {r['delay']} | {r['rep']} | {ac(f('serverBefore'))} | {hc(f('hcArrive'))} | {hc(f('hcLater'))} | "
              f"{ac(f('serverRemoteView'))} | {ac(f('serverBackNow'))} | {ac(f('serverBackLater'))} |")
    print()


def cohesion(rows):
    out = defaultdict(list)
    for r in rows:
        if r.get("kind") == "coh":
            out[(r["case"], r["arm"])].append(r)
    if not out:
        return
    print("## Cohesion: the leader's lead over his followers' centre along the route, once a second\n")
    print("| Case | Arm | Squads | s sampled | s 25 m ahead or more | s 50 m or more | s 100 m or more | Largest lead, m | "
          "Lead at 60 / 120 s, m | Nearest man at 60 / 120 s, m |")
    print("| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | --- |")
    for (case, arm), sq in sorted(out.items()):
        ev = [J(r, "every10") or [] for r in sq]
        at = lambda i, j: med([e[i][j] for e in ev if len(e) > i])
        n = lambda k: med([float(r[k]) for r in sq])
        print(f"| {case} | {arm} | {len(sq)} | {fmt(n('n'), 0)} | {fmt(n('over25'), 0)} | {fmt(n('over50'), 0)} | "
              f"{fmt(n('over100'), 0)} | {fmt(n('aheadMax'))} | {fmt(at(6, 0))} / {fmt(at(12, 0))} | {fmt(at(6, 1))} / {fmt(at(12, 1))} |")
    print()


def main():
    rows, paths = load(sys.argv[1:])
    events(rows)
    squads(rows)
    cohesion(rows)
    path_table(paths)
    stimuli(rows)
    handoffs(rows)


if __name__ == "__main__":
    main()
