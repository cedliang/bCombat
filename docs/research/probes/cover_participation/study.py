"""Build e98f9f6 and run disposable VR missions, with the normal harness and no registry edits."""
import argparse
from functools import partial
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from types import SimpleNamespace
from unittest.mock import patch
import uuid

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
sys.path.insert(0, str(HERE.parent / "reachable_cover"))
from launch import digest, harness, monitor, start_read_only
from records import expected_engine
from panels import PANELS, PROBES, schedule
import pose_design
import offset_design
import fine_design
import decision_design

BASE = "e98f9f6af9529748967afd24addce7d7419d985a"


def check_sources():
    shared = ["addons", ".hemtt", "tools", *("docs/research/probes/"+n for n in
              ("records.py","run.py","server.sqf","reachable_cover"))]
    if harness._git("diff","--name-only",BASE,"--",*shared) or harness._git(
            "ls-files","--others","--exclude-standard","--",*shared):
        raise ValueError("Runtime or harness drift from e98f9f6")


def overlays(panel, light):
    startup = (HERE.parent/"server.sqf").read_bytes()
    desc = (harness.MISSION_SRC_DIR/"description.ext").read_bytes()
    obsolete = b'"bcombat_allow_cqb_radar", '
    if startup.count(obsolete) != 1:
        raise ValueError("changed research bootstrap")
    files = {"initServer.sqf": startup.replace(obsolete,b""),
            "description.ext": desc.split(b"class Extended_InitPost_EventHandlers")[0],
            "cba_settings.sqf": b"", "probe.sqf": (HERE/"probe.sqf").read_bytes(),
            "scene.sqf": (HERE/("survey.sqf" if panel=="survey" else "scene.sqf")).read_bytes()}
    if panel in pose_design.PANELS:
        files["scene.sqf"] = (HERE/"pose.sqf").read_bytes()
    elif panel!="survey":
        files["observer.sqf"] = (HERE/"observer.sqf").read_bytes()
        files["lateral.sqf"] = (HERE/"lateral.sqf").read_bytes()
        files["opportunities.sqf"] = (HERE/"opportunities.sqf").read_bytes()
        if panel in offset_design.CASES:
            changes = [[t, stage] for t, stage in offset_design.agenda(panel)]
            files["lateral.sqf"] = (b"CP_agenda = " + json.dumps(changes).encode() +
                                    b";\n" + (HERE/"offset.sqf").read_bytes())
        if panel in fine_design.CASES:
            changes = [[t, stage] for t, stage in fine_design.agenda(panel)]
            files["lateral.sqf"] = (b"CP_agenda = " + json.dumps(changes).encode() +
                                    b";\n" + (HERE/"fine.sqf").read_bytes())
        if panel in fine_design.READ:
            files["lateral.sqf"] += (HERE/"opening.sqf").read_bytes()
        if panel in decision_design.CASES:
            decision_design.install(files,panel)
        files["compare.sqf"] = b""
        if panel in PROBES:
            from shortlist import render
            files["compare.sqf"] = render()
    return files


def save(path, record):
    path.write_text(json.dumps(record,indent=2)+"\n")


def main():
    from checks import read
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("out",type=Path)
    p.add_argument("panel",choices=PANELS)
    p.add_argument("--start",type=int,default=1)
    p.add_argument("--repeat",type=int,default=1)
    p.add_argument("--light",action="store_true")
    p.add_argument("-j","--jobs",type=int,default=1)
    args = p.parse_args()
    if not (1 <= args.start <= args.start+args.repeat-1 <= 100 and 1<=args.jobs<=8):
        p.error("Positive repetitions through 100 and 1–8 workers")
    args.image, args.volume = harness.DEFAULT_IMAGE, harness.DEFAULT_VOLUME
    args.timeout, args.verbose = 240, False
    check_sources()
    harness.check_docker_available()
    if not harness.docker_volume_exists(args.volume):
        p.error("Missing seeded game")
    img = subprocess.check_output(["docker","image","inspect",args.image,"--format","{{.Id}}"],text=True).strip()
    files = overlays(args.panel,args.light)
    checkout = harness.ab_checkout()
    token = uuid.uuid4().hex[:12]
    path = args.out/f"{args.panel}-{'light' if args.light else 'trace'}-{token}"
    path.mkdir(parents=True,exist_ok=False)
    print(path,flush=True)
    src = path/"inputs"
    src.mkdir()
    for name,data in files.items():
        (src/name).write_bytes(data)
    proxy = SimpleNamespace(**vars(subprocess))
    proxy.Popen = partial(start_read_only,volume=args.volume)
    with tempfile.TemporaryDirectory(prefix="participation-") as tmp:
        work = Path(tmp)
        build = harness._prepare_ab_build("fixed", BASE, work, checkout, no_build=False)
        identity = build.provenance()
        common = dict(topic="cover_participation",harness=BASE,checkout=checkout,build=identity,
                      image=args.image,image_id=img,volume=args.volume,expected_engine=expected_engine(),
                      cfg=harness.artifacts.file_digest(harness.SERVER_CFG_PATH),
                      source=harness.artifacts.tree_digest(harness.MISSION_SRC_DIR),
                      fixture=digest(files),command=sys.argv,python=sys.version.split()[0],jobs=args.jobs)
        tasks, plan = [], []
        for i in range(args.start,args.start+args.repeat):
            params = ["detail",args.panel,PANELS[args.panel],i,False,args.light,schedule(args.panel,i)]
            mission = {**files,"params.sqf":json.dumps(params).encode()}
            pbo = work/f"{i}.pbo"
            harness.pack_pbo(harness.MISSION_SRC_DIR,pbo,overrides=mission)
            tasks.append((harness.ShardSpec(i,["test_probe"],False,0),pbo,None,build.mod_dir))
            plan.append(dict(common,run=f"{token}-{i}",params=params,overlays=digest(mission),
                             mission=harness.artifacts.file_digest(pbo)))
        check_sources()
        if harness.ab_checkout()!=checkout or overlays(args.panel,args.light)!=files:
            raise ValueError("changed during preparation")
        save(path/"plan.json",plan)
        index = []
        with patch.object(harness,"subprocess",proxy), monitor() as load:
            for offset in range(0,len(tasks),args.jobs):
                results = harness.dispatch(args,f"{token}-{offset}",tasks[offset:offset+args.jobs])
                for planned,r in zip(plan[offset:offset+args.jobs],results,strict=True):
                    meta = dict(planned,elapsed=r.elapsed,boot=r.boot_seconds,timeout=r.report.timed_out,
                                worker=r.container_name)
                    rpt = path/(meta["run"]+".rpt")
                    rpt.write_text(json.dumps(meta)+"\n"+"".join(r.captured_lines))
                    error = ""
                    try:
                        _,rows = read(rpt,check_index=False)
                        print(meta["run"],len(rows),"records",flush=True)
                    except Exception as exc:
                        error = str(exc)[:400]
                        print(meta["run"],type(exc).__name__,error,flush=True)
                    index.append([rpt.name,harness.artifacts.file_digest(rpt),error])
                save(path/"index.json",index)
                if any(s[2] for s in index):
                    break
        save(path/"load.json",load)
        if build.provenance()!=identity or len(index)!=len(tasks) or any(s[2] for s in index):
            raise SystemExit("Incomplete or invalid batch, records retained")


if __name__=="__main__":
    main()
