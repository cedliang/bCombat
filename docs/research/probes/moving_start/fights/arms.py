"""Compares the two arms of run.py --extra arms.sqf: the same requests with the moving start and without it.

    python3 -I docs/research/probes/moving_start/fights/arms.py DIR [DIR ...]

A request counts as admitted when the dry run, made alike in both arms, would have taken the soldier over, and as a
candidate when besides his formation leader is not moving to cover himself: the cover task gives such a follower no
first hop of any kind. The tables are drawn for both. All times
run from the request. A soldier who never comes 2 m nearer, or never holds, counts as later than all others in the
medians. Intervals are 95%, by drawing whole squads.
"""
from collections import Counter, defaultdict
from math import inf
from pathlib import Path
from random import Random
from statistics import mean, median
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import read as fights  # noqa: E402

NAMES = ("arm", "dryRun", "dryT", "dryMs", "realMs", "came", "hopEnd", "off_", "jump", "hopT")


def load(folders):
    out, squads, count = [], [], Counter()
    for folder in folders:
        for meta, fps, requests in fights.missions(folder, None):
            if not meta["ok"] or meta["stuck"] or fps < (55 if meta["fps"] == 60 else 27):
                print("left out: mission", meta["mission"], "ok" if meta["ok"] else "failed", "stuck" if meta["stuck"] else "", f"{fps} frames a second")
                continue
            count[meta["fps"]] += 1
            for r in requests:
                r["squad"] = (meta["fps"], meta["mission"], int(r["field"]))
                r["arm"] = (int(r["field"]) + meta["mission"]) % 2
                values = r["what"].split("#")[1:]
                if values:
                    assert len(values) == len(NAMES), r["what"]
                    assert int(values[0]) == r["arm"], (r["squad"], values)
                    r.update(zip(NAMES[1:], values[1:]))
                    for k in ("dryT", "dryMs", "realMs", "off_", "jump", "hopT"):
                        r[k] = float(r[k])
                else:
                    r["dryRun"] = "not asked"
                r["two_"] = r["two"] if r["two"] >= 0 else inf
                r["hold"] = r["endT"] if r["end"] == "holding" else inf
                r["held"] = r["end"] == "holding"
                r["died"] = r["end"] == "dead"
                out.append(r)
            squads += [(meta["fps"], meta["mission"], f) for f in range(9)]
    print("missions:", dict(count))
    return out, squads


def interval(rows, squads, value, stat, rng, draws=2000):
    """The difference of the arms, moving start less control, with its interval."""
    by = defaultdict(list)
    for r in rows:
        by[r["squad"]].append(value(r))
    arms = [[s for s in squads if (s[1] + s[2]) % 2 == a] for a in (0, 1)]

    def one(pick):
        got = [[v for s in side for v in by.get(s, ())] for side in pick]
        if not all(got):
            return None
        a, b = map(stat, got)
        return None if inf in (a, b) else b - a
    here = one(arms)
    drawn = sorted(d for d in (one([rng.choices(side, k=len(side)) for side in arms]) for _ in range(draws)) if d is not None)
    if here is None or not drawn:
        return "-"
    return f"{here:+.2f} [{drawn[int(len(drawn) * .025)]:+.2f} to {drawn[int(len(drawn) * .975)]:+.2f}]"


def middle(values):
    values = list(values)
    return f"{median(values):.2f}" if values else "-"


def main():
    rows, squads = load(sys.argv[1:])
    rng = Random(1)
    moving = [r for r in rows if r["speed"] >= 1.2]
    beside = [r for r in moving if r["off"] is not None]
    wanted = [r for r in rows if r["dryRun"] not in ("not asked", "not wanted")]
    good = [r for r in rows if r["dryRun"] == ""]
    print(f"{len(rows)} requests, {len(moving)} from motion, {len(wanted)} wanted, {len(good)} admitted by the dry run ({len(good) / len(rows):.1%} of all)")
    print("not admitted:", dict(Counter(r["dryRun"] for r in wanted if r["dryRun"]).most_common()))
    refused = [r for r in rows if r["moving"] and any(d[1] == fights.REFUSED for d in r["dry"])]
    print(f"refused by the shipped rule in the control: {sum(r['arm'] == 0 for r in refused)} of {sum(r['arm'] == 0 for r in rows)};",
          f"of these the takeover reaches {sum(r['arm'] == 0 and r['dryRun'] == '' for r in refused)}")

    for fps in (60, 30):
        walked = [r["two"] for r in refused if r["arm"] == 0 and r["squad"][0] == fps and r["order"] == "doMove"]
        print(f"calibration, {fps} frames: the control's refused who walk are 2 m nearer after {fights.mid(walked)} s")

    chosen = [r for r in good if r["behind"] == "false"]
    print(f"candidates, the leader not moving to cover: {len(chosen)} of {len(good)} admitted")

    for cohort, name in ((chosen, "Candidates"), (good, "All admitted, the leader rule against the method")):
        for fps in (None, 60, 30):
            some = [r for r in cohort if fps in (None, r["squad"][0])]
            own = [s for s in squads if fps in (None, s[0])]
            if not some:
                continue
            lines = []
            for what, value, stat in (
                ("2 m nearer, median s", lambda r: r["two_"], median),
                ("holds, median s", lambda r: r["hold"], median),
                ("comes 2 m nearer, share", lambda r: r["two_"] < inf, mean),
                ("holds, share", lambda r: r["held"], mean),
                ("dies on the way, share", lambda r: r["died"], mean),
                ("hits on the way, mean", lambda r: r["hits"], mean),
            ):
                sides = [[value(r) for r in some if r["arm"] == a] for a in (0, 1)]
                if all(sides):
                    lines.append([what, *(f"{stat(s):.2f}" for s in sides), interval(some, own, value, stat, rng)])
            fights.table(f"{name}, {fps or 'both'} frames a second", ["", *(f"{n}, {sum(r['arm'] == a for r in some)}" for a, n in enumerate(("control", "moving start"))), "difference"], lines)

    taken = [r for r in rows if r.get("came")]
    treated = [r for r in chosen if r["arm"] == 1]
    print("\n## The funnel of the moving start\n")
    print("candidates", len(treated), "| of these taken over", sum(bool(r["came"]) for r in treated),
          "| other first orders:", dict(Counter(f"{r['order']}: {r['orderWhy']}" for r in treated if not r["came"]).most_common(8)))
    ran = [r for r in taken if r["came"] == "run"]
    arrived = [r for r in taken if r["hopEnd"] == "arrived"]
    print("taken over", len(taken), "| came to the run", len(ran), "| arrived", len(arrived), f"({len(arrived) / max(1, len(taken)):.0%})", "| held", sum(r["held"] for r in taken))
    print("ended otherwise:", dict(Counter(f"{r['hopEnd'] or 'none'} in {r['came']}, {'dead' if r['died'] else 'alive'}" for r in taken if r["hopEnd"] != "arrived").most_common()))
    print("arrived, not held:", dict(Counter(r["end"] for r in arrived if not r["held"]).most_common()))
    if taken:
        print("2 m nearer, median:", middle(r["two_"] for r in taken), "| end of the hop:", middle(r["hopT"] for r in taken if r["hopT"] >= 0), "| holds:", middle(r["hold"] for r in taken))
        print("most off the checked ground:", sorted((r["off_"] for r in taken), reverse=True)[:6], "| longest extra step:", max(r["jump"] for r in taken))
    ms = sorted(v for r in rows for v in (r.get("dryMs", -1), r.get("realMs", -1)) if v >= 0)
    if ms:
        print(f"ground check: {len(ms)}, median {median(ms):.1f} ms, p99 {ms[int(len(ms) * .99)]:.1f}, most {ms[-1]:.1f}")
    print("\nBy gait and arm, admitted:")
    for (g, a), n in sorted(Counter((r["gait"], r["arm"]) for r in good).items()):
        some = [r for r in good if (r["gait"], r["arm"]) == (g, a)]
        print(f"  {g:26} {'moving start' if a else 'control':13} {n:4}  2 m {middle(r['two_'] for r in some)}  holds {middle(r['hold'] for r in some)}")
    out = [r for r in beside if r["off"] >= 90 and r["dryRun"] == "not wanted"]
    print("\n90 degrees or more off his motion and not wanted:", len(out), dict(Counter(
        "rifle lowered" if "sraswrfl" not in r["anim"] else "prone" if "ppne" in r["anim"] else "walks" if "mwlk" in r["anim"]
        else "body turned away" if fights.angle(r["course"], r["dir"]) > 45 else r["stance"].lower() + ", other" for r in out).most_common()))


if __name__ == "__main__":
    main()
