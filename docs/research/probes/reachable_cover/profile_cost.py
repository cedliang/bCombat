"""Serial cost analysis. Keep plain and nested timings separate."""
import argparse
from collections import Counter, defaultdict
from math import ceil, dist
from statistics import mean, median
from pathlib import Path
import json

from evidence import one, require
from measure import checked, write_table, paths_from


def validate(meta, data):
    scene = meta["params"][1]
    arms = meta["design"][3]
    deep = meta["design"][2]
    require(meta["jobs"] == 1 and (scene == "costTown") == (meta["world"] == "Altis"), "wrong cost workload")
    n, names, halt, shots, flags = one(data, "cost")[1:]
    require(n == len(arms)*12 and len(names) == 19 and [halt, shots, flags] == [False,0,deep], "panel sizes")
    require(one(data, "stop")[1:] == [True,False,n*2,0], "aborted or contaminated run")
    require(0 < one(data, "precision")[1] < 2, "wall clock")
    for stage in ("before", "after"):
        checks = [r for r in data if r[0] == stage]
        require([r[1] for r in checks] == list(range(4)), "audit subjects")
        for r in checks:
            require(r[4] <= 0.20 and r[5] < .25 and r[7] > 0 and r[9:14] == ["","ready",True,False,"knowledge"]
                    and r[16:] == [0,True,True,True,True], f"bad workload {r}")
            require(r[8] == "CROUCH" and r[6] == (scene != "costStay"), f"stance or exposure {r}")
            if scene == "costTown":
                require(r[15] > 0, "town walls")
            else:
                require(r[14] == {"costDense":16,"costWall":2,"costOpen":0,"costStay":2}[scene], "wall count")
    phases = [r for r in data if r[0] in ("batch","next")]
    require(len(phases) == n*2 and all(r[1:3] == [i,phases[0][2]+i] for i,r in enumerate(phases)), "frame gap")
    counts = Counter()
    for i in range(n):
        b, nxt = phases[2*i:2*i+2]
        require(b[0] == "batch" and nxt[0] == "next" and b[2] == b[7] and not b[8] and
                0 <= b[6] <= nxt[4]+.01 and b[3] < nxt[3] and nxt[4] > 0, f"batch clock {b} {nxt}")
        counts[b[4],b[5]] += 1
        part = [r for r in data if r[1] == 2*i]
        ops = one(part, "counts")[2]
        ms = one(part, "nested")[2]
        wins = one(part, "results")[2]
        require(len(ops) == len(ms) == len(names) and min(ms) >= 0 and min(ops) >= 0, "counters")
        require(len(wins) == 4 and all(w[4:7] == [False,"knowledge",False] and
                w[1] in ("ready","dominated") for w in wins), f"uncontrolled workload {wins}")
        if deep:
            require(ops[:2] == [4,4] and ops[2] == sum(w[1] == "ready" for w in wins), "incomplete workload")
            require(ops[10] == sum(w[3][0] for w in wins) and ops[11] == sum(w[3][1] for w in wins), "quotas")
            if b[4] in ("A","G","I","M","N","P","J"):
                require(ops[12] == 0, "unwanted planning")
            if b[4] in ("G","K","M","N","P","J"):
                require(ops[12] <= 4 and b[9][1] <= 12, "expanded too far")
        else:
            require(not any(ops+ms+b[9]), "unexpected deep counters")
    require(counts == Counter((arm,r) for arm in arms for r in range(12)), "missing or duplicate inputs")


def percentile(seq, p):
    return sorted(seq)[ceil(len(seq)*p/100)-1]


def sample(path):
    meta,data = checked(path)
    names = one(data,"cost")[2]
    ledger = json.loads((path.parent/"load.json").read_text())
    first, last = ledger[0],ledger[-1]
    busy = 100*(1-(last[4]-first[4])/max(1,last[3]-first[3]))
    slots = max(r[2] for r in ledger)
    require(slots == 1 and first[1] <= 2.5 and busy <= 16, f"busy host {slots}, {first[1]}, {busy:.2f}")
    rows = []
    mode = "deep" if meta["design"][2] else "plain"
    for b in (e for e in data if e[0] == "batch"):
        i = b[1]
        part = [r for r in data if r[1] == i]
        result = one(part, "results")[2]
        follow = one([r for r in data if r[1] == i+1],"next")
        row = dict(run=meta["run"],scene=meta["params"][1],rotation=meta["params"][3],mode=mode,
                   arm=b[4],rep=b[5],frame=b[2],load=first[1],busy=round(busy,3),slots=slots,
                   ms=b[6],interval=follow[4],sim=round(1000*(follow[3]-b[3]),3),
                   wins=" ".join(w[0] for w in result),options=sum(w[2] for w in result),
                   ready=sum(w[1]=="ready" for w in result),paths=sum(w[3][0] for w in result),
                   engagement=sum(w[3][1] for w in result),goals=json.dumps([w[7] for w in result]))
        row.update(zip(("old","extra","generationMs","objects","margin","confirmMargin"),b[9]))
        row.update(zip(names,one(part,"counts")[2]))
        row.update(zip([name+"Ms" for name in names],one(part,"nested")[2]))
        rows.append(row)
    return rows,meta


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("inputs", type=Path, nargs="+")
    args = parser.parse_args()
    args.out.mkdir(parents=True,exist_ok=False)
    results, errors, identities, seen = [],[],set(),set()
    for path in paths_from(args.inputs):
        try:
            rows,meta = sample(path)
            key = (rows[0]["scene"],rows[0]["rotation"],rows[0]["mode"])
            require(key not in seen, "duplicate input")
            seen.add(key)
            results.extend(rows)
            identities.add((meta["fixture"],meta["build"]["mod_sha256"],meta["mission_source"],meta["image_id"],
                            tuple(meta["design"][3])))
        except Exception as exc:
            errors.append(dict(path=str(path), reason=str(exc)))
    write_table(args.out/"failures.csv",errors)
    require(not errors and len(identities) == 1, f"{len(errors)} failed, {len(identities)} identities")
    write_table(args.out/"batches.csv",results)
    groups = defaultdict(list)
    process = defaultdict(list)
    for row in results:
        groups[row["scene"],row["mode"],row["arm"]].append(row)
    per_run, summary = [],[]
    for (scene,mode,arm),g in sorted(groups.items()):
        for rid in sorted({row["run"] for row in g}):
            records = [row for row in g if row["run"] == rid]
            values = [r["ms"] for r in records]
            intervals = [r["interval"] for r in records]
            avg = mean(values)
            process[scene,mode,arm].append(avg)
            per_run.append(dict(scene=scene,mode=mode,arm=arm,run=rid,n=len(records),mean=avg,
                median=median(values),p95=percentile(values,95),peak=max(values),p95interval=percentile(intervals,95)))
        times = process[scene,mode,arm]
        work = [row["ms"] for row in g]
        intervals = [row["interval"] for row in g]
        row = dict(scene=scene,mode=mode,arm=arm,n=len(times),msPerActor=round(median(times)/4,3),
            meanBatch=round(median(times),3),least=round(min(times),3),most=round(max(times),3),
            p50=round(median(work),2),p95=round(percentile(work,95),2),peak=round(max(work),2),
            p95interval=round(percentile(intervals,95),2),slow=sum(i>=40 for i in intervals))
        print(*row.values())
        for name in ("ready","options","paths","engagement",*list(g[0])[list(g[0]).index("old"):]):
            row[name] = round(mean(rec[name] for rec in g)/4,4)
        summary.append(row)
    write_table(args.out/"missions.csv",per_run)
    write_table(args.out/"summary.csv",summary)


if __name__ == "__main__":
    main()
