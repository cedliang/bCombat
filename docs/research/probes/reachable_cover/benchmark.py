"""Focused stock A/A and both A/B directions, with an extra research PBO on just the local side."""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from types import SimpleNamespace
from unittest.mock import patch
from functools import partial

from design import GAME, HARNESS, ROOT
from launch import check_sources, digest, harness, start_read_only
from overlay import once, selector

FOCUS = ",".join(["advance_normal_damage", "attack_red_damage", "choice_close_pass", "choice_loose_pass",
    "live_choice_100m", "screened_sustained", "runner_20m_pass", "sheltered_burst", "ordered_move_into_shelter_pass",
    "ordered_move_past_shelter_pass", "bench_smoke_cover/open", "bench_smoke_cover/screened", "bench_smoke_cover/empty",
    "bench_smoke_cover/protected", "bench_smoke_cover/replace", "bench_smoke_cover/live_move"])
CONFIG = r"""
class CfgPatches {
    class RC_Experiment {
        requiredVersion = 2.22;
        requiredAddons[] = {"bcombat","CBA_Extended_EventHandlers"};
        units[] = {};
        weapons[] = {};
    };
};
class Extended_PostInit_EventHandlers {
    class RC_Experiment {
        init = "call compile preprocessFileLineNumbers '\rc_experiment\experiment.sqf'";
    };
};
"""


def local_copy(base, out, arm):
    additions = out/"research"
    additions.mkdir()
    (additions/"config.cpp").write_text(CONFIG)
    body = once(selector(False),b'getVariable ["RC_arm","A"]',f'getVariable ["RC_arm","{arm}"]'.encode())
    marker = "RC loaded " + arm + " " + sha256(body).hexdigest()
    (additions/"experiment.sqf").write_bytes(b"RC_detail = false;\n" + body + (
        '\nif (!isNil "RC_evaluateObject" && { !isNil "RC_dry" }) then { diag_log "' + marker + '" };\n').encode())
    mod = shutil.copytree(base.mod_dir, out/"experiment")
    harness.pack_pbo(additions,mod/"addons/rc_experiment.pbo",prefix="rc_experiment")
    return mod, marker


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out",type=Path)
    parser.add_argument("--arm",choices=["G","K"],default="G")
    parser.add_argument("--order",choices=["aa","forward","reverse","both","all"],default="all")
    parser.add_argument("--scenario",default=FOCUS)
    parser.add_argument("--repeat",type=int,default=4)
    parser.add_argument("-j", "--jobs",type=int,default=12)
    args = parser.parse_args()
    args.out = args.out.resolve()
    args.out.mkdir(parents=True,exist_ok=False)
    inputs = check_sources()
    checkout = harness.ab_checkout()
    with tempfile.TemporaryDirectory(prefix="reachable-ab-") as tmp:
        base = harness._prepare_ab_build("release",GAME,Path(tmp),checkout,no_build=False)
        mod,marker = local_copy(base,args.out,args.arm)
    local = harness.artifacts.tree_digest(mod)
    note = dict(game=GAME,harness=HARNESS,checkout=checkout,source=digest(inputs),original=base.revision,
                local=local,marker=marker,command=sys.argv)
    (args.out/"identity.json").write_text(json.dumps(note,indent=2)+"\n")
    proxy = SimpleNamespace(**vars(subprocess))
    proxy.Popen = partial(start_read_only, volume=harness.DEFAULT_VOLUME)
    directions = {"aa":(GAME,GAME),"forward":(GAME,"."),"reverse":(".",GAME)}
    selected = {"all":list(directions),"both":["forward","reverse"]}.get(args.order,[args.order])
    failures = []
    for way in selected:
        left,right = directions[way]
        if inputs != check_sources() or harness.ab_checkout()!=checkout or harness.artifacts.tree_digest(mod)!=local:
            raise ValueError("Research fixture changed")
        with patch.object(harness,"subprocess",proxy), patch.object(harness,"HEMTT_BUILD_DIR",mod), \
             patch.object(harness,"TEST_OUT_DIR",args.out):
            ab = args.out/"ab"
            before = set(ab.glob("ab1-*"))
            options = ["ab","--base",left,"--head",right,"--repeat",str(args.repeat),"-j",str(args.jobs)]
            if args.scenario != "all":
                options.extend(["--scenario",args.scenario])
            rc = harness.main([*options,"--no-build"])
            folder, = set(ab.glob("ab1-*"))-before
        print("Review",way,folder,flush=True)
        subprocess.run([sys.executable,"-B",str(ROOT/"tools/analyze_benchmarks.py"),str(folder),
                        "--report",str(args.out/(way+".md")),"--json",str(args.out/(way+".json"))],check=True)
        meta = json.loads((folder/"manifest.json").read_text())["metadata"]
        digests = meta["builds"]
        if digests["base"]["pbo_sha256"] != digests["head"]["pbo_sha256"]:
            raise ValueError("Release PBO mismatch")
        for side,ref in (("base",left),("head",right)):
            if ref == "." and digests[side]["mod_sha256"]!=local:
                raise ValueError("Local mod mismatch")
            if ref != "." and digests[side]["revision"] != GAME:
                raise ValueError("Release revision mismatch")
            logs = list(folder.glob(side+"-s*.log"))
            if len(logs)!=len(meta["worker_pbos"]) or any(log.read_text().count(marker) != int(ref==".") for log in logs):
                raise ValueError(f"Missing, repeated or unexpected overlay in {side}")
        if rc:
            failures.append(folder.name)
    if failures:
        raise SystemExit(f"Inspect failures {failures}")


if __name__ == "__main__":
    main()
