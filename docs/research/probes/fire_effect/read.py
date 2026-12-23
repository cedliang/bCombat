"""Read [FE] rows from fire-effect probe logs and print the report's tables.

    python3 -I docs/research/probes/fire_effect/read.py curve LOG [LOG ...]
    python3 -I docs/research/probes/fire_effect/read.py rounds LOG [LOG ...]
    python3 -I docs/research/probes/fire_effect/read.py calib LOG [LOG ...]
    python3 -I docs/research/probes/fire_effect/read.py place LOG [LOG ...]
    python3 -I docs/research/probes/fire_effect/read.py gaps LOG [LOG ...]

Each log is the RPT run.py saved; its first line is the run's JSON header. Arms come from that header.
"""
import json
import re
import statistics as st
import sys
from collections import defaultdict

ROW = re.compile(r"\[FE\] (\w[\w-]*) (.*)$")
# Probe revisions whose bin rows logged the rounds that struck the subject under both "hits" and "hitS" (SQF names
# are case-blind): their "hits" (his rounds that struck an east soldier) is unknown.
HITS_UNKNOWN = ("cda2c9f", "146a0e8", "5acb875", "a4397ad", "e0114eb", "a4b3305")


def rows(path):
    with open(path, errors="replace") as fh:
        head = json.loads(fh.readline())
        for line in fh:
            m = ROW.search(line.rstrip())
            if not m:
                continue
            kind, rest = m.groups()
            vals = {}
            for tok in rest.split(" "):
                if "=" in tok:
                    k, v = tok.split("=", 1)
                    vals[k] = v
            if kind == "bin" and head.get("checkout", "")[:7] in HITS_UNKNOWN:
                vals["hits"] = "nan"
            yield head, kind, vals


def num(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return None


def mean(xs):
    xs = [x for x in xs if x is not None]
    return st.mean(xs) if xs else float("nan")


def sd(xs):
    xs = [x for x in xs if x is not None]
    return st.stdev(xs) if len(xs) > 1 else float("nan")


# Bins of 5 s: 0 acquisition, 1-3 before (5-20 s), 4-7 under fire (20-40 s), 8-9 just after, 10-12 later.
PHASES = {"before": range(1, 4), "under": range(4, 8), "after1": range(8, 10), "after2": range(10, 13)}


def lanes_of(paths):
    """Response-curve lanes only (their cell starts with the range)."""
    lanes = {}
    for path in paths:
        for head, kind, v in rows(path):
            if kind not in ("bin", "lane") or not v.get("cell", "").split("/")[0].isdigit():
                continue
            key = (path, v.get("lane"))
            if kind == "bin":
                lane = lanes.setdefault(key, {"arm": head["arm"], "cell": v["cell"], "bins": {}})
                lane["bins"][int(v["bin"])] = v
            elif kind == "lane":
                lanes.setdefault(key, {"arm": head["arm"], "cell": v["cell"], "bins": {}})["summary"] = v
    return lanes


def phase(lane, name, field, per=10.0, avg=False):
    bins = [lane["bins"].get(b) for b in PHASES[name]]
    bins = [b for b in bins if b]
    if not bins:
        return None
    if avg:  # sample-weighted mean of a per-sample average
        n = sum(num(b["n"]) for b in bins)
        return sum(num(b[field]) * num(b["n"]) for b in bins) / n if n else None
    total = sum(num(b[field]) for b in bins)
    return total * per / (5.0 * len(bins))


def share(lane, name, field):
    bins = [lane["bins"].get(b) for b in PHASES[name]]
    bins = [b for b in bins if b]
    n = sum(num(b["n"]) for b in bins)
    return sum(num(b[field]) for b in bins) / n if n else None


def cell_key(cell):
    rng, fire, *_ = cell.split("/")
    order = {"none": -1, "cover": 100, "mix": 101}
    f = num(fire)
    return (int(rng), order.get(fire, f if f is not None else 200), fire)


def curve(paths):
    lanes = lanes_of(paths)
    groups = defaultdict(list)
    for lane in lanes.values():
        groups[(lane["arm"], lane["cell"])].append(lane)
    print("| Arm | Range m | Fire | n | Rounds/10 s before | under | 0-10 s after | 10-25 s after | Under/before | Hits/10 s before | under |"
          " Near passes/10 s under | Level under (max) | getSuppression under | Prone/crouch/stand under | Head exposed before / under |"
          " Own-cover strikes/10 s before / under | Moved > 3 m | Struck him/10 s under |")
    print("|" + " --- |" * 19)
    for (arm, cell), ls in sorted(groups.items(), key=lambda kv: (kv[0][0], cell_key(kv[0][1]), kv[0][1])):
        rng, fire = cell.split("/", 1)
        b = [phase(l, "before", "shots") for l in ls]
        u = [phase(l, "under", "shots") for l in ls]
        a1 = [phase(l, "after1", "shots") for l in ls]
        a2 = [phase(l, "after2", "shots") for l in ls]
        ratio = mean(u) / mean(b) if mean(b) > 0 else float("nan")
        hb = [phase(l, "before", "hits") for l in ls]
        hu = [phase(l, "under", "hits") for l in ls]
        near = [phase(l, "under", "near") for l in ls]
        lv = [phase(l, "under", "level", avg=True) for l in ls]
        lvmax = max((num(l["bins"][k]["level"]) for l in ls for k in PHASES["under"] if k in l["bins"]), default=float("nan"))
        sup = [phase(l, "under", "sup", avg=True) for l in ls]
        pr = mean([share(l, "under", "prone") for l in ls])
        cr = mean([share(l, "under", "crouch") for l in ls])
        stn = mean([share(l, "under", "stand") for l in ls])
        eb = mean([share(l, "before", "expHead") for l in ls])
        eu = mean([share(l, "under", "expHead") for l in ls])
        lvtxt = "n/a" if arm == "native" else f"{mean(lv):.1f} ({lvmax:.0f})"
        ob = [phase(l, "before", "ownCover") if "ownCover" in l["bins"].get(1, {}) else None for l in ls]
        ou = [phase(l, "under", "ownCover") if "ownCover" in l["bins"].get(1, {}) else None for l in ls]
        moved = sum(1 for l in ls if num(l.get("summary", {}).get("disp")) is not None and num(l["summary"]["disp"]) > 3)
        print(f"| {arm} | {rng} | {fire} | {len(ls)} | {mean(b):.1f} ± {sd(b):.1f} | {mean(u):.1f} ± {sd(u):.1f} | {mean(a1):.1f} | {mean(a2):.1f} |"
              f" {ratio:.2f} | {mean(hb):.2f} | {mean(hu):.2f} | {mean(near):.1f} | {lvtxt} | {mean(sup):.2f} |"
              f" {pr:.2f}/{cr:.2f}/{stn:.2f} | {eb:.2f} / {eu:.2f} | {mean(ob):.1f} / {mean(ou):.1f} | {moved}/{len(ls)} |"
              f" {mean([phase(l, 'under', 'hitS') for l in ls]):.1f} |")


def recovery(paths):
    """Rounds and level per 5 s bin, per arm and cell."""
    lanes = lanes_of(paths)
    groups = defaultdict(list)
    for lane in lanes.values():
        groups[(lane["arm"], lane["cell"])].append(lane)
    print("| Arm | Cell | n | " + " | ".join(f"{5*b}-{5*b+5}" for b in range(13)) + " |")
    print("|" + " --- |" * 16)
    for (arm, cell), ls in sorted(groups.items(), key=lambda kv: (kv[0][0], cell_key(kv[0][1]), kv[0][1])):
        cells = []
        for b in range(13):
            shots = mean([num(l["bins"][b]["shots"]) for l in ls if b in l["bins"]])
            lv = mean([num(l["bins"][b]["level"]) for l in ls if b in l["bins"]])
            cells.append(f"{shots:.1f}" + ("" if arm == "native" else f" ({lv:.0f})"))
        print(f"| {arm} | {cell} | {len(ls)} | " + " | ".join(cells) + " |")


def rounds(paths):
    """Scripted and real rounds: Suppressed arrival by measured pass, bCombat penalty and level step."""
    data = defaultdict(list)
    for path in paths:
        for head, kind, v in rows(path):
            if kind != "round":
                continue
            p = num(v["pass"])
            imp = num(v["impact"])
            sup_d = num(v["supD"])
            data[(head["arm"], v["mode"], v["cell"].split("/")[1] if "/" in v["cell"] else "")].append(
                (p, imp, sup_d, num(v["sup0"]), num(v["sup1"]), num(v["lv0"]), num(v["lv1"]), num(v["pen"])))
    edges = [0, 0.5, 1, 1.5, 2, 3, 4, 5, 6, 7, 8, 10, 15, 9999]
    print("| Arm | Source | Pass m | Rounds | Suppressed arrived | EH distance (mean) | getSuppression step | bCombat penalty | Level step |")
    print("|" + " --- |" * 9)
    for arm in sorted({k[0] for k in data}):
        for mode in ("script", "real"):
            recs = [r for k, rs in data.items() if k[0] == arm and k[1] == mode for r in rs]
            if not recs:
                continue
            for lo, hi in zip(edges, edges[1:]):
                sel = [r for r in recs if lo <= (r[0] if r[1] < 0 else min(r[0], r[1])) < hi]
                if not sel:
                    continue
                arrived = [r for r in sel if r[2] >= 0]
                steps = [r[4] - r[3] for r in sel if r[4] is not None and r[4] >= 0]
                pens = [r[7] for r in sel if r[7] is not None and r[7] >= 0]
                lsteps = [r[6] - r[5] for r in sel if r[6] is not None and r[6] >= 0 and r[5] >= 0]
                print(f"| {arm} | {mode} | {lo}-{hi if hi < 9999 else '∞'} | {len(sel)} | {len(arrived)} |"
                      f" {mean([r[2] for r in arrived]):.2f} | {mean(steps):+.3f} | {mean(pens) if pens else float('nan'):.1f} |"
                      f" {mean(lsteps) if lsteps else float('nan'):+.1f} |")


def calib(paths):
    """Per calibration lane: rounds, arrivals, getSuppression and level reached, knowledge, danger causes."""
    out = defaultdict(lambda: defaultdict(list))
    danger = defaultdict(list)
    for path in paths:
        for head, kind, v in rows(path):
            if kind == "round" and v["cell"].split("/")[0] in ("real", "script", "table", "tableCover"):
                out[(head["arm"], v["cell"])]["rounds"].append(v)
            elif kind == "lane" and v.get("kind"):
                out[(head["arm"], v["cell"])]["lane"].append(v)
            elif kind == "danger":
                danger[(head["arm"], v["lane"])].append(v["causes"])
            elif kind == "bin" and v["cell"].split("/")[0] in ("real", "script", "table", "tableCover"):
                out[(head["arm"], v["cell"])]["bins"].append(v)
    print("| Arm | Lane | n lanes | Rounds | Arrived | Pass m (mean, sd) | EH distance | getSuppression max | Level max | knowsAbout | Behaviour (COMBAT at s) |")
    print("|" + " --- |" * 11)
    for (arm, cell), d in sorted(out.items()):
        rs = d["rounds"]
        passes = [num(r["pass"]) for r in rs]
        arrived = [r for r in rs if num(r["supD"]) >= 0]
        supmax = max((num(r["sup1"]) for r in rs), default=float("nan"))
        lvmax = max((num(r["lv1"]) for r in rs), default=float("nan"))
        ls = d["lane"]
        knows = "/".join(l.get("knows", "") for l in ls)
        beh = "/".join(f"{l.get('behaviour', '')} ({l.get('combatAt', '')})" for l in ls)
        print(f"| {arm} | {cell} | {len(ls)} | {len(rs)} | {len(arrived)} | {mean(passes):.2f}, {sd(passes):.2f} |"
              f" {mean([num(r['supD']) for r in arrived]):.2f} | {supmax:.3f} | {lvmax:.0f} | {knows} | {beh} |")
    for key, cs in sorted(danger.items()):
        print("danger", key, " ".join(cs))
    print()
    for (arm, cell), d in sorted(out.items()):
        if cell.startswith("table"):
            print(f"{arm} {cell}")
            for r in d["rounds"]:
                print(f"   aim={r['aim']} pass={r['pass']} impact={r['impact']} supD={r['supD']} pen={r['pen']}"
                      f" lv {r['lv0']}->{r['lv1']} sup {r['sup0']}->{r['sup1']}")


def gaps(paths):
    """From each curve lane's shot times: the longest pause in the 15 s before and in the 20 s under fire, and the
    share of lanes that fired nothing under fire."""
    times = {}
    cells = {}
    for path in paths:
        for head, kind, v in rows(path):
            if kind == "shots" and v["cell"].split("/")[0].isdigit():
                times.setdefault((path, v["lane"]), []).extend(int(x) / 10 for x in v["t"].split(",") if x)
                cells[(path, v["lane"])] = (head["arm"], v["cell"])
            elif kind == "lane" and v["cell"].split("/")[0].isdigit():
                times.setdefault((path, v["lane"]), [])
                cells[(path, v["lane"])] = (head["arm"], v["cell"])

    def longest(ts, a, b):
        inside = [a] + sorted(t for t in ts if a <= t < b) + [b]
        return max(y - x for x, y in zip(inside, inside[1:]))

    groups = defaultdict(list)
    for key, ts in times.items():
        groups[cells[key]].append(ts)
    print("| Arm | Cell | n | Longest pause before (median, max) s | under (median, max) s | Silent under fire |")
    print("|" + " --- |" * 6)
    for (arm, cell), tss in sorted(groups.items(), key=lambda kv: (kv[0][0], cell_key(kv[0][1]), kv[0][1])):
        lb = [longest(ts, 5, 20) for ts in tss]
        lu = [longest(ts, 20, 40) for ts in tss]
        silent = sum(1 for ts in tss if not any(20 <= t < 40 for t in ts))
        print(f"| {arm} | {cell} | {len(tss)} | {st.median(lb):.1f}, {max(lb):.1f} | {st.median(lu):.1f}, {max(lu):.1f} | {silent}/{len(tss)} |")


def place(paths):
    for path in paths:
        print(f"## {path}")
        lanes = defaultdict(list)
        shots = defaultdict(list)
        arms = {}
        win = (28, 40, 55)
        with open(path, errors="replace") as fh:
            for line in fh:
                m = re.search(r"\[FE\] job file=place\.sqf params=(.*)$", line.rstrip().rstrip('"'))
                if m:
                    p = json.loads(m.group(1))
                    win = tuple((p + [None, 28, 40, 55])[k] or d for k, d in ((2, 28), (3, 40), (4, 55)))
        print(f"   end at {win[0]} s, hand back at {win[1]} s, stop at {win[2]} s")
        for head, kind, v in rows(path):
            if kind == "pt":
                lanes[v["lane"]].append(v)
            elif kind == "pshot":
                shots[v["lane"]].append(v)
            elif kind in ("plane", "parm"):
                arms.setdefault(v["lane"], {}).update({f"{kind}.{k}": x for k, x in v.items()})
        for lid in sorted(lanes, key=lambda s: int(s[1:])):
            pts = lanes[lid]
            arm = pts[0]["arm"]
            end = pts[0]["end"]

            def shots_between(a, b):
                return sum(1 for s in shots[lid] if a <= num(s["t"]) < b)

            cmds = []
            for p in pts:
                tag = f"{p['cmd'] or '-'}"
                if not cmds or cmds[-1][1] != tag:
                    cmds.append((p["t"], tag))
            sel = [s for s in shots[lid] if 13 <= num(s["t"]) < win[0]]
            mm = mean([num(s["mMem"]) for s in sel])
            ma = mean([num(s["mAct"]) for s in sel])
            a = arms.get(lid, {})
            print(f"{lid} arm={arm} end={end} shots 0-8={shots_between(0, 8)} 8-13={shots_between(8, 13)} 13-{win[0]}={shots_between(13, win[0])}"
                  f" {win[0]}-{win[1]}={shots_between(win[0], win[1])} {win[1]}-{win[2]}={shots_between(win[1], win[2])} | at arm: view={a.get('parm.view')} lastSeen={a.get('parm.lastSeen')}"
                  f" memFromSeen={a.get('parm.memFromSeen')} memFromNow={a.get('parm.memFromNow')} err={a.get('parm.err')} | aim miss mem={mm:.1f} act={ma:.1f} | final slot={a.get('plane.slot')}"
                  f" moved={a.get('plane.moved')} cmd={a.get('plane.cmd')}")
            print("     cmd: " + " ".join(f"{t}:{c}" for t, c in cmds))
            vis = [(p["t"], p["view"]) for p in pts if num(p["t"]) in (7.5, 8.5, 9.0, 12.5, 13.0, 20.0, 27.5)]
            print("     view: " + " ".join(f"{t}:{x}" for t, x in vis) + "   slot@55: " + pts[-1]["slot"] + " lead: " + pts[-1]["lead"])


if __name__ == "__main__":
    mode, *logs = sys.argv[1:]
    {"curve": lambda p: (curve(p), print(), recovery(p)), "rounds": rounds, "calib": calib, "place": place, "gaps": gaps}[mode](logs)
