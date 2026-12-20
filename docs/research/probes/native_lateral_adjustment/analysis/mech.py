import sys, collections
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sqfrows import rows

path = sys.argv[1]
data = rows(path, "nl")
samples = collections.defaultdict(list)
events = collections.defaultdict(list)
starts = {}
for shard, r in data:
    if r[0] == "s":
        samples[(shard, r[1])].append(r)
    elif r[0] == "event":
        events[(shard, r[1])].append(r)
    elif r[0] == "start":
        starts[(shard, r[1])] = r


def fmt(v):
    return "(" + ",".join(f"{x:+.2f}" for x in v) + ")"


def at(ss, t):
    best = None
    for s in ss:
        if s[2] <= t:
            best = s
    return best or ss[0]


def feetmid(s):
    lf, rf = s[6][3], s[6][4]
    return [(lf[0] + rf[0]) / 2, (lf[1] + rf[1]) / 2]


for key in sorted(samples, key=lambda k: (k[0], k[1])):
    ss = samples[key]
    shard, lane = key
    timeline = []
    last = None
    for s in ss:
        if s[3] != last:
            timeline.append(f"{s[2]:.2f}:{s[3]}")
            last = s[3]
    ev = "; ".join(f"{e[2]:.2f} {e[3]} {e[4]} (from {e[5]})" for e in events[key])
    fin = ss[-1]
    o = fin[4]
    peak = max(ss, key=lambda s: abs(s[4][0]))
    print(f"== {lane}  [{starts.get(key, ['', '', '?'])[2]}]")
    print(f"   events: {ev}")
    print(f"   anims : {' | '.join(timeline)}")
    print(f"   origin final {fmt(o[:2])} peak-x {peak[4][0]:+.3f}@{peak[2]:.2f}  dir {fin[8]}  cmd {fin[10]} unitPos {fin[11]}")
    # settled geometry at t=2.3 (before exits) and at end
    for tt in (2.3, NL := 15.9):
        s = at(ss, tt)
        fm = feetmid(s)
        bones = s[6]
        print(f"   t={tt:4.1f} {s[3]:32s} org {fmt(s[4][:2])} feet {fmt(fm)} eye {fmt(s[5])} eye-feet x {s[5][0]-fm[0]:+.3f} "
              f"pelvis {bones[0][0]:+.2f} sp2 {bones[1][0]:+.2f} sp3 {bones[2][0]:+.2f} lsh {s[7][0][0]:+.2f} rsh {s[7][1][0]:+.2f}")
    # movement progress for move lanes
    mv = [e for e in events[key] if e[3] in ("domove", "moveto")]
    if mv:
        t0 = mv[0][2]
        tgt = mv[0][4]
        base = at(ss, t0)[4]
        def prog(s):
            d = [s[4][0] - base[0], s[4][1] - base[1]]
            L = (tgt[0] ** 2 + tgt[1] ** 2) ** 0.5
            return (d[0] * tgt[0] + d[1] * tgt[1]) / L
        out = []
        for thr in (0.4, 1.0, 3.0):
            hit = next((s[2] - t0 for s in ss if s[2] >= t0 and prog(s) >= thr), None)
            out.append(f"{thr}m:{hit:.2f}s" if hit is not None else f"{thr}m:never")
        print(f"   progress from {t0:.2f}: {'  '.join(out)}  final prog {prog(fin):.2f}  final speed {fin[9]}")
