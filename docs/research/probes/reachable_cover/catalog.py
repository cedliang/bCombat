"""Verify complete raw directories, source identities and the per-server record. Never edit the evidence."""
import argparse
from collections import Counter
from functools import lru_cache
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess

from design import ROOT, GAME, HARNESS
from evidence import require
from launch import digest, harness
from measure import checked, write_table


@lru_cache(maxsize=None)
def from_git(revision):
    """Independent of the fixture copy in the observation directory."""
    require(re.fullmatch("[0-9a-f]{40}",revision), "expected full fixture revision")
    path = Path("docs/research/probes/reachable_cover")
    names = subprocess.check_output(["git","ls-tree","--name-only",revision+":"+str(path)],cwd=ROOT,text=True)
    sources = {n:subprocess.check_output(["git","show",revision+":"+str(path/n)],cwd=ROOT)
               for n in names.splitlines() if n.endswith((".py",".sqf"))}
    require("launch.py" in sources, "missing fixture revision")
    return digest(sources)


def audit(batch, source):
    plan = json.loads((batch/"plan.json").read_text())
    index = json.loads((batch/"index.json").read_text())
    load = json.loads((batch/"load.json").read_text())
    names = {r[0] for r in index}
    require(len(names)==len(plan)==len(index) and names=={f.name for f in batch.glob("*.rpt")}, "incomplete index")
    require([r["run"] for r in plan]==[f"{plan[0]['batch']}-{i+1}" for i in range(len(plan))], "duplicate plan")
    ids = {r["run"] for r in plan}
    config = harness.SERVER_CFG_PATH.read_bytes()
    if plan[0]["world"] == "Altis":
        config = config.replace(b"bcombat_test.VR", b"bcombat_test.Altis")
    first,last = load[0],load[-1]
    busy = 100*(1-(last[4]-first[4])/max(1,last[3]-first[3]))
    slots = max(x[2] for x in load)
    for name, checksum, error in index:
        meta,data = checked(batch/name)
        run = meta["run"]
        require(run in ids and not error and meta["jobs"]==len(index), "missing result")
        ids.remove(run)
        checkout,build = meta["checkout"],meta["build"]
        require(not checkout["dirty"] and from_git(checkout["revision"]) == meta["fixture"], "wrong fixture bytes")
        require(build["revision"]==GAME and meta["harness"]==HARNESS and meta["mission_source"]==source and
                meta["cfg"]==sha256(config).hexdigest(), "harness source or configuration drift")
        _,case,window,r,_ = meta["params"]
        if case.startswith("cost") or case=="townBurst":
            require(meta["jobs"]==1 and slots==1 and first[1]<=2.5 and busy<=16,
                    f"timing exclusion {run} slots={slots} load={first[1]} busy={busy:.2f}%")
        yield dict(series=batch.parent.name,scene=case,world=meta["world"],detail=int(meta["design"][2]),
                   hops=int(meta["design"][1]),rotation=r,run=run,window=window,records=len(data),jobs=len(plan),
                   initialLoad=first[1],busy=round(busy,3),slots=slots,elapsed=meta["seconds"],
                   path=str(Path(batch.parent.name)/batch.name/name),digest=checksum,
                   fixture=checkout["revision"],inputs=meta["fixture"],overlay=meta["overlays"],
                   mission=meta["mission"],image=meta["image_id"],source=source,
                   mod=build["mod_sha256"],pbo=build["pbo_sha256"])
    require(not ids,"missing server")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out",type=Path)
    parser.add_argument("series",nargs="+",type=Path)
    args = parser.parse_args()
    source = harness.artifacts.tree_digest(harness.MISSION_SRC_DIR)
    rows = []
    for directory in args.series:
        batches = sorted(p for p in directory.iterdir() if p.is_dir())
        require(batches,f"empty input {directory}")
        for batch in batches:
            rows.extend(audit(batch,source))
    require(len(set(r["run"] for r in rows))==len(rows),"repeated run ID")
    require(len({(r["image"],r["mod"],r["pbo"]) for r in rows})==1,"mixed build or image")
    write_table(args.out, rows)
    print("Missions by series", dict(Counter(r["series"] for r in rows)))
    print("Missions and records",len(rows),sum(r["records"] for r in rows))
    for k in ("image","source","mod","pbo"):
        print(k,rows[0][k])


if __name__ == "__main__":
    main()
