"""Isolated opt-in departures missions on the pinned v1.27.1 executable."""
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
from run import harness, start_read_only
from records import verify_engine

BASE = "3eaebabf35f6451e9c6952ce1af2e0ab9770319b"
PBO = "25a651b3628ff93a8e9a84340a308f9836286425d7a158ffc052ea0b18edd42c"


def digest(items):
    h = hashlib.sha256()
    for name, data in sorted(items.items()):
        h.update(name.encode() + b"\0" + data)
    return h.hexdigest()


def inputs(no_cover=False):
    shared = ["addons", ".hemtt", "tools", *(f"docs/research/probes/{n}" for n in
              ("records.py", "run.py", "server.sqf"))]
    if harness._git("diff", "--name-only", BASE, "--", *shared) or harness._git(
            "ls-files", "--others", "--exclude-standard", "--", *shared):
        raise ValueError("Unexpected runtime or harness changes")
    settings = (HERE.parent/"server.sqf").read_bytes().replace(b'"bcombat_allow_cqb_radar", ', b"")
    desc = (harness.MISSION_SRC_DIR/"description.ext").read_bytes()
    files = {"initServer.sqf": settings, "description.ext": desc.split(b"class Extended_InitPost_EventHandlers")[0],
             "cba_settings.sqf": b"", **{p.name: p.read_bytes() for p in HERE.glob("*.sqf")}}

    if no_cover:
        probe = files["probe.sqf"]
        # Change one feature switch in the disposable mission only.
        files["probe.sqf"] = probe.replace(b'(["settings",', b'private _savedCover = bcombat_allow_cover; bcombat_allow_cover = false;\n(["settings",').replace(
            b'["end",_case', b'bcombat_allow_cover = _savedCover;\n["end",_case')
    return files


def validate(path):
    lines = path.read_text().splitlines()
    meta = json.loads(lines[0])
    v = harness.parse_rpt_log(lines)
    if meta["timeout"] or not v.is_success() or not v.suite_started or v.passed != ["test_probe"] or v.skipped:
        raise ValueError(f"verdict {v.failed} {v.script_errors[:2]}")
    verify_engine("\n".join(lines))
    header, = (s.split("[BCR CONFIG] ", 1)[1] for s in lines if "[BCR CONFIG] " in s)
    product, fsm, cba, version = header.split(" | ")
    if (json.loads(product)[:8] != ["Arma 3", "Arma3", 222, 154089, "Stable", True, "Linux", "x64"]
            or (fsm, cba, version.strip()) != (r"x\bcombat\addons\main\fsm\danger.fsm", "[3,20,0,261124]", "1.27.1")):
        raise ValueError(header)
    plan, = (x for x in json.loads((path.parent/"plan.json").read_text()) if x["run"] == meta["run"])
    files = {p.name:p.read_bytes() for p in (path.parent/"inputs").iterdir()}
    if digest(files) != meta["fixture"] or meta["build"]["pbo_sha256"] != PBO:
        raise ValueError("Wrong fixture or mounted game")
    files["params.sqf"] = json.dumps(meta["params"]).encode()
    if (any(meta.get(k) != x for k, x in plan.items()) or meta["pbo"] != PBO or meta["build"]["revision"] != BASE
            or digest(files) != meta["overlays"]):
        raise ValueError("Input mismatch")
    rows = [json.loads(s.split("[BCR] ", 1)[1]) for s in lines if "[BCR] " in s]
    if rows[0][:7] != ["setup", *meta["params"][:4], 2, False] or rows[1][0] != "roster":
        raise ValueError("Setup mismatch")
    if rows[-1] != ["end", meta["params"][1], meta["params"][3], len(rows) - 4]:
        raise ValueError("Invalid row count")
    return meta, rows[2:-1]


def save(path, data):
    path.write_text(json.dumps(data, indent=2) + "\n")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("out", type=Path)
    p.add_argument("cases", nargs="+", choices=("free", "route", "script"))
    p.add_argument("--no-cover", action="store_true")
    p.add_argument("--opening", action="store_true")
    p.add_argument("--repeat", type=int, default=1)
    p.add_argument("-j", "--jobs", type=int, default=1, choices=range(1, 6))
    args = p.parse_args()
    if args.repeat < 1 or len(set(args.cases))!=len(args.cases):
        p.error("Choose distinct duties and at least one repetition")
    args.image, args.volume = harness.DEFAULT_IMAGE, harness.DEFAULT_VOLUME
    args.timeout, args.verbose = 300, False
    harness.check_docker_available()
    if not harness.docker_volume_exists(args.volume):
        p.error("Missing seeded volume")
    image = subprocess.check_output(["docker", "image", "inspect", args.image, "--format", "{{.Id}}"], text=True).strip()
    files = inputs(args.no_cover)
    checkout = harness.ab_checkout()
    token = uuid.uuid4().hex[:12]
    folder = args.out/token
    (folder/"inputs").mkdir(parents=True, exist_ok=False)
    print(folder, flush=True)
    for name, data in files.items():
        (folder/"inputs"/name).write_bytes(data)
    proxy = SimpleNamespace(**vars(subprocess))
    proxy.Popen = partial(start_read_only, volume=args.volume)
    with tempfile.TemporaryDirectory(prefix="departures-") as tmp:
        work = Path(tmp)
        build = harness._prepare_ab_build("fixed", BASE, work, checkout, no_build=False)
        if hashlib.sha256((build.mod_dir/"addons/bcombat_main.pbo").read_bytes()).hexdigest() != PBO:
            raise ValueError("Wrong executable")
        common = dict(no_cover=args.no_cover, topic="cover_departures", checkout=checkout, build=build.provenance(), pbo=PBO,
                      image=args.image, image_id=image, volume=args.volume, cfg=harness.artifacts.file_digest(harness.SERVER_CFG_PATH),
                      source=harness.artifacts.tree_digest(harness.MISSION_SRC_DIR), command=sys.argv, fixture=digest(files))
        tasks, plan = [], []
        for i in range(args.repeat):
            for case in args.cases[i % len(args.cases):] + args.cases[:i % len(args.cases)]:
                k = len(tasks) + 1
                params = ["detail", case, 105, i+1, False, args.opening]
                mission = {**files, "params.sqf": json.dumps(params).encode()}
                pbo = work/f"{k}.pbo"
                harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=mission)
                tasks.append((harness.ShardSpec(k, ["test_probe"], False, 0), pbo, None, build.mod_dir))
                plan.append(dict(common, run=f"{token}-{k}", params=params, overlays=digest(mission),
                                 mission=harness.artifacts.file_digest(pbo)))
        if files != inputs(args.no_cover):
            raise ValueError("Inputs changed during preparation")
        save(folder/"plan.json", plan)
        index = []
        with patch.object(harness, "subprocess", proxy):
            for start in range(0, len(tasks), args.jobs):
                results = harness.dispatch(args, f"cd-{token}-{start}", tasks[start:start+args.jobs])
                for spec, r in zip(plan[start:start+args.jobs], results, strict=True):
                    meta = dict(spec, elapsed=r.elapsed, boot=r.boot_seconds, timeout=r.report.timed_out, worker=r.container_name)
                    path = folder/(meta["run"]+".rpt")
                    path.write_text(json.dumps(meta)+"\n"+"".join(r.captured_lines))
                    error = ""
                    try:
                        _, rows = validate(path)
                        print(meta["run"], meta["params"][1], len(rows), "rows", flush=True)
                    except Exception as exc:
                        error = repr(exc)[:500]
                        print(meta["run"], error, flush=True)
                    index.append([path.name, hashlib.sha256(path.read_bytes()).hexdigest(), error])
                save(folder/"index.json", index)
                if any(e for _, _, e in index):
                    raise SystemExit("Invalid mission, retained raw evidence")


if __name__ == "__main__":
    main()
