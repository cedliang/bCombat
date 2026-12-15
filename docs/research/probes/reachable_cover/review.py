"""Compact report cross-checks from verified CSVs. Directory names follow README.md."""
import argparse
from collections import Counter, defaultdict
from csv import DictReader
from pathlib import Path
from statistics import mean, median


def read(folder, table):
    with (folder / (table+".csv")).open(newline="") as f:
        return list(DictReader(f))


def sets(rows, *keys):
    result = defaultdict(list)
    for row in rows:
        result[tuple(row[k] for k in keys)].append(row)
    return sorted(result.items())


def counts(rows, keys):
    return {k:sum(int(r[k]) for r in rows if r[k]) for k in keys.split()}


def quant(rows, key):
    values = [float(r[key]) for r in rows if r[key]]
    return (round(median(values),3),len(values)) if values else None


def geometry(folder):
    lanes = read(folder,"lanes")
    sections = dict(course={"course"},angles={"concrete","stone"},
                    transfer={"materials","bearings"},blocked={"obstruction"})
    for title,cases in sections.items():
        rows = [r for r in lanes if r["panel"] in cases]
        for (arm,),g in sets(rows,"arm"):
            if arm.endswith("_repeat"):
                continue
            arrival = [r for r in g if r["arrived"]=="1"]
            print(title,arm,len(g),counts(g,"sustain final timeout moveLost touched crossed"),
                  "landing",counts(arrival,"landing"),len(arrival),"exposed",quant(g,"exposed"))
    if folder.name == "primary":
        for (arm,),g in sets(lanes,"arm"):
            print(arm,"first choice",counts(g,"generated priced retained floor discarded finalists corrected checked corner"),
                  "methods",dict(Counter(r["method"] for r in g)))
        by_pair = {(r["run"],r["pair"],r["arm"]):r for r in lanes}
        further = [r for r in lanes if r["arm"]=="B" and float(r["distance"])>12 and
                   float(by_pair[r["run"],r["pair"],"A"]["distance"])<=12]
        print("A short to B distant",len(further),counts(further,"sustain"))


def cost(folder):
    for (scene,),rows in sets([r for r in read(folder,"missions") if r["mode"]=="plain"],"scene"):
        control = {r["run"]:float(r["mean"]) for r in rows if r["arm"]=="A"}
        for (arm,),g in sets(rows,"arm"):
            extra = [float(r["mean"])-control[r["run"]] for r in g]
            print(scene,arm,"ms/4 delta vs A min, median, max",
                  *[round(stat(extra),3) for stat in (min,median,max)])


def burst(folder):
    units = read(folder,"subjects")
    for key,rows in sets(units,"kind","arm"):
        wins = [s for s in rows if s["reached"]=="1"]
        print(*key,len(rows),counts(rows,"sustain final body timeout reached claimEnd blockedHop"),
              "at report",counts(wins,"screenedAtReport"),"step",quant(rows,"step"),
              "delay to command",quant(rows,"issue"),"smoke releases",sum(bool(s["smokeRelease"]) for s in rows))
    if (folder/"pairs.csv").exists():
        for key,rows in sets(read(folder,"pairs"),"scene","arm"):
            print(*key,"pairs",len(rows),"inside 0.6 m",
                  {k:sum(float(r[k] or 100)<.6 for r in rows) for k in ("moving","hop","later")})
    for key,rows in sets(read(folder,"missions"),"panel","arm"):
        if key[0]=="townBurst":
            print(*key,"burst ms",quant(rows,"ms"),"next callback",quant(rows,"nextMs"))


def live(folder):
    decisions, tasks = read(folder,"decisions"),read(folder,"requests")
    for (scene,),rows in sets(decisions,"scene"):
        replay = [r for r in rows if r["changed"]!=""]
        fresh = [r for r in replay if r["search"]=="ready"]
        changes = [r for r in fresh if int(r["changed"])]
        print(scene,"new destinations / searches / comparisons",len(changes),len(fresh),len(replay),
              "in",len({r["run"] for r in changes}),"missions")
        checks = [r for r in rows if r["checked"]=="1"]
        if checks:
            print("local promotions",len(checks),dict(Counter((r.get("gateWhy",""),r["checkWhy"],r["changed"]) for r in checks)))
        for (arm,),g in sets([r for r in tasks if r["scene"]==scene and r["newChosen"]=="1"],"arm"):
            complete = [r for r in g if r["observed"]=="1"]
            print(scene,arm,"added",len(g),"controllers",counts(g,"reached timeout"),
                  "screened",counts(complete,"sustain"),"of",len(complete),dict(Counter(r["reason"] for r in g)))
    for key,rows in sets(read(folder,"pairs"),"scene","shadow","first","second"):
        print(*key,"second minus first",
              {k:round(mean(float(s[k]) for s in rows if s[k]),4)
               for k in ("exposure","gain","shots","arrived","dead") if any(r[k] for r in rows)})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tables",type=Path)
    args = parser.parse_args()
    for folder in sorted(args.tables.iterdir()):
        for marker,function in [("lanes",geometry),("batches",cost),("subjects",burst),("decisions",live)]:
            if (folder/(marker+".csv")).exists():
                print("\n",folder.name)
                function(folder)


if __name__=="__main__":
    main()
