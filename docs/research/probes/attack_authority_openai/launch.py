"""Isolated overrides only. Based on the departures and native research launchers."""

import argparse
from functools import partial
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from types import SimpleNamespace
from unittest.mock import patch
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from observe import observed
from run import harness as h, start_read_only

BASE = "ceb886e9e97ce8be49ad704b229d7687ddd8e11e"
PBO = "8fd7c1d42aa46dc74c8117f7fb223bb758ee6215247c795cb234f6be9d53fa94"


def digest(files):
    d = hashlib.sha256()
    for name, data in sorted(files.items()):
        d.update(name.encode() + b"\0" + data)
    return d.hexdigest()


def inputs():
    shared = [
        "addons",
        ".hemtt",
        "tools",
        "docs/research/probes/run.py",
        "docs/research/probes/server.sqf",
    ]
    if h._git("diff", "--name-only", BASE, "--", *shared) or h._git(
        "ls-files", "--others", "--exclude-standard", "--", *shared
    ):
        raise ValueError("Unexpected runtime or harness changes")
    settings = (HERE.parent / "server.sqf").read_bytes().replace(b'"bcombat_allow_cqb_radar", ', b"")
    desc = (h.MISSION_SRC_DIR / "description.ext").read_bytes()
    return {
        "initServer.sqf": settings,
        "description.ext": desc.split(b"class Extended_InitPost_EventHandlers")[0],
        "cba_settings.sqf": b"",
        **observed(),
        **{p.name: p.read_bytes() for p in HERE.glob("*.sqf")},
    }


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("out", type=Path)
    p.add_argument("mode", choices=["detail", "native", "excluded"])
    p.add_argument("window", type=int)
    p.add_argument("--frozen", type=Path, help="Archived run directory with inputs and plan.json")
    p.add_argument("cases", nargs="+")
    p.add_argument("--repeat", type=int, default=1)
    p.add_argument("-j", dest="jobs", type=int, default=1)
    args = p.parse_args()
    args.image, args.volume = h.DEFAULT_IMAGE, h.DEFAULT_VOLUME
    args.timeout, args.verbose = args.window * 3 + 100, False
    h.check_docker_available()
    image = subprocess.check_output(
        ["docker", "image", "inspect", args.image, "--format", "{{.Id}}"], text=True
    ).strip()
    files = inputs()
    if args.frozen:
        prior = json.loads((args.frozen / "plan.json").read_text())
        files = {p.name: p.read_bytes() for p in (args.frozen / "inputs").iterdir()}
        if digest(files) != prior[0]["fixture"] or any(
            [args.mode, case, args.window] not in [r["params"][:3] for r in prior] for case in args.cases
        ):
            p.error("Check frozen inputs, mode, case and duration")
    if args.jobs < 1 or args.repeat < 1:
        p.error("A positive number of jobs and repeats is required")
    token = uuid.uuid4().hex[:10]
    folder = args.out / token
    (folder / "inputs").mkdir(parents=True, exist_ok=False)
    print(folder, flush=True)
    for name, data in files.items():
        (folder / "inputs" / name).write_bytes(data)
    proxy = SimpleNamespace(**vars(subprocess))
    proxy.Popen = partial(start_read_only, volume=args.volume)
    launch = h.CONTAINER_LAUNCH_SCRIPT
    checkout = h.ab_checkout()
    with tempfile.TemporaryDirectory(dir=folder) as tmp:
        work = Path(tmp).resolve()
        if args.mode == "native":
            mods = 'MODS="workshop/450814997;mods/@bcombat"'
            assert launch.count(mods) == 1
            launch = launch.replace(mods, 'MODS=""')
            mount = work / "empty"
            mount.mkdir()
            build = None
        else:
            fixed = h._prepare_ab_build("fixed", BASE, work, checkout, no_build=False)
            mount, build = fixed.mod_dir, fixed.provenance()
            assert h.artifacts.file_digest(mount / "addons/bcombat_main.pbo") == PBO
        common = dict(
            checkout=checkout,
            build=build,
            image=args.image,
            image_id=image,
            volume=args.volume,
            cfg=h.artifacts.file_digest(h.SERVER_CFG_PATH),
            source=h.artifacts.tree_digest(h.MISSION_SRC_DIR),
            command=sys.argv,
            fixture=digest(files),
        )
        tasks, plan = [], []
        for i in range(args.repeat):
            n = i % len(args.cases)
            for case in args.cases[n:] + args.cases[:n]:
                k = len(tasks) + 1
                params = [args.mode, case, args.window, i + 1, False]
                mission = {**files, "params.sqf": json.dumps(params).encode()}
                pbo = work / f"{k}.pbo"
                h.pack_pbo(h.MISSION_SRC_DIR, pbo, overrides=mission)
                tasks.append((h.ShardSpec(k, ["test_probe"], False, 0), pbo, None, mount))
                plan.append(
                    dict(
                        common,
                        run=f"{token}-{k}",
                        params=params,
                        overlays=digest(mission),
                        mission=h.artifacts.file_digest(pbo),
                    )
                )
        (folder / "plan.json").write_text(json.dumps(plan, indent=2))
        with patch.object(h, "subprocess", proxy), patch.object(h, "CONTAINER_LAUNCH_SCRIPT", launch):
            bad = 0
            for start in range(0, len(tasks), args.jobs):
                results = h.dispatch(args, f"aa-{token}-{start}", tasks[start : start + args.jobs])
                for spec, r in zip(plan[start : start + args.jobs], results, strict=True):
                    meta = dict(
                        spec,
                        elapsed=r.elapsed,
                        boot=r.boot_seconds,
                        timeout=r.report.timed_out,
                        worker=r.container_name,
                    )
                    path = folder / (meta["run"] + ".rpt")
                    path.write_text(json.dumps(meta) + "\n" + "".join(r.captured_lines))
                    v = r.report
                    ok = v.is_success() and v.passed == ["test_probe"] and not v.skipped
                    print(
                        path.stem,
                        spec["params"],
                        ok,
                        len(r.captured_lines),
                        v.script_errors[:1],
                        flush=True,
                    )
                    bad += not ok
        return bool(bad)


if __name__ == "__main__":
    sys.exit(main())
