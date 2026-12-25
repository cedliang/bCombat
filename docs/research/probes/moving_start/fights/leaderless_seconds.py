"""Splits the seconds after a squad's first leader fell by what each of the other five is doing, for both arms of leaderless_arms.sqf.

    python3 -I docs/research/probes/moving_start/fights/leaderless_seconds.py DIR [DIR ...]

A second belongs to one of these, and so does a round fired in it:

  run        from the first order of a run or hop to cover until the record of it closes: held, given up, replaced
  unled      after a hold that began while nobody led. With the part he is held by it. Without it his STOP is lost
  led after  after an ordinary hold, begun under a living leader after the first one had fallen
  led before after an ordinary hold begun before the first leader fell, when the arms are the same
  none       everything else

A hold's own end is not in the records. "After" a hold therefore runs until his next run starts, he dies or the scene ends.
For "unled" the records say 0.3, 2 and 5 s later whether the hold stands. --known N cuts the "after" states N seconds from
the hold's begin and counts the rest as "none".

The difference of the rounds a living second is split into two parts for each state. "More seconds": the seconds the arm with the
part spends there beyond the other arm, taken from "none", at the mean rate of that state less the mean rate of "none". "Other rate":
the difference of the rates within the state, at the mean share of it. The parts add up to the difference. Intervals are 95%
and draw whole squads.
"""
import argparse
from collections import Counter, defaultdict
from pathlib import Path
from random import Random
from statistics import mean
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import leaderless_arms as arms  # noqa: E402

STATES = ["run", "unled", "led after", "led before", "none"]
HELD = STATES[1:4]
BEFORE_DEATH = 0.35  # s, for whose round killed an ambusher: 80 m take a bullet about 0.1 s


def events(folders):
    out = defaultdict(list)
    for folder in folders:
        for path in Path(folder).glob("*.rpt"):
            fps, mission = map(int, path.stem.split("-")[-2:])
            for line in path.read_text(errors="replace").splitlines():
                if "[MS] E " in line:
                    field, who, what, times = line.split("[MS] E ")[1].split()
                    out[(fps, mission, int(field)), int(who), what] += [float(x) for x in times.split(",")]
    return out


def unled(folders):
    """Holds noted while nobody led: by squad and man, the mission's own times, and the S lines."""
    out = defaultdict(list)
    for folder in folders:
        for path in Path(folder).glob("*.rpt"):
            fps, mission = map(int, path.stem.split("-")[-2:])
            by = {}
            for line in path.read_text(errors="replace").splitlines():
                if "[LL] H " in line:
                    v = line.split("[LL] H ")[1].strip().split("|")
                    by[v[0]] = dict(time=float(v[4]), seen={})
                    out[(fps, mission, int(v[1])), int(v[2])].append(by[v[0]])
                elif "[LL] S " in line:
                    v = line.split("[LL] S ")[1].strip().split("|")
                    by[v[0]]["seen"][float(v[1])] = dict(alive=v[2] == "1", unled=v[4] == "1", held=v[5] == "held")
    return out


def timelines(rows, squads, notes):
    """For each man the (start, state, request) of every stretch, in time from the ambush."""
    men = defaultdict(list)
    for r in rows:
        men[r["squad"], int(r["who"])].append(r)
    # Mission time of the ambush in each squad's field: the holds are in both clocks.
    pairs = defaultdict(list)
    for (squad, who), some in notes.items():
        ends = sorted(r["t"] + r["endT"] for r in men[squad, who] if r["end"] == "holding")
        for h in some:
            pairs[squad].append((h, ends))
    lost = 0
    for squad, some in pairs.items():
        offsets = [h["time"] - e for h, ends in some for e in ends]
        start = max(offsets, key=lambda o: (sum(any(abs(h["time"] - o - e) < 0.06 for e in ends) for h, ends in some), -o))
        for h, ends in some:
            near = [e for e in ends if abs(h["time"] - start - e) < 0.06]
            lost += not near
            h["at"] = near[0] if near else None
    print("holds while nobody led without their request:", lost)
    out = {}
    for squad in squads:
        for who in range(1, 6):
            line = []
            begun = {h["at"]: h for h in notes.get((squad, who), ()) if h["at"] is not None}
            for r in sorted(men[squad, who], key=lambda r: r["t"]):
                if r["order"]:
                    line.append((r["t"] + r["orderT"], "run", r))
                    end = r["t"] + r["endT"]
                    if r["end"] == "holding":
                        line.append((end, "unled" if end in begun else "led before" if squads[squad]["fell"] is None or end < squads[squad]["fell"] else "led after", r))
                        r["hold"] = begun.get(end)
                    else:
                        line.append((end, "none", r))
            out[squad, who] = sorted(line, key=lambda x: x[0])
    return out


def stretches(line, known):
    """(start, end, state, begin of the state, request)"""
    line = [(float("-inf"), "none", None), *line, (float("inf"), "none", None)]
    for (a, state, r), (b, _, _) in zip(line, line[1:]):
        if state in HELD and known and a + known < b:
            yield a, a + known, state, r
            yield a + known, b, "none", None
        else:
            yield a, b, state, r


def tally(squads, lines, seen, span, known):
    out = {}
    for squad, s in squads.items():
        if s["fell"] is None:
            continue
        lo = s["fell"]
        hi = min(lo + span, 60)
        t = out[squad] = Counter()
        men = {}
        for who in range(1, 6):
            dies = min([hi, *seen[squad, who, "death"]])
            men[who] = list(stretches(lines[squad, who], known))
            for a, b, state, _ in men[who]:
                x, y = max(a, lo), min(b, dies)
                if y > x:
                    t["time", state] += y - x
                    t["shots", state] += sum(x < v <= y for v in seen[squad, who, "shot"])
        for foe in (10, 11, 12):
            for d in seen[squad, foe, "death"][:1]:
                if not lo < d <= hi:
                    continue
                t["kills"] += 1
                who = [w for w in range(1, 6) if any(d - BEFORE_DEATH <= v <= d + 0.02 for v in seen[squad, w, "shot"])]
                t["killers", min(len(who), 2)] += 1
                for w in who:
                    last = max(v for v in seen[squad, w, "shot"] if v <= d + 0.02)
                    t["kill", next(state for a, b, state, _ in men[w] if a < last <= b)] += 1 / len(who)
    return out


def figures(some):
    """What one drawn sample of squads says, one arm."""
    n = Counter()
    for t in some:
        n.update(t)
    total = sum(n["time", s] for s in STATES)
    f = {("share", s): n["time", s] / total for s in STATES}
    f |= {("rate", s): n["shots", s] / n["time", s] if n["time", s] else 0 for s in STATES}
    f |= {("killrate", s): n["kill", s] / n["time", s] if n["time", s] else 0 for s in STATES}
    f["all"] = sum(n["shots", s] for s in STATES) / total
    f["killall"] = sum(n["kill", s] for s in STATES) / total
    f["seconds"], f["kills"] = total / len(some), n["kills"] / len(some)
    f["perRound"] = n["kills"] / sum(n["shots", s] for s in STATES)
    return f


def split(a, b, rate, whole):
    out, free = {}, (a[rate, "none"] + b[rate, "none"]) / 2
    for s in STATES:
        # A state one arm never reaches has no rate there.
        both = [f[rate, s] for f in (a, b) if f["share", s]] or [free]
        out["spent", s] = (b["share", s] - a["share", s]) * (mean(both) - free)
        out["fired", s] = (a["share", s] + b["share", s]) / 2 * (b[rate, s] - a[rate, s])
    out["sum"] = b[whole] - a[whole]
    return out


def factors(a, b):
    """Kills a squad = living seconds x rounds a second x kills a round. Each factor's part, averaged over the orders of exchange."""
    x, y = [(f["seconds"], f["all"], f["perRound"]) for f in (a, b)]
    out = []
    for i in range(3):
        j, k = [n for n in range(3) if n != i]
        out.append((y[i] - x[i]) * ((x[j] * x[k] + y[j] * y[k]) / 3 + (x[j] * y[k] + y[j] * x[k]) / 6))
    return dict(zip(("fewer living seconds", "fewer rounds a second", "fewer kills a round"), out)) | {"sum": b["kills"] - a["kills"]}


def report(squads, t, title, draws=2000):
    rng, strata = Random(1), defaultdict(list)
    for k in t:
        strata[squads[k]["arm"], k[0]].append(k)

    def one(pick):
        a, b = (figures([t[k] for (arm, _), keys in pick.items() if arm == n for k in keys]) for n in (0, 1))
        return a, b, split(a, b, "rate", "all"), split(a, b, "killrate", "killall"), factors(a, b)
    a, b, rounds, kills, parts = one(strata)
    drawn = [one({k: rng.choices(v, k=len(v)) for k, v in strata.items()}) for _ in range(draws)]

    def ci(get):
        d = sorted(map(get, drawn))
        return f"[{d[len(d) // 40]:+.3f}, {d[-(len(d) // 40) - 1]:+.3f}]"
    n = [Counter(), Counter()]
    for k, x in t.items():
        n[squads[k]["arm"]].update(x)
    print(f"\n## {title}\n\n| State | Man-seconds without, with | Share | Rounds a second | Rounds |\n| --- | ---: | ---: | ---: | ---: |")
    for s in STATES:
        print(f"| {s} | {n[0]['time', s]:.0f}, {n[1]['time', s]:.0f} | {a['share', s]:.1%}, {b['share', s]:.1%} {ci(lambda d: d[1]['share', s] - d[0]['share', s])} "
              f"| {a['rate', s]:.2f}, {b['rate', s]:.2f} {ci(lambda d: d[1]['rate', s] - d[0]['rate', s])} | {n[0]['shots', s]}, {n[1]['shots', s]} |")
    print(f"| all | {sum(n[0]['time', s] for s in STATES):.0f}, {sum(n[1]['time', s] for s in STATES):.0f} | | {a['all']:.3f}, {b['all']:.3f} | |")
    for name, what, i in (("Rounds a living second", rounds, 2), ("Kills a living second, by the man whose round came last before the death", kills, 3)):
        print(f"\n| {name} | More seconds | Other rate | Both |\n| --- | ---: | ---: | ---: |")
        for s in STATES:
            print(f"| {s} | {what['spent', s]:+.4f} {ci(lambda d: d[i]['spent', s])} | {what['fired', s]:+.4f} {ci(lambda d: d[i]['fired', s])} | {what['spent', s] + what['fired', s]:+.4f} {ci(lambda d: d[i]['spent', s] + d[i]['fired', s])} |")
        for kind in ("spent", "fired"):
            print(f"all {kind}: {sum(what[kind, s] for s in STATES):+.4f} {ci(lambda d: sum(d[i][kind, s] for s in STATES))}")
        print(f"sum: {what['sum']:+.4f} {ci(lambda d: d[i]['sum'])}")
    print("\nkills a squad:", f"{a['kills']:.3f}, {b['kills']:.3f};", "living seconds a squad", f"{a['seconds']:.1f}, {b['seconds']:.1f};", "kills a round", f"{a['perRound']:.4f}, {b['perRound']:.4f} {ci(lambda d: d[1]['perRound'] - d[0]['perRound'])}")
    for k, v in parts.items():
        print(f"  {k}: {v:+.3f} {ci(lambda d: d[4][k])}")
    print("kills for each 100 rounds of a state, without and with:", {s: [round(100 * x["kill", s] / max(1, x["shots", s]), 1) for x in n] for s in STATES})
    print("squad men who fired in the", BEFORE_DEATH, "s before an ambusher's death (0, 1, 2 or more), by arm:", [[x["killers", i] for i in range(3)] for x in n])


def fit(rows):
    """Least squares by hand: the coefficients of rows of (y, [x, ...])."""
    size = len(rows[0][1])
    a = [[sum(x[i] * x[j] for _, x in rows) for j in range(size)] + [sum(x[i] * y for y, x in rows)] for i in range(size)]
    for i in range(size):
        k = max(range(i, size), key=lambda row: abs(a[row][i]))
        a[i], a[k] = a[k], a[i]
        a[i] = [v / a[i][i] for v in a[i]]
        for j in range(size):
            if j != i:
                a[j] = [v - a[j][i] * u for v, u in zip(a[j], a[i])]
    return [row[-1] for row in a]


def start(squads, seen):
    """How unlike the arms were when the leader fell, when nothing sets them apart yet, and the differences with that taken out."""
    fell = [k for k, s in squads.items() if s["fell"] is not None]
    living = {k: sum(all(d > squads[k]["fell"] for d in seen[k, w, "death"]) for w in range(1, 6)) for k in fell}
    foes = {k: 3 - squads[k]["killsBefore"] for k in fell}
    rng = Random(1)

    def show(name, value):
        d = lambda keys: mean(value(k) for k in keys if squads[k]["arm"]) - mean(value(k) for k in keys if not squads[k]["arm"])
        drawn = sorted(d(rng.choices(fell, k=len(fell))) for _ in range(2000))
        print(f"| {name} | {mean(value(k) for k in fell if not squads[k]['arm']):.2f} | {mean(value(k) for k in fell if squads[k]['arm']):.2f} | {d(fell):+.2f} [{drawn[50]:+.2f}, {drawn[-51]:+.2f}] |")
    print("\n## When the leader fell, and the differences with that taken out\n\n| | Without | With | Difference |\n| --- | ---: | ---: | ---: |")
    show("others living", living.get)
    show("ambushers left", foes.get)
    show("seconds from the ambush", lambda k: squads[k]["fell"])
    early = lambda k: [float(squads[k]["fell"] < t) for t in (4, 8, 15)]
    for name, value, per in (("rounds a living second, 10 s", lambda k: squads[k]["shots", 10], 10), ("rounds a living second, 20 s", lambda k: squads[k]["shots", 20], 20),
                             ("kills after the fall, a squad whose leader fell", lambda k: squads[k]["killsAfter"], 0)):
        def one(keys, more):
            second = mean(squads[k]["living", per] for k in keys) if per else 1
            alive = lambda k: squads[k]["living", per] if per else living[k]
            return fit([(value(k), [1, squads[k]["arm"], alive(k), *([living[k], foes[k], *early(k)] if more and per else [foes[k], *early(k)] if more else [])]) for k in keys])[1] / second
        for more in (False, True):
            drawn = sorted(one(rng.choices(fell, k=len(fell)), more) for _ in range(1000))
            print(f"{name}, {'men, ambushers and time of the fall' if more else 'men'} taken out: {one(fell, more):+.3f} [{drawn[25]:+.3f}, {drawn[-26]:+.3f}]")


def held(squads, lines, seen):
    """The first seconds of the holds begun after the fall: who fires, from what posture, under what fire."""
    some = defaultdict(list)
    for (squad, who), line in lines.items():
        fell = squads[squad]["fell"]
        for a, _, state, r in stretches(line, 0):
            if fell is not None and a >= fell and state in ("unled", "led after"):
                nxt = min([x for x, s, _ in line if x > a] + [60, *seen[squad, who, "death"]])
                some[state, squads[squad]["arm"]].append((squad, who, a, nxt, r))
    some["unled, riflemen", 0], some["unled, riflemen", 1] = ([h for h in some["unled", arm] if h[1] != 1] for arm in (0, 1))
    for state in ("unled", "led after"):
        for arm in (0, 1):
            some[state + ", begun within 10 s of the ambush", arm] = [h for h in some[state, arm] if h[2] < 10]

    def window(hold, lo, hi):
        """Seconds, rounds, close passes, hits; None if he has less than half of the time."""
        squad, who, a, nxt, _ = hold
        x, y = a + lo, min(a + hi, nxt)
        return None if y - x < 0.5 * (hi - lo) else (y - x, *(sum(x < v <= y for v in seen[squad, who, what]) for what in ("shot", "pass", "taken")))
    print("\n## Holds begun after the fall, by seconds from the hold\n\n| Seconds, state, arm | Men | Rounds a second | Fired at all | Rounds a second of those who did | Close passes a second | Hits a second |\n| --- | ---: | ---: | ---: | ---: | ---: | ---: |")
    for lo, hi in ((0, 2), (2, 5), (5, 10), (10, 20)):
        for (state, arm), holds in sorted(some.items()):
            got = [w for w in (window(h, lo, hi) for h in holds) if w]
            time = sum(w[0] for w in got)
            busy = [w for w in got if w[1]]
            print(f"| {lo} to {hi}, {state}, {'with' if arm else 'without'} | {len(got)} | {sum(w[1] for w in got) / time:.2f} | {len(busy)} ({len(busy) / len(got):.0%}) "
                  f"| {sum(w[1] for w in busy) / max(1e-9, sum(w[0] for w in busy)):.2f} | {sum(w[2] for w in got) / time:.2f} | {sum(w[3] for w in got) / time:.2f} |")

    # Seconds 2 to 5 of "unled": how much of the gap is fewer men firing, how much fewer rounds of those who fire.
    rng, by = Random(1), defaultdict(list)
    for arm in (0, 1):
        for h in some["unled", arm]:
            if window(h, 2, 5):
                by[arm, h[0]].append(window(h, 2, 5))
    keys = [[k for k in by if k[0] == arm] for arm in (0, 1)]

    def gap(pick):
        f = []
        for ks in pick:
            got = [w for k in ks for w in by[k]]
            time, busy = sum(w[0] for w in got), sum(w[0] for w in got if w[1])
            f.append((busy / time, sum(w[1] for w in got) / busy))
        (p, q), (u, v) = f
        return u * v - p * q, (u - p) * (q + v) / 2, (v - q) * (p + u) / 2
    drawn = [gap([rng.choices(k, k=len(k)) for k in keys]) for _ in range(2000)]
    print("\nseconds 2 to 5, unled, with less without, in rounds a second:")
    for i, name in enumerate(("all", "fewer men fire", "those who fire, fire less")):
        d = sorted(x[i] for x in drawn)
        print(f"  {name}: {gap(keys)[i]:+.2f} [{d[50]:+.2f}, {d[-51]:+.2f}]")
    for arm in (0, 1):
        silent = [h for h in some["unled", arm] if (window(h, 2, 5) or (0, 1))[1] == 0]
        later = [window(h, 5, 10) for h in silent]
        print("  silent then, arm", arm, len(silent), "of them alive and unmoved in seconds 5 to 10", sum(w is not None for w in later), "and firing", sum(bool(w and w[1]) for w in later))
    print("\nstance the last animation before the hold leads to, and rounds a second in seconds 2 to 5:")
    for arm in (0, 1):
        poses = defaultdict(list)
        for h in some["unled", arm]:
            anim = h[4]["path"][-1][-1].split("_")[-1] if h[4]["path"] else ""
            poses[{"erc": "upright", "knl": "kneeling", "pne": "prone"}.get(anim[5:8], anim[:12] or "no sample")].append(window(h, 2, 5))
        for pose, got in poses.items():
            seen2 = [w for w in got if w]
            print(f"  {arm} {pose}: {len(got)}, {sum(w[1] for w in seen2) / max(1e-9, sum(w[0] for w in seen2)):.2f}")
    print("\nthe hold stands, nobody leads still, of the living, 0.3, 2 and 5 s later:")
    for arm in (0, 1):
        for after in (0.3, 2.0, 5.0):
            v = [h[4]["hold"]["seen"][after] for h in some["unled", arm] if h[4]["hold"]["seen"].get(after, {}).get("alive")]
            print(f"  {arm} {after}: {sum(x['held'] for x in v)}, {sum(x['unled'] for x in v)} of {len(v)}")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folders", nargs="+")
    parser.add_argument("--known", type=float, default=0)
    args = parser.parse_args()
    rows, squads, _ = arms.load(args.folders)
    seen, notes = events(args.folders), unled(args.folders)
    lines = timelines(rows, squads, notes)
    for span, title in ((10, "The 10 s after the leader fell"), (20, "The 20 s after the leader fell"), (60, "From the leader's fall to the end of the scene")):
        report(squads, tally(squads, lines, seen, span, args.known), title)
    held(squads, lines, seen)
    start(squads, seen)


if __name__ == "__main__":
    main()
