"""Reads the [STRIDE] lines of stride.sqf from the folders of runs: python3 -I stride.py .hemttout/test/ab/<run> ..."""
import collections, json, pathlib, sys

ways = collections.defaultdict(list)
for folder in sys.argv[1:]:
    for log in pathlib.Path(folder).glob("*.log"):
        for line in log.open(errors="ignore"):
            if "[STRIDE] " in line:
                text = line.split("[STRIDE] ", 1)[1].strip()
                try:
                    row = json.loads(text)
                except json.JSONDecodeError:
                    continue
                ways[row[0]].append(row)
print("way, steps, share not moved 0.7 s after the stride showed, share over 4 s, seconds median / 90% / worst, off the mark median / 90%, walked on over 0.3 m under his STOP")
for way, rows in sorted(ways.items()):
    gone = [r[4] for r in rows if r[4] >= 0]
    home = [r for r in rows if r[1] == "arrived"]
    took, off = sorted(r[2] for r in home), sorted(r[5] for r in home)
    after = [r[6] for r in rows if r[6] >= 0 and r[7] == "STOP"]
    at = lambda values, share: values[min(len(values) - 1, int(share * len(values)))]
    print(f"{way:7} {len(rows):4} {sum(g < 0.1 for g in gone) / max(1, len(gone)):.2f} {sum(r[2] > 4 for r in rows) / len(rows):.2f}"
          f"  {at(took, .5):.2f} / {at(took, .9):.2f} / {took[-1]:.2f}  {at(off, .5):.2f} / {at(off, .9):.2f}  {sum(a > 0.3 for a in after)} of {len(after)}")
