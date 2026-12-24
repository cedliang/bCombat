"""What known.sqf logged besides the coin: the looks for a corner, what they cost, and the turns taken.

    python3 -I docs/research/probes/corner_routine/known.py .hemttout/test/ab/<run> [...]
"""
from collections import Counter, defaultdict
import json
from pathlib import Path
import re
import sys

LINE = re.compile(r'"?\[(CR[ATLP])\] (\[.*\])')


def at(values, share):
    return sorted(values)[min(len(values) - 1, int(share * len(values)))] if values else float("nan")


def spread(values):
    return f"{sum(values) / max(1, len(values)):.2f} ms by the mean, {at(values, .5):.2f} median, {at(values, .95):.2f} one in twenty, {at(values, .99):.2f} one in a hundred, {max(values):.2f} most"


got = defaultdict(list)
servers = 0
for folder in sys.argv[1:]:
    for path in sorted(Path(folder).glob("*-s*.log")):
        servers += 1
        for line in path.read_text(errors="replace").splitlines():
            found = LINE.search(line)
            if found and "diag_log" not in line:
                got[found[1]].append(json.loads(found[2].replace('""', '"')))
print(servers, "server logs")

looks = got["CRL"]
print("\nlooks", len(looks), "| found", sum(r[3] == "" for r in looks))
for place in sorted({r[1] for r in looks}):
    rows = [r for r in looks if r[1] == place]
    print(f"  enemy {place + 1} of the sweep: {len(rows)} looks, {sum(r[3] == '' for r in rows)} found a corner")
print("  why none:", Counter(r[3] for r in looks if r[3]).most_common(12))
print("  a look:", spread([r[2] for r in looks]))
print("  that found one:", spread([r[2] for r in looks if r[3] == ""]))
print("placing the enemies:", spread([r[0] for r in got["CRP"]]), "| enemies", sorted(Counter(r[1] for r in got["CRP"]).items()))
print("the forecast:", spread([r[4] for r in looks]))
table = Counter((r[3] == "", r[5] > 0) for r in looks)
print("  look found / forecast says a step:", {("found" if a else "none") + "/" + ("step" if b else "no step"): n for (a, b), n in sorted(table.items())})
print("  ms spent on looks where the forecast says no step: %.0f of %.0f" % (sum(r[2] for r in looks if r[5] == 0), sum(r[2] for r in looks)))

tosses = got["CRA"]
print("\ntosses", Counter((r[0], r[4], r[3]) for r in tosses))
for kind in ("own", "other"):
    rows = [r for r in tosses if r[0] == kind]
    print(f"  {kind}: {len(rows)}, another enemy sees him where he comes out in {sum(r[5] > 0 for r in rows)}, metres {at([r[6] for r in rows], .5)}, "
          f"sighting {at([r[7] for r in rows], .5)} s old, sent {at([r[8] for r in rows], .5)} s after the find (nine in ten within {at([r[8] for r in rows], .9)})")
turns = got["CRT"]
for kind in ("own", "other"):
    for first in (True, False):
        rows = [r for r in turns if r[0] == kind and (r[3] == 1) == first]
        out = [r for r in rows if r[4] >= 0]
        if rows:
            print(f"turns, {kind}, {'first' if first else 'later'}: {len(rows)}, out {len(out)}, with a round {sum(r[5] > 0 for r in rows)}, rounds {sum(r[5] for r in rows)}, "
                  f"ended by {Counter(r[6] for r in rows).most_common(8)}")
