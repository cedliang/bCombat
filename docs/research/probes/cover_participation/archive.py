"""Offline inventory and replay. Compare to known Git sources, never run saved mission inputs."""
import argparse
from collections import defaultdict
from hashlib import sha256
import io
import json
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile

from checks import require
from readout import write
from study import BASE, ROOT, check_sources, harness

HERE = Path(__file__).resolve().parent
WALL = "89aa8c72f7baeff5d46fe009a8f1081d9cfdb4d6"
APPROACH = "ecc205d764622bb052cf373ddcd9cc9a457524c0"
SELECT = "6f6d8bc680a220fa07988b34bb5f09553148bd09"
POSTURE = "3ef1c6efef6741d95dfc5bb16f6d0f9614a0bfb8"
ORDERS = "2829c65f1819b41427082e072d251fdd8a73a49b"
RISK = "49c0280106151d12c0cbfbdb47f3c2ea4fc3c2cd"
# A trailing * identifies the lighter observer. Count independent rotations, not lanes.
SERIES = {
    "exchanges": (RISK, {"pressure":12, "pressureOff":12, "pressure*":4, "pressureOff*":4}),
    "adjustment": (RISK, {"step":12, "still":12, "step*":4, "still*":4}),
    "wall": (WALL, {"station":12, "cold":8, "station*":8}),
    "approach": (APPROACH, {"arrival":12, "precision":12}),
    "challenge": (SELECT, {"walk":8, "duel":8, "loose":8, "redirect":8, "arrival*":8}),
    "selection": (SELECT, {"select":12, "natural":12, "posture":12, "negative":8, "cost":8,
                           "natural*":8, "select*":8, "posture*":8}),
    "pose": (POSTURE, {"reverse":8, "after":8, "cycles":4, "restricted":4, "action":4, "move":4}),
    "participation": (POSTURE, {"lateral":12, "interrupt":8, "quiet":8, "vertical":8, "lateral*":4}),
    "settling": (ORDERS, {"settle":8, "stay":8, "existing":8, "retained":8}),
    "groups": (ORDERS, {"formation":8, "depart":8, "alignment":8, "settle*":4, "stay*":4}),
}

# The pins are constants in this source. No path, module or program supplied by the archive is executed.
REGENERATE = """
import json, sys
sys.path.insert(0, "docs/research/probes/cover_participation")
from study import digest, overlays, schedule, PANELS
out = []
for label, n in json.load(sys.stdin).items():
    panel, light = label.rstrip("*"), label.endswith("*")
    files = overlays(panel, light)
    for i in range(1,n+1):
        params = ["detail",panel,PANELS[panel],i,False,light,schedule(panel,i)]
        out.append([label,i,params,digest(files),digest({**files,"params.sqf":json.dumps(params).encode()})])
print(json.dumps(out))
"""


def regenerate(pin, counts):
    raw = subprocess.check_output(["git","archive",pin,"--","addons","tools",".hemtt",
                                   "docs/research/probes"], cwd=ROOT)
    with tempfile.TemporaryDirectory() as work, tarfile.open(fileobj=io.BytesIO(raw)) as arc:
        arc.extractall(work,filter="data")
        data = subprocess.check_output([sys.executable,"-I","-B","-c",REGENERATE],
                                       cwd=work,input=json.dumps(counts),text=True)
    return {(k,i):v for k,i,*v in json.loads(data)}


def batches(source, folder, pilot_errors=None):
    for batch in sorted((source/folder).iterdir()):
        plan = json.loads((batch/"plan.json").read_text())
        index = json.loads((batch/"index.json").read_text())
        samples = json.loads((batch/"load.json").read_text())
        require(len(index)==len(plan)==len(list(batch.glob("*.rpt"))) and samples, f"incomplete {batch}")
        for item, (filename,checksum,error) in zip(plan,index,strict=True):
            require(filename==item["run"]+".rpt" and Path(filename).name==filename, "RPT name")
            log = batch/filename
            with log.open() as stream:
                meta = json.loads(stream.readline())
            known = (pilot_errors or {}).get(filename,"") if folder=="pilots" else ""
            require(error==known and checksum==sha256(log.read_bytes()).hexdigest(),f"index {log}")
            require(all(meta.get(k)==v for k,v in item.items()),"plan changed")
            _,panel,seconds,i,_,light,*rest = item["params"]
            lanes = rest[0] if rest else []
            total = samples[-1][3]-samples[0][3]
            idle = samples[-1][4]-samples[0][4]
            yield item, dict(busy=1-idle/total if total>0 else None,series=folder,run=item["run"],panel=panel,light=int(light),rotation=i,
                             seconds=seconds,lanes=len(lanes),source=item["checkout"]["revision"],
                             dirty=int(item["checkout"]["dirty"]),fixture=item["fixture"],
                             path=log.relative_to(source).as_posix(),digest=checksum,
                             elapsed=meta["elapsed"],boot=meta["boot"],jobs=item["jobs"],
                             first=samples[0][0],last=samples[-1][0],peakLoad=max(s[1] for s in samples),
                             peakWorkers=max(s[2] for s in samples))


def inventory(source, out, series=SERIES, pilot_errors=None):
    check_sources()
    cfg = harness.artifacts.file_digest(harness.SERVER_CFG_PATH)
    src = harness.artifacts.tree_digest(harness.MISSION_SRC_DIR)
    expected = defaultdict(dict)
    for pin, counts in series.values():
        expected[pin].update(counts)
    by_pin = {pin:regenerate(pin,counts) for pin,counts in expected.items()}
    cover, identities = [],set()
    for folder,(pin,counts) in series.items():
        wanted = {(k,i) for k,n in counts.items() for i in range(1,n+1)}
        for item,row in batches(source,folder):
            pair = row["panel"]+"*"*row["light"],row["rotation"]
            require(pair in wanted, f"unexpected {folder} {pair}")
            wanted.remove(pair)
            require(row["source"]==pin and not row["dirty"],"fixture revision")
            require([item[k] for k in ("params","fixture","overlays")]==by_pin[pin][pair],
                    f"changed design {row['run']}")
            game = item["build"]
            require(item["cfg"]==cfg and item["source"]==src and game["revision"]==BASE,"harness drift")
            identities.add((game["mod_sha256"],game["pbo_sha256"],item["image_id"],item["expected_engine"]))
            cover.append(row)
        require(not wanted, f"missing {folder} {wanted}")
    require(len(identities)==1 and len({row["run"] for row in cover})==len(cover),"mixed builds or duplicate")
    mod,pbo,image,engine = identities.pop()
    require(pbo=="11c2aa2e07a97ce0d05c8f4e567b1acaf8f60a658caefb018ac568f403e35ec1","unexpected PBO")
    print(len(cover),"current missions, reproduced overlays and assignments.",engine,mod,pbo,image,flush=True)
    write(out,"catalog",cover)
    pilots = [r for _,r in batches(source,"pilots",pilot_errors)]
    if pilot_errors:
        for r in pilots:
            r["excludedError"] = pilot_errors.get(Path(r["path"]).name,"")
    write(out,"pilots",pilots)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("archive",type=Path)
    p.add_argument("out",type=Path)
    args = p.parse_args()
    src, out = args.archive.resolve(), args.out.resolve()
    out.mkdir(parents=True,exist_ok=False)
    inventory(src,out)

    def replay(program,*args):
        subprocess.run([sys.executable,"-B",HERE/program,*args],check=True,cwd=ROOT)

    replay("historical.py",src/"v126",out/"v126")
    replay("pose_read.py",out/"neutral",src/"pose")
    replay("readout.py",out/"current",*(src/name for name in SERIES if name!="pose"))
    replay("contrasts.py",out)
    replay("timeline.py",src,out)


if __name__=="__main__":
    main()
