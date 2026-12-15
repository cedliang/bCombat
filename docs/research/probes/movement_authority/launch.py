"""Run one fresh read-only VR mission per scene and arm. Keep historical pins intact."""
import argparse
from functools import partial
from hashlib import sha256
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
from evidence import BASE, BUILDS, HC_CASES, read
from records import expected_engine

# Scene-specific overlays keep the digest stable when unrelated panels change.
SCENES = {
    "inventory": (),
    "peers": ("common", "peer", "manual"),
    "remote": ("common", "peer", "repnode", "manual"),
    "orders": ("common",),
    "cost": ("common",),
    "twins": ("common",),
    "boundary": ("common",),
    "objectives": ("common",),
    "recheck": ("common",),
    "dispatch": ("common",),
    "alignment": ("common",),
    "forward": ("common",),
    "grace": ("common",),
    "unwrapped": ("common", "offer"),
    "masked": ("common", "fight"),
    "restore": ("common",),
    "lend": ("common",),
    "hidden": ("common", "fight"),
    "march": ("common", "fight"),
    "veiled": ("common", "fight"),
    "still": ("common", "fight"),
    "calibrate": ("common", "fight"),
    "prior": ("common", "fight"),
    "unwind": ("common", "fight"),
}


def overlays(params, *, formation_task):
    _, case, *_ = params
    case = {"forward": "recheck", "unwind": "hidden", "prior": "hidden", "march": "travel", "still": "travel"}.get(case, case)
    files = {f"{s}.sqf": (HERE / f"{s}.sqf").read_bytes() for s in (case, *SCENES[params[1]])}
    if formation_task:
        # Only for reproducing the first series. 2.22 emits an engine message on every read.
        for name, actor in (("common.sqf", b"_u"), ("manual.sqf", b"_u"), ("twins.sqf", b"_x")):
            if name not in files:
                continue
            if files[name].count(b'"unread"') != 1:
                raise ValueError("Unexpected formation task placeholder")
            files[name] = files[name].replace(b'"unread"', b"formationTask " + actor)
    if case in {"peers", "remote"}:
        files[case + ".sqf"] = (HERE / "transport.sqf").read_bytes() + b"\n" + files[case + ".sqf"]
        files["node.sqf"] = (HERE.parent / "events/node.sqf").read_bytes()
    if case in {"dispatch", "alignment"}:
        # Reuse the exact setup and disposable judge tested on walks and hops.
        source = (HERE / "recheck.sqf").read_bytes()
        boundary = b"private _lanes = [];"
        if source.count(boundary) != 1:
            raise ValueError("Unexpected judge preamble")
        preamble = source.split(boundary)[0]
        if case == "alignment":
            preamble = preamble.replace(b'call compile preprocessFileLineNumbers "branch.sqf";', b"")
        files[case + ".sqf"] = preamble + files[case + ".sqf"]
    if case in {"boundary", "masked", "objectives", "recheck", "dispatch"}:
        helper = "tools/test_harness/bcombat_test.VR/tests/cover_launch_helpers.sqf"
        files["branch.sqf"] = harness._git("show", BUILDS["guard"] + ":" + helper).encode()
    if params[1] == "forward":
        # Change only the disposable helper's target from across the stride to straight ahead.
        default = b'[[19, 8] select (_path in ["whole", "fallback"]), 0, 0]'
        if files["branch.sqf"].count(default) != 1:
            raise ValueError("Unexpected test submission helper")
        files["branch.sqf"] = files["branch.sqf"].replace(default, b"[0, 8, 0]")
    if params[4] and params[1] in HC_CASES:
        files["owned.sqf"] = files.pop(case + ".sqf")
        files["hc.sqf"] = (HERE / "hc.sqf").read_bytes()
        case = "hc"
    startup = (HERE.parent / "server.sqf").read_bytes()
    retired = b'"bcombat_allow_cqb_radar", '
    if startup.count(retired) != 1:
        raise ValueError("Unexpected bootstrap")
    files["initServer.sqf"] = startup.replace(retired, b"")
    files["params.sqf"] = json.dumps(params).encode()
    files["probe.sqf"] = (
        'if !(call BCR_clearStock) exitWith { false };\n'
        'call compile preprocessFileLineNumbers "' + case + '.sqf"\n'
    ).encode()
    files["cba_settings.sqf"] = b""
    desc = (harness.MISSION_SRC_DIR / "description.ext").read_bytes()
    files["description.ext"] = desc.split(b"class Extended_InitPost_EventHandlers")[0]
    return files


def run_one(path, case, arm, cycle, light, volume, owner_hc, formation_task):
    if path.exists():
        raise FileExistsError(path)
    native = arm == "native"
    hc = owner_hc or case in {"peers", "remote"}
    params = ["native" if native else "detail", case, int(light), cycle, hc]
    files = overlays(params, formation_task=formation_task)
    digest = sha256()
    for name, data in sorted(files.items()):
        digest.update(name.encode() + b"\0" + data)
    launch = harness.CONTAINER_LAUNCH_SCRIPT
    if native:
        mods = 'MODS="workshop/450814997;mods/@bcombat"'
        if launch.count(mods) != 1:
            raise ValueError("Unexpected mod list")
        launch = launch.replace(mods, 'MODS=""')
    run_id = uuid.uuid4().hex[:10]
    args = SimpleNamespace(image=harness.DEFAULT_IMAGE, volume=volume, jobs="1", verbose=False, timeout=200)
    meta = dict(topic="movement_authority", formation_task=formation_task, arm=arm, params=params, baseline=BUILDS[arm], harness=BASE,
                checkout=harness._git("rev-parse", "HEAD"), run=run_id, overlays=digest.hexdigest(),
                dirty=harness._git("status", "--porcelain", "--", str(HERE)),
                expected_engine=expected_engine(), volume=volume, image=args.image,
                load=Path("/proc/loadavg").read_text().strip())
    print(path, run_id, flush=True)
    proxy = SimpleNamespace(**vars(subprocess))
    proxy.Popen = partial(start_read_only, volume=volume)
    with tempfile.TemporaryDirectory(prefix="movement-") as tmp:
        root = Path(tmp)
        if native:
            mod = root / "empty"
            mod.mkdir()
        else:
            mod = harness._prepare_ab_build("pinned", BUILDS[arm], root, no_build=False).mod_dir
            meta["pbo"] = sha256((mod / "addons/bcombat_main.pbo").read_bytes()).hexdigest()
        pbo = root / "probe.VR.pbo"
        harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
        spec = harness.ShardSpec(1, ["test_probe"], hc, 0)
        with patch.object(harness, "subprocess", proxy), patch.object(harness, "CONTAINER_LAUNCH_SCRIPT", launch):
            result, = harness.dispatch(args, run_id, [(spec, pbo, None, mod)])
    meta.update(seconds=result.elapsed, boot=result.boot_seconds, timeout=result.report.timed_out)
    with path.open("x") as log:
        log.write(json.dumps(meta) + "\n" + "".join(result.captured_lines))
    report = harness.merge_reports([result], expected_tests=spec.tests)
    if not report.is_success() or report.passed != spec.tests or report.skipped:
        sys.exit(f"{path} failed. Inspect RPT. {report.script_errors[:3]} {report.failed[:3]}")
    _, rows = read(path)
    print(f"{len(rows)} rows, elapsed {result.elapsed:.2f}s", flush=True)


def sources():
    # One invocation may span several missions. Fail before packaging an edited fixture.
    paths = [Path(__file__), *sorted(HERE.glob("*.sqf"))]
    return {p.name: sha256(p.read_bytes()).digest() for p in paths}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("scenes", nargs="+", choices=SCENES)
    parser.add_argument("--arms", nargs="+", choices=BUILDS, default=["native"])
    parser.add_argument("--repeat", type=int, default=1)
    parser.add_argument("--start", type=int, default=1)
    parser.add_argument("--light", action="store_true")
    parser.add_argument("--formation-task", action="store_true",
                        help="Reproduce the original formationTask read and its repeated engine messages")
    parser.add_argument("--owner-hc", action="store_true", help="Create the panel and observe on a real HC")
    parser.add_argument("--volume", default=harness.DEFAULT_VOLUME)
    args = parser.parse_args()
    if args.owner_hc and not set(args.scenes) <= HC_CASES:
        parser.error("HC owner replay available for " + ", ".join(sorted(HC_CASES)))
    if "forward" in args.scenes and not all(i % 4 in (2,3) for i in range(args.start,args.start+args.repeat)):
        parser.error("Use --start 2 --repeat 2 for the forward 8 m challenge")
    if set(args.scenes) & {"recheck", "forward", "dispatch", "alignment"} and set(args.arms) != {"guard"}:
        parser.error("recheck, forward, dispatch and alignment use the guard only")
    if "lend" in args.scenes and set(args.arms) != {"native"}:
        parser.error("Use the native arm alone for lend")
    if args.light and not set(args.scenes) <= {"march", "still"}:
        parser.error("Light observation is available for march and still only")
    if "native" in args.arms and set(args.scenes) & {"march", "still", "boundary", "masked", "cost", "grace", "objectives", "unwrapped"}:
        parser.error("These tasks need a loaded addon. Select --arms base guard")
    if not (1 <= args.repeat <= 50 and 1 <= args.start <= 100):
        parser.error("Invalid batch size or starting index")
    if not args.volume.replace("_", "").replace("-", "").isalnum() or not args.volume[0].isalnum():
        parser.error("Expected a named Docker volume")
    fixed = ["addons", "tools", *(f"docs/research/probes/{name}" for name in ("run.py", "records.py", "server.sqf", "events/node.sqf"))]
    harness.check_docker_available()
    if not harness.docker_volume_exists(args.volume):
        parser.error("Missing seeded volume")
    args.directory.mkdir(parents=True, exist_ok=True)
    initial = sources()
    for cycle in range(args.start, args.start + args.repeat):
        for case in args.scenes:
            for arm in (args.arms if cycle % 2 else reversed(args.arms)):
                path = args.directory / f"{case}-{arm}-{cycle:02d}{'-light' if args.light else '-hc' if args.owner_hc else ''}.rpt"
                if harness._git("diff", "--name-only", BASE, "--", *fixed) or harness._git(
                        "ls-files", "--others", "--exclude-standard", "--", *fixed):
                    parser.error("Release runtime, harness or shared probe helper drift")
                if sources() != initial:
                    parser.error("Probe changed during batch. Use a fresh invocation")
                run_one(path, case, arm, cycle, args.light, args.volume, args.owner_hc, args.formation_task)


if __name__ == "__main__":
    main()
