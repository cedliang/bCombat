"""Small independent recount of earlier comparisons, without reading all prior missions."""
import csv
from hashlib import sha256
from pathlib import Path
from statistics import mean
import sys


def rows(root, name):
    path = root / name
    digest, = [s.split()[0] for s in (root/"SHA256SUMS").read_text().splitlines() if s.endswith("  "+name)]
    if sha256(path.read_bytes()).hexdigest() != digest:
        raise ValueError(path)
    with path.open() as f:
        return list(csv.DictReader(f))


def recount(root):
    old = rows(root, "results/current/subjects.csv")
    for panel in ("existing", "retained"):
        for name in ("active", "openeast", "openwest"):
            group = [r for r in old if r["panel"]==panel and r["name"]==name
                     and r["phase"]=="encounter" and r["light"]=="0"]
            print(panel, name, len(group), "mean seconds",
                  {k:round(mean(float(r[k]) for r in group), 2) for k in ("screen", "joint", "shoulders")})
    search = [r for r in rows(root,"results/current/search.csv") if r["panel"]=="pressure"
              and r["name"]=="active" and r["requested"]=="1"]
    print("Pressure matched searches", len(search), "with prior activity and no nominal stance",
          sum(r["stance"]=="" and r["near"]=="0" and int(r["prior"])>0 for r in search))
    subjects = rows(root/"handoff", "results/subjects.csv")
    window = {(r["run"],r["id"]):r for r in rows(root/"handoff", "results/windows.csv")
              if r["phase"] in ("compare", "away")}
    for panel in ("timeWall", "timeDuel", "ownerHidden", "ownerTurn"):
        group = [r for r in subjects if r["panel"]==panel and r["light"]=="0"
                 and r["arm"]=="stock" and (panel.startswith("time") or r["site"]=="lip")]
        print(panel, "ordinary", len(group),
              "precise and no fresh fix", sum(r["precise"]=="1" and r["fresh"]=="0" for r in group),
              "observer error over 15 m", sum(float(r["observerError"] or 0)>15 for r in group),
              "any link", sum(int(window[r["run"],r["id"]]["used"]) for r in group),
              "screened link", sum(int(window[r["run"],r["id"]]["fullUse"]) for r in group))


if __name__=="__main__":
    recount(Path(sys.argv[1]))
