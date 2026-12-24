"""Rounds fired between the steps of each lane of lanes.sqf: python3 -I read.py LOG [--states LABEL]"""
import collections
import re
import statistics
import sys

SHOT = re.compile(r'\["([\d.]+)",(-?[\d.e+-]+),(-?[\d.e+-]+),"(-?[\d.]+)"\]')


def main():
    want = sys.argv[sys.argv.index("--states") + 1] if "--states" in sys.argv else None
    lanes = collections.OrderedDict()
    for line in open(sys.argv[1], errors="replace"):
        m = re.search(r"\[FO\] (LANE|STATE|SHOTS|WAVE|UNKNOWN|setting) (.*)", line)
        if not m:
            continue
        kind, rest = m.groups()
        if kind in ("WAVE", "UNKNOWN", "setting"):
            print(kind, rest)
            continue
        key = re.match(r"wave=(\d+) lane=(.*?)#(\d+) ?", rest)
        lane = lanes.setdefault(key.groups(), {"states": [], "shots": [], "meta": ""})
        rest = rest[key.end():]
        if kind == "LANE":
            lane["meta"] = rest
        elif kind == "STATE":
            lane["states"].append(rest)
        else:
            lane["shots"] += [(float(t), float(a), float(b), float(f)) for t, a, b, f in SHOT.findall(rest)]
    groups = collections.OrderedDict()
    for (wave, label, _), lane in lanes.items():
        groups.setdefault((wave, label), []).append(lane)
    for (wave, label), members in groups.items():
        steps = [(float(re.search(r'"([\d.]+)"', s).group(1)), re.search(r'before (\[.*?\])', s).group(1).replace('""', "'"))
                 for s in members[0]["states"] if "before" in s]
        end = float(re.search(r"end=([\d.]+)", members[0]["meta"]).group(1))
        print(f"\n[{wave}] {label}  n={len(members)}  moved={[int(re.search('moved=(-?[0-9]+)', m['meta']).group(1)) for m in members]}"
              f" friendhits={[int(re.search('friendhits=(-?[0-9]+)', m['meta']).group(1)) for m in members]}")
        for (t, what), stop in zip(steps, [s[0] for s in steps[1:]] + [end]):
            # The first half second after a step is the round already on its way through the trigger.
            shots = [[s for s in m["shots"] if t + 0.5 <= s[0] < stop] for m in members]
            counts = [len(s) for s in shots]
            other = sum(1 for lane in shots for s in lane if s[2] >= 0 and s[2] < s[1])
            print(f"   {t:5.1f}-{stop:<5.1f} {what:32} fired {sum(c > 0 for c in counts)}/{len(counts)}"
                  f"  rounds {counts}  median {statistics.median(counts)}" + (f"  at the second enemy {other}" if other else ""))
        first = [min((s[0] for s in m["shots"]), default=None) for m in members]
        fired = [f for f in first if f is not None]
        if fired:
            print(f"   first round: median {statistics.median(fired):.2f} s, {len(fired)}/{len(first)} fired; rounds in 5 s {[sum(s[0] < 5 for s in m['shots']) for m in members]}")
        if want and want in label:
            for m in members[:3]:
                print("\n".join("      " + s for s in m["states"]))


if __name__ == "__main__":
    main()
