"""Compares the two arms of leaderless_arms.sqf: squads whose men are held in cover while nobody leads, and squads without.

    python3 -I docs/research/probes/moving_start/fights/leaderless_arms.py DIR [DIR ...]

Shares are of the requests, over everything a squad asked for. "Given up" is the part's own refusal: nobody leads and no hop
can be made. Hits and deaths are those of the squad's other five in the 20 s after their first leader fell, for squads whose
leader fell at least 20 s before the end of the scene. Intervals are 95% and draw whole squads.
"""
from collections import Counter, defaultdict
import json
from math import inf
from pathlib import Path
from random import Random
from statistics import mean
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import read as fights  # noqa: E402

REPLACED = "abandoned: order replaced"
GIVEN_UP = "abandoned: nobody leads, no hop"


def load(folders):
    rows, squads, holds, count = [], {}, [], Counter()
    for folder in folders:
        for meta, fps, requests in fights.missions(folder, None):
            if not meta["ok"] or meta["stuck"] or fps < (55 if meta["fps"] == 60 else 27):
                print("left out: mission", meta["mission"], "ok" if meta["ok"] else "failed", "stuck" if meta["stuck"] else "", fps, "frames a second")
                continue
            count[meta["fps"]] += 1
            arm = lambda field: (int(field) + meta["mission"]) % 2
            events, notes = defaultdict(list), {}
            for line in next(Path(folder).glob(f"*-{meta['fps']}-{meta['mission']:03d}.rpt")).read_text(errors="replace").splitlines():
                if "[MS] E " in line:
                    field, who, what, times = line.split("[MS] E ")[1].split()
                    events[int(field), int(who), what] += [float(x) for x in times.split(",")]
                elif "[LL] H " in line:
                    v = line.split("[LL] H ")[1].strip().split("|")
                    notes[v[0]] = dict(arm=int(v[3]), off=float(v[5]), cap=float(v[6]))
                    assert notes[v[0]]["arm"] == arm(v[1])
                elif "[LL] S " in line:
                    v = line.split("[LL] S ")[1].strip().split("|")
                    notes[v[0]][float(v[1])] = dict(alive=v[2] == "1", moved=float(v[3]), unled=v[4] == "1", claim=v[5])
            holds += notes.values()
            for f in range(9):
                key = (meta["fps"], meta["mission"], f)
                s = squads[key] = dict(arm=arm(f), fell=min(events[f, 0, "death"], default=None))
                deaths = [d for w in range(1, 6) for d in events[f, w, "death"]]
                s["deadAll"], s["foes"] = len(deaths), sum(bool(events[f, w, "death"]) for w in (10, 11, 12))
                fell = s["fell"] if s["fell"] is not None else inf
                kills = [min(events[f, w, "death"]) for w in (10, 11, 12) if events[f, w, "death"]]
                everyone = deaths + events[f, 0, "death"]
                for name, times in (("dead", everyone), ("kills", kills)):
                    s[name + "Before"], s[name + "After"] = sum(t <= fell for t in times), sum(t > fell for t in times)
                if s["fell"] is not None:
                    for span in (10, 20):
                        end = min(fell + span, meta["window"])
                        s["living", span] = sum(max(0, min([end, *events[f, w, "death"]]) - fell) for w in range(1, 6))
                        for name, times in (("shots", [t for w in range(1, 6) for t in events[f, w, "shot"]]), ("kills", kills), ("deaths", deaths)):
                            s[name, span] = sum(fell < t <= end for t in times)
                s["ok"] = s["fell"] is not None and s["fell"] + 20 <= meta["window"]
                if s["ok"]:
                    late = lambda t: s["fell"] < t <= s["fell"] + 20
                    s["dead20"] = sum(map(late, deaths))
                    s["hits20"] = sum(late(h) for w in range(1, 6) for h in events[f, w, "taken"])
                    s["living"] = sum(all(d > s["fell"] for d in events[f, w, "death"]) for w in range(1, 6))
            for r in requests:
                r["squad"] = (meta["fps"], meta["mission"], int(r["field"]))
                r["arm"] = arm(r["field"])
                fell = squads[r["squad"]]["fell"]
                r["late"] = fell is not None and fell <= r["t"] + r["endT"]
                rows.append(r)
    print("missions:", dict(count))
    return rows, squads, holds


def interval(by, squads, draws=4000):
    """The part's arm less the other, mean of the values each squad has in by."""
    rng, strata = Random(1), defaultdict(list)
    for k, s in squads.items():
        strata[k[0], s["arm"]].append(k)

    def one(pick):
        got = [[v for (_, arm), keys in pick.items() if arm == a for k in keys for v in by.get(k, ())] for a in (0, 1)]
        return mean(got[1]) - mean(got[0]) if all(got) else None
    drawn = sorted(d for d in (one({k: rng.choices(v, k=len(v)) for k, v in strata.items()}) for _ in range(draws)) if d is not None)
    return f"{one(strata):+.3f} [{drawn[len(drawn) // 40]:+.3f}, {drawn[-(len(drawn) // 40) - 1]:+.3f}]"


def rate(name, squads, what, span, draws=4000):
    """Shots, kills or deaths for each second one of the other five lives after the leader's fall."""
    rng = Random(1)
    arms = [[(s[what, span], s["living", span]) for s in squads.values() if s["arm"] == a and s["fell"] is not None] for a in (0, 1)]
    ratio = lambda some: sum(n for n, _ in some) / max(1e-9, sum(t for _, t in some))
    drawn = sorted(ratio(rng.choices(arms[1], k=len(arms[1]))) - ratio(rng.choices(arms[0], k=len(arms[0]))) for _ in range(draws))
    print(f"| {name} | {ratio(arms[0]):.4f} | {ratio(arms[1]):.4f} | {ratio(arms[1]) - ratio(arms[0]):+.4f} [{drawn[len(drawn) // 40]:+.4f}, {drawn[-(len(drawn) // 40) - 1]:+.4f}] |")


def line(name, by, squads):
    a, b = ([v for k, vs in by.items() if squads[k]["arm"] == arm for v in vs] for arm in (0, 1))
    if a and b:
        print(f"| {name} | {mean(a):.3f} of {len(a)} | {mean(b):.3f} of {len(b)} | {interval(by, squads)} |")


def main():
    rows, squads, holds = load(sys.argv[1:])
    head = lambda title: print(f"\n### {title}\n\n| | Without the part | With it | Difference |\n| --- | ---: | ---: | ---: |")
    for title, some in (("Runs with an order", [r for r in rows if r["order"]]), ("All requests", rows), ("Requests that ended after the first leader fell", [r for r in rows if r["late"]]),
                        ("First order a hop", [r for r in rows if r["order"] == "direct hop"]), ("First order a walk", [r for r in rows if r["order"] not in ("", "direct hop")])):
        head(title)
        for name, test in (("order replaced", lambda r: r["end"] == REPLACED), ("given up, nobody leads", lambda r: r["end"].startswith(GIVEN_UP)),
                           ("holds", lambda r: r["end"] == "holding"), ("dead on the way", lambda r: r["end"] == "dead"),
                           ("hits in 20 s", lambda r: r["hits20"]), ("dead in 20 s", lambda r: r["dead20"])):
            by = defaultdict(list)
            for r in some:
                if test(r) is not None:
                    by[r["squad"]].append(test(r))
            line(name, by, squads)
    head("A squad's other five in the 20 s after its first leader fell")
    for name, key, need in (("deaths", "dead20", True), ("hits", "hits20", True), ("living when he fell", "living", True), ("deaths in the scene", "deadAll", False), ("ambushers killed", "foes", False)):
        line(name, {k: [s[key]] for k, s in squads.items() if s["ok"] or not need}, squads)
    head("Looked at after the panel: what came before the first leader's fall, when the arms are alike, and what after")
    for name, key in (("own dead before", "deadBefore"), ("own dead after", "deadAfter"), ("ambushers killed before", "killsBefore"), ("ambushers killed after", "killsAfter")):
        line(name, {k: [s[key]] for k, s in squads.items()}, squads)
    for span in (10, 20):
        for what in ("shots", "kills", "deaths"):
            rate(f"{what} a living second, {span} s after", squads, what, span)
    print("\nleader fell in time:", Counter((s["arm"], s["ok"]) for s in squads.values()))
    for arm in (0, 1):
        own = [h for h in holds if h["arm"] == arm]
        print(f"\nholds noted while nobody leads, arm {arm}: {len(own)}, with a cap {sum(h['cap'] == 0.01 or 0 < h['cap'] < 0.02 for h in own)}")
        for after in (0.3, 2.0, 5.0):
            seen = [h[after] for h in own if after in h and h[after]["alive"]]
            if seen:
                print(f"  after {after} s alive {len(seen)}: within 1 m {sum(s['moved'] <= 1 for s in seen)}, farther than 3 m {sum(s['moved'] > 3 for s in seen)}, most {max(s['moved'] for s in seen):.1f} m; nobody leads still {sum(s['unled'] for s in seen)}")
    some = [r for r in rows if r["order"] == "direct hop" and r["late"]]
    print("\nhops of runs that ended after the first leader fell: arm, kind, runs, ends")
    for arm in (0, 1):
        for kind in ("from motion", "braked", "past the man ahead", ""):
            own = [r for r in some if r["arm"] == arm and (kind in r["orderWhy"] if kind else not any(k in r["orderWhy"] for k in ("from motion", "braked", "past the man ahead")))]
            if own:
                print(" ", arm, kind or "other", len(own), dict(Counter(r["end"].split(" (")[0] for r in own).most_common()), "dead in 20 s", sum(bool(r["dead20"]) for r in own))
    print("\nwhy given up:", Counter(r["end"] for r in rows if r["end"].startswith(GIVEN_UP)).most_common(14))


if __name__ == "__main__":
    main()
