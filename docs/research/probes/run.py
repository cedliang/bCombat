"""One isolated VR mission, or an unmodified focused suite / A/A via the release harness."""
import argparse
from contextlib import nullcontext
from functools import partial
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import uuid
from types import SimpleNamespace
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[2] / "tools"))
import run_tests as harness
from records import expected_engine, read

BASE = "527e4d9"


def start_read_only(argv, *, volume, **kwargs):
    """Keep admission, deadlines, cleanup and verdicts in the harness. Only adjust our container."""
    if argv[:2] != ["docker", "run"]:
        raise RuntimeError(f"Unexpected launch {argv[:2]}")
    args = list(argv)
    index = args.index(f"{volume}:/arma3/server")
    args[index] += ":ro"
    args[2:2] = ["--pull=never", "--network=none"]
    return subprocess.Popen(args, **kwargs)


def probe(args):
    topic = HERE / args.topic
    source = topic / "probe.sqf"
    if not source.is_file():
        raise ValueError(f"Missing probe {source}")
    params = [args.mode, args.case, args.window, args.cycles, args.hc]
    files = {p.name: p.read_bytes() for p in topic.glob("*.sqf")}
    files["initServer.sqf"] = (HERE / "server.sqf").read_bytes()
    files["params.sqf"] = json.dumps(params).encode()
    # Drop the test-only settings override and XEH snapshot in all arms.
    desc = (harness.MISSION_SRC_DIR / "description.ext").read_bytes()
    files["description.ext"] = desc.split(b"class Extended_InitPost_EventHandlers")[0]
    files["cba_settings.sqf"] = b""
    if args.topic == "events" and args.case in ("relocated", "effectNaturalRelocated"):
        # Change just the virtual HC slot at mission start. Keep every AI site fixed.
        sqm = (harness.MISSION_SRC_DIR / "mission.sqm").read_bytes()
        anchor = b"position[]={1000,5,1000};"
        assert sqm.count(anchor) == 1
        files["mission.sqm"] = sqm.replace(anchor, b"position[]={7050,5,5200};")
    if args.topic == "unstuck" and args.case.split("_")[-1] == "trace":
        from unstuck.instrument import trace
        files["trace.sqf"] = trace()
    if args.topic == "formation_audit":
        from unstuck.instrument import trace
        files["trace.sqf"] = trace()
        files["travel.sqf"] = (HERE / "formation" / "probe.sqf").read_bytes()
        files["sense.sqf"] = (HERE / "formation" / "sense.sqf").read_bytes()
    native = args.mode == "native"
    launch = harness.CONTAINER_LAUNCH_SCRIPT
    if native:
        mods = 'MODS="workshop/450814997;mods/@bcombat"'
        assert launch.count(mods) == 1
        launch = launch.replace(mods, 'MODS=""')
    run_id = uuid.uuid4().hex[:8]
    log = args.log or harness.TEST_OUT_DIR / "research" / f"{args.topic}-{run_id}.rpt"
    log.parent.mkdir(parents=True, exist_ok=True)
    if log.exists():
        raise FileExistsError(log)
    digest = hashlib.sha256()
    for name, blob in sorted(files.items()):
        digest.update(name.encode() + b"\0" + blob)
    meta = dict(topic=args.topic, params=params, overlays=digest.hexdigest(),
                expected_engine=expected_engine(), volume=args.volume, image=args.image,
                baseline=harness._git("rev-parse", BASE), checkout=harness._git("rev-parse", "HEAD"))
    print(f"Log {log}\n{meta}", flush=True)
    with tempfile.TemporaryDirectory(prefix="bcombat-research-") as temp:
        root = Path(temp)
        mod = root / "empty"
        if native:
            mod.mkdir()
        else:
            mod = harness._prepare_ab_build("release", BASE, root, no_build=False).mod_dir
        pbo = root / "probe.VR.pbo"
        harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
        spec = harness.ShardSpec(1, ["test_probe"], args.hc, 0)
        with patch.object(harness, "CONTAINER_LAUNCH_SCRIPT", launch):
            result, = harness.dispatch(args, run_id, [(spec, pbo, None, mod)])
    log.write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
    report = harness.merge_reports([result], expected_tests=spec.tests)
    ok = report.is_success() and report.passed == spec.tests and not report.skipped
    print(f"{result.elapsed:.2f}s, boot {result.boot_seconds}, {len(report.script_errors)} RPT errors")
    if ok:
        read(log)  # Keep the raw log if the mounted build differs from the expected one.
    else:
        print(report)
        print("".join(result.captured_lines[-12:]))
    return int(not ok)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("topic", help="subdirectory with probe.sqf, or 'suite' or 'aa'")
    parser.add_argument("--mode", choices=["native", "excluded", "noReveal", "normal", "detail"], default="normal")
    parser.add_argument("--case", default="pilot")
    parser.add_argument("--window", type=float, default=12)
    parser.add_argument("--cycles", type=int, default=1)
    parser.add_argument("--hc", action="store_true")
    parser.add_argument("--volume", default=harness.DEFAULT_VOLUME, help="existing named game volume, mounted read-only")
    parser.add_argument("--log", type=Path)
    parser.add_argument("--ledger", type=Path, help="save serial worker timing and host observations as JSONL")
    parser.add_argument("--timeout", type=int, default=180)
    parser.add_argument("-k", help="filter for suite or aa")
    parser.add_argument("--scenario", help="scenario for aa")
    args = parser.parse_args()
    if not all(re.fullmatch(r"[a-zA-Z0-9_]+", s) for s in [args.topic, args.case]):
        parser.error("invalid topic or case")
    if not (0 < args.window <= 600 and 1 <= args.cycles <= 50 and 0 < args.timeout <= 3600):
        parser.error("invalid window, cycles or timeout")
    if not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9_.-]+", args.volume):
        parser.error("expected a named Docker volume")
    args.image = harness.DEFAULT_IMAGE
    args.jobs = "1"
    args.verbose = False
    if harness._git("diff", "--name-only", BASE, "--", "addons", "tools", ":!**/AGENTS.md") or \
            harness._git("ls-files", "--others", "--exclude-standard", "addons", "tools"):
        parser.error("runtime or harness drift from release")
    harness.check_docker_available()
    if not harness.docker_volume_exists(args.volume):
        parser.error("seeded volume missing")
    # Process-local only. Do not patch Python's subprocess module or any checkout files.
    proxy = SimpleNamespace(**vars(subprocess))
    proxy.Popen = partial(start_read_only, volume=args.volume)
    ledger = nullcontext()
    if args.ledger:
        from reliability.workers import record_workers
        if args.log and args.log.resolve() == args.ledger.resolve():
            parser.error("use separate ledger and log paths")
        ledger = record_workers(harness, args.ledger)
    with patch.object(harness, "subprocess", proxy), ledger:
        if args.topic in ("suite", "aa"):
            if not args.k:
                parser.error("supply -k for a focused check")
            options = ["-j", "1", "-k", args.k, "--timeout", str(args.timeout),
                       "--image", args.image, "--volume", args.volume]
            if args.topic == "aa":
                if not args.scenario:
                    parser.error("supply --scenario for aa")
                observer = nullcontext()
                if args.case in ("audit", "auditDefault"):
                    from reliability.audit import audit
                    observer = audit(harness, args.case == "auditDefault")
                elif args.case != "pilot":
                    parser.error("unknown aa case")
                with observer:
                    return harness.main(["ab", "--base", BASE, "--head", BASE, "--scenario", args.scenario,
                                         "--repeat", str(args.cycles), *options])
            if args.log:
                options.extend(["--save-log", str(args.log)])
            observer = nullcontext()
            if args.case == "leg" and not args.hc:
                from reliability.audit import leg
                observer = leg(harness)
            elif args.case != "pilot":
                parser.error("unknown suite case or incompatible HC")
            with observer:
                return harness.main(["run", "--no-build", *options, *(["--hc"] if args.hc else [])])
        return probe(args)


if __name__ == "__main__":
    sys.exit(main())
