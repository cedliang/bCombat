"""Collect the config subgraph and compare declared durations with live state metadata."""
import csv
import json
from pathlib import Path
import statistics
import subprocess
import sys

here = Path(__file__).resolve().parent
out = Path(".hemttout/test/body-a")
out.mkdir(parents=True, exist_ok=True)
command = "python3 docs/research/probes/body_floor/a/run.py"
header = "part|action|arm|stance|method|server fps|machine|valid|attempted|median s|min s|max s|build|replay command"
cells = []
graph = None
for fps in (30, 60):
    log = out / f"{fps}.rpt"
    if "--read" not in sys.argv:
        subprocess.run([sys.executable, here.parent / "launch.py", here / "probe.sqf", log, "--fps", str(fps)], check=True)
    lines = log.read_text().splitlines()
    rows = [json.loads(line.split("BODY_FLOOR ")[1]) for line in lines if "BODY_FLOOR [" in line]
    boot, = [x for x in rows if x[0] == "boot"]
    assert boot[1][2:4] == [222, 154089] and boot[2:6] == [True, False, fps, False]
    census, = [r for r in rows if r[0] == "catalog"]
    nodes = {r[1]: r[2:] for r in rows if r[0] == "node"}
    links = sorted(r[1:] for r in rows if r[0] == "link")
    assert len(nodes) == census[2]
    if graph is None:
        graph = (nodes, links)
    assert graph == (nodes, links)
    with (out / "states.tsv").open("w") as f:
        print("state","speed","looped","actions",sep="\t",file=f)
        for name, values in sorted(nodes.items()):
            print(name,*values,sep="\t",file=f)
    with (out / "links.tsv").open("w") as f:
        print("source","field","target",sep="\t",file=f)
        for row in links:
            print(*row,sep="\t",file=f)
    elapsed, = [r for r in rows if r[0] == "elapsed"]
    good = tiny = missing = mismatch = 0
    for name,(speed,*_) in sorted(nodes.items()):
        obs = [r for r in rows if r[:2] == ["sample", name]]
        assert sorted(r[2] for r in obs) == list(range(16))
        vals = [r[4][2] for r in obs if r[3] and len(r[4]) == 9]
        predicted = 1/speed if speed > 0 else -speed
        missing += len(obs) - len(vals)
        tiny += sum(v < 1e-6 for v in vals)
        mismatch += sum(abs(v-predicted) > .0001 for v in vals)
        good += len(vals)
        stats = [statistics.median(vals),min(vals),max(vals)] if vals else [""]*3
        cells.append(["A","state duration field","floor",name[4:8],name,fps,"server",
                      len(vals),len(obs),*stats,"plain 2.22.154089",command])
    print(fps, "achieved",round(elapsed[1]/elapsed[2],2), "catalog",census[1:], "links",len(links),
          "reads",good,"tiny",tiny,"missing",missing,"mismatches",mismatch)
with (out / "cells.tsv").open("w") as f:
    csv.writer(f, delimiter="\t", lineterminator="\n").writerows([header.split("|"),*cells])
