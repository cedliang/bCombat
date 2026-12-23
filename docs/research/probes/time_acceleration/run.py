"""Run fresh clock comparison missions on the bCombat harness. See README.md for the study design."""
import argparse
import hashlib
import json
from pathlib import Path
import random
import re
import sys
import tempfile
import time
import uuid

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
sys.path.insert(0, str(ROOT / "tools"))
import run_tests as h


def replace(text, key, value):
    if text.count(key) != 1:
        raise ValueError(f"Expected one occurrence of {key}")
    return text.replace(key, value)


def overlay(speed, hc):
    src = h.INIT_SERVER_PATH.read_text()
    src = replace(src, 'private _tests = [', 'private _tests = [\n\t["test_timers","timers.sqf"],')
    hook = f'[{speed},{json.dumps(hc)}] call compile preprocessFileLineNumbers "clock.sqf";'
    src = replace(src, 'private _hcConnected =', hook + '\n\tprivate _hcConnected =')
    src = replace(src, 'call compile preprocessFileLineNumbers _testPath;',
                  '''call BCR_begin;
        if (BCR_clockReady) then { call compile preprocessFileLineNumbers _testPath }
        else { ["clock probe setup"] call BCT_fail };
        call BCR_end;''')
    src = replace(src, '} forEach _tests;', '} forEach _tests;\n    call BCR_finish;')
    return {"initServer.sqf": src.encode(),
            "clock.sqf": (HERE / "clock.sqf").read_bytes(),
            "timers.sqf": (HERE / "timers.sqf").read_bytes()}


def config(fps):
    return h.SERVER_CFG_PATH.read_bytes() + (f"\nidleFPSLimit = {fps};\n".encode() if fps else b"")


def steer_control(speed, variant):
    """Change one cap in a disposable copy of the steering function, before the long turn."""
    source = (ROOT / "addons/main/lib/hop.sqf").read_text()
    begin = source.index("bcombat_fnc_hop_steer = {")
    body = source[begin:source.index("\n};", begin) + 3]
    scale = speed if variant == "scaled" else 1
    body = replace(body, "min diag_deltaTime", f"min (diag_deltaTime * {scale})")
    return f'{body}\ndiag_log "[PACE] steer multiplier {scale}";\n'.encode()


def timeline():
    """Label the stock ambush phases inside the disposable mission only."""
    path = "bench/bench_steady_travel.sqf"
    src = (h.MISSION_SRC_DIR / path).read_text()
    for key, phase in [('private _savedLog = bcombat_owner_log_size;', 'setup'),
                       ('_rec set ["contact", time];', 'contact'),
                       ('{ deleteVehicle _x } forEach _foes', 'withdraw'),
                       ('_x set ["done", true];', 'done')]:
        marker = f'diag_log format ["[PHASE] {phase} %1", [time, diag_tickTime, diag_frameNo]]; '
        src = replace(src, key, marker + key)
    return path, src.encode()


def inputs(mode, cases, turn_input, trace=False):
    """Build just the overrides so the reader can independently verify the injected bytes."""
    rate, cap = mode.rstrip("h").split("x")
    speed = json.loads(rate)
    hc = mode.endswith("h")
    names = list(dict.fromkeys(case.split("/")[0] for case in cases))
    selected = [case.split("/") for case in cases if "/" in case]
    files = overlay(speed, hc)
    if trace:
        path, data = timeline()
        files[path] = data
    if turn_input:
        files["clock.sqf"] += steer_control(speed, turn_input)
    if "test_retry" in names:
        files["retry.sqf"] = (HERE / "retry.sqf").read_bytes()
        files["initServer.sqf"] = replace(
            files["initServer.sqf"], b"private _tests = [",
            b'private _tests = [\n\t["test_retry","retry.sqf"],')
    files["test_manifest.sqf"] = h.render_test_manifest(names)
    files["bench_manifest.sqf"] = json.dumps(selected).encode()
    return config(0 if hc else int(cap)), files


def launch_script(caps, usage, trace=False):
    script = h.CONTAINER_LAUNCH_SCRIPT
    if caps:
        # Only the server in the connected branch. The HC itself keeps the stock command line.
        if script.count("-limitFPS=1000") != 2:
            raise ValueError("recheck server launch arguments")
        script = script.replace("-limitFPS=1000", f"-limitFPS={next(iter(caps))}", 1)
    if usage:
        # Uptime in seconds, cumulative CPU in microseconds, anonymous memory in bytes.
        sampler = r"""
(
    while [ -r /sys/fs/cgroup/cpu.stat ]; do
        read -r up rest < /proc/uptime
        read -r key usec < /sys/fs/cgroup/cpu.stat
        read -r name bytes < /sys/fs/cgroup/memory.stat
        if [[ $key == usage_usec && $name == anon ]]; then
            echo "[USAGE] $up $usec $bytes"
        fi
        sleep 1
    done
) &
"""
        if trace:
            sampler = replace(sampler, "sleep 1", "sleep 0.25")
        marker = "mkdir -p /tmp/arma3_profiles"
        script = replace(script, marker, marker + sampler)
    return script


def record(folder, label, res, names, scenarios):
    (folder / (label + ".rpt")).write_text("".join(res.captured_lines))
    report = h.merge_reports([res], expected_tests=names)
    problems = h.bench_row_problems(h.parse_bench_rows(res.captured_lines), scenarios)
    ok = report.is_success() and not problems and not report.skipped
    row = dict(label=label, wall=res.elapsed, boot=res.boot_seconds, ok=ok, failed=report.failed,
               errors=report.script_errors, problems=problems, timeout=report.timed_out)
    with (folder / "runs.jsonl").open("a") as out:
        print(json.dumps(row), file=out)
    print(label, round(res.elapsed, 2), ok, problems[:2])
    for line in res.captured_lines:
        if "[PACE]" in line:
            print(line.rstrip())
    return ok


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("modes", help="comma-separated speed x idle fps, 0 for stock, h suffix for idle HC")
    parser.add_argument("cases", nargs="+", help="test_name or bench_name/scenario")
    parser.add_argument("--repeat", type=int, default=1)
    parser.add_argument("--seed", type=int, default=105)
    parser.add_argument("--timeout", type=int, default=350)
    parser.add_argument("--usage", action="store_true", help="sample the container's cgroup v2 counters")
    parser.add_argument("--timeline", action="store_true", help="mark ambush phases and sample cgroup every 250 ms")
    parser.add_argument("--turn-input", choices=["real", "scaled"], help="isolated steering diagnostic")
    args = parser.parse_args()
    if args.timeline:
        if args.cases != ["bench_steady_travel/travel_ambush"]:
            parser.error("timeline requires the squad ambush alone")
        args.usage = True
    args.image, args.volume, args.verbose = h.DEFAULT_IMAGE, h.DEFAULT_VOLUME, False
    names = list(dict.fromkeys(x.split("/")[0] for x in args.cases))
    known_tests = set(h.parse_registered_tests()) | {"test_timers", "test_retry"}
    if not set(names) <= known_tests | set(h.parse_registered_bench()):
        parser.error("unknown case")
    benches = h.load_bench_scenarios([x for x in names if x.startswith("bench_")])
    scenarios = [s for s in benches if s.key in args.cases]
    allowed = known_tests | {s.key for s in scenarios}
    if len(set(args.cases)) != len(args.cases) or not set(args.cases) <= allowed:
        parser.error("unknown or duplicate case")
    modes = args.modes.split(",")
    if args.turn_input and args.cases != ["bench_hop/long_turn"]:
        parser.error("use the diagnostic only with bench_hop/long_turn")
    if not all(re.fullmatch(r"(?:[124]|1\.5)x(0|10|15|30|45|50|60|90|120|240|1000)h?", m) for m in modes):
        parser.error("bad clock mode")
    if len(modes) != len(set(modes)) or args.repeat < 1:
        parser.error("choose unique modes and a positive repeat count")
    caps = {int(m.split("x")[1][:-1]) for m in modes if m.endswith("h")}
    if len(caps) > 1 or 0 in caps:
        parser.error("choose one positive HC server cap per batch")
    h.check_docker_available()
    if not h.docker_volume_exists(args.volume):
        raise RuntimeError("missing test volume")
    args.out.mkdir(parents=True, exist_ok=False)
    uid = uuid.uuid4().hex[:10]
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        mod = h.snapshot_build(tmp, True)
        metadata = dict(id=uid, build=h.artifacts.file_digest(mod / "addons/bcombat_main.pbo"),
                        fixture=h.artifacts.tree_digest(h.MISSION_SRC_DIR), revision=h._git("rev-parse", "HEAD"),
                        modes=modes, cases=args.cases, repeat=args.repeat, seed=args.seed, usage=args.usage,
                        turn_input=args.turn_input, timeline=args.timeline)
        print(metadata, flush=True)
        tasks = []
        for mode in modes:
            config_bytes, files = inputs(mode, args.cases, args.turn_input, args.timeline)
            cfg = tmp / (mode + ".cfg")
            cfg.write_bytes(config_bytes)
            pbo = tmp / (mode + ".VR.pbo")
            h.pack_pbo(h.MISSION_SRC_DIR, pbo, overrides=files)
            metadata[mode] = dict(cfg=h.artifacts.file_digest(cfg), pbo=h.artifacts.file_digest(pbo),
                                  overlay=hashlib.sha256(b"".join(files.values())).hexdigest())
            for rep in range(args.repeat):
                spec = h.ShardSpec(len(tasks) + 1, names, mode.endswith("h"), 0)
                tasks.append((spec, pbo, f"{mode}-{rep+1}", mod))
        random.Random(args.seed).shuffle(tasks)
        (args.out / "inputs.json").write_text(json.dumps(metadata, indent=2))

        # Select a read-only config per worker. Leave admission, launch and cleanup with the harness.
        run = h._run_single_shard

        def worker(spec, **kw):
            mode = kw["label"].split("-")[0]
            kw["server_cfg"] = tmp / (mode + ".cfg")
            return run(spec, **kw)

        script = h.CONTAINER_LAUNCH_SCRIPT
        h.CONTAINER_LAUNCH_SCRIPT = launch_script(caps, args.usage, args.timeline)
        h._run_single_shard = worker
        start = time.monotonic()
        try:
            results = h.dispatch(args, uid, tasks)
        finally:
            h._run_single_shard = run
            h.CONTAINER_LAUNCH_SCRIPT = script
        failed = sum(not record(args.out, label, res, names, scenarios)
                     for (_, _, label, _), res in zip(tasks, results, strict=True))
        print("Elapsed", time.monotonic() - start, "failed", failed)
        return int(failed > 0)


if __name__ == "__main__":
    sys.exit(main())
