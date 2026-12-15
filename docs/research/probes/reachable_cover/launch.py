"""Pack opt-in missions against the pinned release, run fresh servers and keep raw evidence."""
import argparse
from contextlib import contextmanager
from datetime import datetime, timezone
from functools import partial
from hashlib import sha256
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import threading
from types import SimpleNamespace
from unittest.mock import patch
import uuid

from design import ARMS, STREET, CONFIRM, BURST, GROUP, SMOKE, LOTS, REFERENCE, COST, GAME, HARNESS, HERE, PANELS, SHARED, assignments, sign
from overlay import once, selector

sys.path.insert(0, str(HERE.parent))
from run import harness, start_read_only
from harness_scheduler import cpu_ticks
from records import expected_engine
from evidence import read


def digest(items):
    h = sha256()
    for name, data in sorted(items.items()):
        h.update(name.encode() + b"\0" + data)
    return h.hexdigest()


def overlays(params, design):
    historical = HERE.parent / "cover_freeze"
    startup = (HERE.parent / "server.sqf").read_bytes()
    desc = (harness.MISSION_SRC_DIR / "description.ext").read_bytes()
    # Reuse the exact unmodified continuous stimulus, without the unrelated interventions.
    original = (historical / "probe.sqf").read_text()
    stream = original.split("private _readStream = {")[1].split("private _w = ", 1)[1].split("\n    };", 1)[0]
    files = {
        "initServer.sqf": once(startup, b'"bcombat_allow_cqb_radar", ', b""),
        "params.sqf": json.dumps(params).encode(),
        "description.ext": desc.split(b"class Extended_InitPost_EventHandlers")[0],
        "cba_settings.sqf": b"",
        "design.sqf": json.dumps(design).encode(),
        "selector.sqf": selector(design[2]),
        "probe.sqf": (HERE / "probe.sqf").read_bytes(),
        "observe.sqf": (HERE / "observe.sqf").read_bytes(),
        "scene.sqf": (HERE / ("survey.sqf" if params[1] == "survey" else "course.sqf")).read_bytes(),
        "sites.sqf": (historical / "sites.sqf").read_bytes(),
        "sweep.sqf": (historical / "sweep.sqf").read_bytes(),
        "stream.sqf": ("private _w = " + stream).encode(),
    }
    if params[1] == "models":
        files["scene.sqf"] = (HERE / "models.sqf").read_bytes()
    if params[1] in ("materials","bearings"):
        # Include steps outside the historic 1.5 m band on thick barriers.
        sweep = files["sweep.sqf"]
        sweep = once(sweep, b"<= 1.5 &&", b"<= 3.1 &&")
        sweep = once(sweep, b">= -1.5 }", b">= -3.1 }")
        files["sweep.sqf"] = sweep.replace(b"[-2,0,",b"[-3.2,0,").replace(b"[2,0,",b"[3.2,0,")
    if params[1] == "obstruction":
        files["blockers.sqf"] = (HERE / "blockers.sqf").read_bytes()
    if params[1] in STREET:
        bench = (harness.MISSION_SRC_DIR/"bench/bench_advance.sqf").read_text()
        orders = bench[bench.index('_wGrp setBehaviour'):bench.index('_wp setWaypointType "MOVE";')+len('_wp setWaypointType "MOVE";')]
        orders = once(orders, "_base vectorAdd [0, _goalDy, 0]", "_goal")
        files["scene.sqf"] = once((HERE/"street.sqf").read_text(),
            "// Stock mission setup is injected here by the launcher.", orders).encode()
        files["sites_town.sqf"] = (HERE/"sites_town.sqf").read_bytes()
        files["selector.sqf"] = once(selector(False),b'if !(_s get "incoming") exitWith { "A" };',
            b'if !(_s get "incoming") exitWith { "A" }; if (!isNil "_rcOverride") exitWith { _rcOverride };')
        if params[1] in CONFIRM:
            marker = b'    if (_why != "") then {\n        if (_rcBackup isEqualTo [])'
            log = (HERE/"confirmation.sqf").read_bytes()
            files["selector.sqf"] = once(files["selector.sqf"], marker,log + marker)
        marker = b"    private _rcResult = _this call RC_choose;"
        observer = once(files["observe.sqf"], marker,
            b'    private _rcReady = (_rcS get "search") == "ready";\n' + marker)
        marker = b'    RC_rows pushBack ["choose"'
        files["observe.sqf"] = once(observer, marker,(HERE/"shadow.sqf").read_bytes()+marker)
    if params[1] in BURST:
        files["scene.sqf"] = (HERE / "subjects.sqf").read_bytes()
        if params[1] in SMOKE:
            bench = (harness.MISSION_SRC_DIR/"bench/bench_smoke_cover.sqf").read_text()
            scripted = bench[bench.index('_x setSkill ["general",1]'):bench.index('_man selectThrowable "SmokeShell";')+len('_man selectThrowable "SmokeShell";')]
            scripted = scripted.replace('_x setSkill','_u setSkill').replace('private _man = _x;', 'private _man = _u;')
            files["scene.sqf"] = once(files["scene.sqf"],b"// Scripted smoke load from benchmark.",scripted.encode())
        files["sites_town.sqf"] = (HERE / "sites_town.sqf").read_bytes()
    if params[1] in REFERENCE:
        from reference import reference
        files["selector.sqf"] = reference()
        scene = (HERE/"cost.sqf").read_text().split('call compile preprocessFileLineNumbers "meter.sqf";')[0]
        scene = scene.replace('"cost', '"ref')
        files["scene.sqf"] = (scene + (HERE/"reference.sqf").read_text()).encode()
        files["sites_town.sqf"] = (HERE/"sites_town.sqf").read_bytes()
    if params[1] in COST:
        files["selector.sqf"] = selector(False, meters=design[2])
        files["scene.sqf"] = (HERE/"cost.sqf").read_bytes()
        for name in ("sites_town.sqf","meter.sqf"):
            files[name] = (HERE/name).read_bytes()
    return files


def check_sources():
    if harness._git("diff", "--name-only", HARNESS, "--", *SHARED) or harness._git(
            "ls-files", "--others", "--exclude-standard", "--", *SHARED):
        raise ValueError("Gameplay, harness or shared inputs differ from 8098148")
    if harness._git("diff", "--name-only", GAME, HARNESS, "--", "addons"):
        raise ValueError("Gameplay source drift")
    return {p.name: p.read_bytes() for p in HERE.iterdir() if p.suffix in (".sqf", ".py")}


def start(argv, *, world, volume, **kwargs):
    if world == "Altis":
        argv = list(argv)
        suffix = ":/arma3/server/mpmissions/bcombat_test.VR.pbo:ro"
        i, = [i for i, s in enumerate(argv) if s.endswith(suffix)]
        argv[i] = argv[i][:-len(suffix)] + suffix.replace(".VR.", ".Altis.")
    return start_read_only(argv, volume=volume, **kwargs)


@contextmanager
def monitor():
    samples = []
    done = threading.Event()
    folder = Path("/tmp") / f"bcombat-workers-{os.getuid()}"

    def record():
        while True:
            active = len(list(folder.glob("slot-*")))
            samples.append([datetime.now(timezone.utc).isoformat(), os.getloadavg()[0], active, *cpu_ticks()])
            if done.wait(2):
                break

    thread = threading.Thread(target=record, daemon=True)
    thread.start()
    try:
        yield samples
    finally:
        done.set()
        thread.join()
        samples.append([datetime.now(timezone.utc).isoformat(), os.getloadavg()[0], 0, *cpu_ticks()])


def batch(args, cycles):
    inputs = check_sources()
    checkout = harness.ab_checkout()
    rid = uuid.uuid4().hex[:12]
    folder = args.directory / f"{args.panel}-{args.world}-{cycles[0]:02d}-{rid}"
    folder.mkdir(parents=True, exist_ok=False)
    print(folder, flush=True)
    source = folder / "fixture"
    source.mkdir()
    for name, data in inputs.items():
        (source / name).write_bytes(data)
    proxy = SimpleNamespace(**vars(subprocess))
    proxy.Popen = partial(start, world=args.world, volume=args.volume)
    with tempfile.TemporaryDirectory(prefix="reachable-") as tmp:
        root = Path(tmp)
        cfg = root / "server.cfg"
        config = harness.SERVER_CFG_PATH.read_bytes()
        if args.world == "Altis":
            config = once(config, b"bcombat_test.VR", b"bcombat_test.Altis")
        cfg.write_bytes(config)
        build = harness._prepare_ab_build("release", GAME, root, checkout, no_build=False)
        identity = build.provenance()
        common = dict(topic="reachable_cover", harness=HARNESS, checkout=checkout, build=identity,
                      world=args.world, image=args.image, volume=args.volume, expected_engine=expected_engine(),
                      python=sys.version.split()[0], fixture=digest(inputs), cfg=sha256(config).hexdigest(),
                      mission_source=harness.artifacts.tree_digest(harness.MISSION_SRC_DIR),
                      command=sys.argv, batch=rid, jobs=len(cycles))
        common["image_id"] = subprocess.check_output(
            ["docker", "image", "inspect", args.image, "--format", "{{.Id}}"], text=True).strip()
        params_list, tasks = [], []
        for i, cycle in enumerate(cycles, start=1):
            duration = 40 if args.panel in GROUP else 20 if args.panel in SMOKE else 32 if args.panel=="townBurst" else 14
            if args.panel in STREET:
                duration = 60
            params = ["detail", args.panel, duration, cycle, False]
            design = [args.world, not args.no_hops, not args.light, assignments(args.panel, cycle, args.arms), sign(cycle)]
            files = overlays(params, design)
            pbo = root / f"mission-{i}.pbo"
            harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
            meta = dict(common, params=params, design=design, overlays=digest(files),
                        mission=harness.artifacts.file_digest(pbo), run=f"{rid}-{i}")
            params_list.append(meta)
            tasks.append((harness.ShardSpec(i, ["test_probe"], False, 0), pbo, None, build.mod_dir))
        if check_sources() != inputs or harness.ab_checkout() != checkout:
            raise ValueError("Changed during preparation")
        (folder / "plan.json").write_text(json.dumps(params_list, indent=2) + "\n")
        with patch.object(harness, "subprocess", proxy), monitor() as samples:
            results = harness.dispatch(args, rid, tasks, server_cfg=cfg)
        if build.provenance() != identity:
            raise ValueError("Mounted mod changed")
        (folder / "load.json").write_text(json.dumps(samples, indent=1) + "\n")
        bad = []
        index = []
        for meta, result in zip(params_list, results, strict=True):
            path = folder / f"{args.panel}-{meta['params'][3]:02d}.rpt"
            meta.update(seconds=result.elapsed, boot=result.boot_seconds, timeout=result.report.timed_out,
                        worker=result.container_name)
            with path.open("x") as rpt:
                rpt.write(json.dumps(meta) + "\n" + "".join(result.captured_lines))
            error = ""
            try:
                _, rows = read(path)
                print(path.name, len(rows), "records", flush=True)
            except Exception as exc:
                error = f"{type(exc).__name__}: {exc}"
                bad.append(path.name)
                print(path.name, error[:450], flush=True)
            index.append([path.name, harness.artifacts.file_digest(path), error])
        (folder / "index.json").write_text(json.dumps(index, indent=2) + "\n")
        if bad:
            raise SystemExit(f"Check {bad}. Logs preserved.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("panel", choices=PANELS)
    parser.add_argument("--world", choices=["VR", "Altis"], default="VR")
    parser.add_argument("--start", type=int, default=1)
    parser.add_argument("--repeat", type=int, default=1)
    parser.add_argument("-j", "--jobs", type=int, default=1)
    parser.add_argument("--arms", choices=ARMS, nargs="+", default=ARMS[:4])
    parser.add_argument("--no-hops", action="store_true")
    parser.add_argument("--light", action="store_true")
    args = parser.parse_args()
    if not (1 <= args.start <= args.start + args.repeat - 1 <= 100 and 1 <= args.jobs <= 12):
        parser.error("Choose positive rotations through 100 and 1–12 workers")
    if args.panel in LOTS and args.world != "VR":
        parser.error("Use VR for the outdoor wall formation panel")
    if args.panel in ("townBurst",*STREET) and args.panel not in LOTS and args.world != "Altis":
        parser.error("Use Altis for townBurst and street panels")
    if args.panel in REFERENCE and (args.panel == "refTown") != (args.world == "Altis"):
        parser.error("Use Altis for refTown, VR for other references")
    if args.panel in COST and (args.jobs != 1 or (args.panel == "costTown") != (args.world == "Altis")):
        parser.error("One serial worker. Use Altis only for costTown")
    if args.panel == "survey" and args.world != "Altis":
        parser.error("Survey needs Altis")
    args.timeout = 240
    args.image, args.volume, args.verbose = harness.DEFAULT_IMAGE, harness.DEFAULT_VOLUME, False
    harness.check_docker_available()
    if not harness.docker_volume_exists(args.volume):
        parser.error("Missing seeded volume")
    initial = check_sources()
    for first in range(args.start, args.start + args.repeat, args.jobs):
        if initial != check_sources():
            parser.error("Fixture changed between batches")
        batch(args, list(range(first, min(first + args.jobs, args.start + args.repeat))))


if __name__ == "__main__":
    main()
