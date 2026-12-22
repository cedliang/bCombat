"""Summarise the [WALK] lines of probe_squad: every walk to cover in the fight. walks.py DIR..."""
import glob
import json
import re
import sys
from collections import Counter, defaultdict
from statistics import median

for folder in sys.argv[1:]:
    groups = defaultdict(list)
    for path in glob.glob(folder + "/*.rpt"):
        case = re.sub(r"-\d+\.rpt$", "", path.rsplit("/", 1)[-1])
        for line in re.findall(r"\[WALK\] (.*)", open(path).read()):
            row = dict(json.loads(line))
            groups[case, row["arm"]].append(row)
            groups["all", row["arm"]].append(row)
    print(folder)
    for (case, arm), rows in sorted(groups.items()):
        made = [r["took"] for r in rows if r["end"] != "abandoned"] or [-1]
        late = sum(r["took"] >= 8 for r in rows)
        out = sum(r["why"] == "timed out" for r in rows)
        why = Counter(r["why"] for r in rows if r["end"] == "abandoned" and r["why"] != "timed out")
        print(f"  {case:16} {arm:6} walks {len(rows):4}  made it {len(made) / max(len(rows), 1):4.0%}  timed out {out:3} ({out / max(len(rows), 1):4.0%})  "
              f"8 s or more {late / max(len(rows), 1):4.0%}  arrival median {median(made):5.2f} s  other {dict(why.most_common(4))}")
