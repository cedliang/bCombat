"""Torso points screened while settled in a lean, per role, from bench_lean polls.
python3 analysis/leanscreen.py <ab dir>... """
import sys, collections, glob
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sqfrows import parse
hist = collections.defaultdict(collections.Counter)
for d in sys.argv[1:]:
    for f in glob.glob(d + "/head-s*.log") + glob.glob(d + "/base-s*.log"):
        for line in open(f, errors="replace"):
            i = line.find("[lean poll] ")
            if i < 0: continue
            try: r = parse(line[i+12:].rstrip().rstrip('"').replace('""', '"'))
            except Exception: continue
            if r[14].startswith("aadjpknl") and r[6] >= 0:
                hist[(r[0], r[2], round(r[4][0], 1))][int(r[6])] += 1
for k in sorted(hist):
    c = hist[k]; n = sum(c.values())
    print(*k, "n=%d" % n, " ".join("%d:%.2f" % (b, c[b] / n) for b in range(4)))
