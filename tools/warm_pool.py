"""Opt-in, same-process SQF iteration. Cold tests never use this module's workers."""
from __future__ import annotations

import hashlib
import json
import re
import shutil
import subprocess
import time
import uuid
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

if __package__:
    from .harness_scheduler import Admission, exclusive, host_capacity
else:
    from harness_scheduler import Admission, exclusive, host_capacity

ROOT = Path(__file__).resolve().parents[1]
POOL = ROOT / ".hemttout/test/pool"
SOURCE = ROOT / "addons/main"
LABEL = "bcombat.pool=" + hashlib.sha256(str(ROOT).encode()).hexdigest()[:16]
POLL = re.compile(r"\[BCT_POLL\] (\d+) (\d+)")


def docker(*args):
    result = subprocess.run(["docker", *args], stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            text=True, errors="replace")
    if result.returncode:
        raise RuntimeError(result.stdout.strip())
    return result.stdout.strip()


def workers():
    return sorted(docker("ps", "--filter", "label=" + LABEL, "--format", "{{.Names}}").splitlines())


def stop(name):
    if name in workers():
        docker("rm", "-fv", name)


def signature(args, mission):
    digest = hashlib.sha256()
    for item in (args.volume, docker("image", "inspect", "-f", "{{.Id}}", args.image)):
        digest.update(item.encode())
    for directory in (SOURCE, mission):
        for f in sorted(directory.rglob("*")):
            if f.is_file() and not (directory == SOURCE and f.suffix == ".sqf"):
                digest.update(f.relative_to(directory).as_posix().encode())
                digest.update(f.read_bytes())
    digest.update(Path(__file__).read_bytes())
    digest.update((mission.parent / "server.cfg").read_bytes())
    return digest.hexdigest()


def stage(directory, key, tests, sources):
    prefix = f"gen{key}_"
    # Stamp every compiled library individually. A cached preInit, library or postInit must fail.
    markers = []
    for source, content in sources.items():
        rel = source.relative_to(SOURCE).as_posix().lower()
        dest = directory / ((prefix if source.suffix == ".sqf" else "") + rel.replace("lib/", "lib_"))
        dest.parent.mkdir(parents=True, exist_ok=True)
        if rel == "xeh_preinit.sqf":
            content = content.replace(b"\\x\\bcombat\\addons\\main\\lib\\", prefix.encode() + b"lib_")
            content = content.replace(b"\\x\\bcombat\\addons\\main\\config.sqf", prefix.encode() + b"config.sqf")
        if source.suffix == ".sqf":
            marker = f"[BCT_LOAD] {key} {rel} {hashlib.sha256(content).hexdigest()[:16]}"
            markers.append(marker)
            content = f'diag_log "{marker}";\n'.encode() + content
        dest.write_bytes(content)
    (directory / (prefix + "request.sqf")).write_text(json.dumps(tests))
    return markers


def script_sources():
    return {p: p.read_bytes() for p in sorted(SOURCE.rglob("*"))
            if p.is_file() and p.suffix in (".sqf", ".hpp")}


def start(name, args, mission, pack, sig, sources):
    root = POOL / name
    root.mkdir(parents=True, exist_ok=True)
    patch = root / "patch"
    if patch.exists():
        shutil.rmtree(patch)
    for f in mission.rglob("*"):
        if f.is_file():
            dst = patch / f.relative_to(mission).as_posix().lower()
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(f, dst)
    markers = stage(patch, 0, [], sources)
    password = uuid.uuid4().hex
    cfg = root / "test.cfg"
    cfg.write_text((mission.parent / "server.cfg").read_text().replace("bcombat_test.VR", "bcombat_warm.vr") +
                   f'\nserverCommandPassword = "{password}";\nallowedFilePatching = 2;\n')
    # Arma caches both reads and missing paths across #restart. Probe each path once.
    # Only the generation number survives the mission reset, via uiNamespace.
    script = f'''
private _id = uiNamespace getVariable ["BCT_generation", 0];
if (_id > 0) then {{
{(mission / "initServer.sqf").read_text()}
}};
diag_log format ["[BCT_READY] %1", _id];
private _next = _id + 1;
private _tick = 0;
private _expiry = diag_tickTime + 1800;
waitUntil {{
    if (diag_tickTime > _expiry) exitWith {{ true }};
    if ((_tick mod 8) == 0) then {{ diag_log format ["[BCT_POLL] %1 %2", _next, _tick]; }};
    sleep 0.25;
    _tick = _tick + 1;
    fileExists format ["go%1_%2.sqf", _next, _tick]
}};
if (diag_tickTime > _expiry) exitWith {{ "{password}" serverCommand "#shutdown"; }};
uiNamespace setVariable ["BCT_generation", _next];
diag_log format ["[BCT_RESTART] %1", _next];
"{password}" serverCommand "#restart";
'''
    (patch / "initserver.sqf").unlink()
    (patch / "init.sqf").write_text(script)
    (patch / "test_manifest.sqf").write_text(
        'parseSimpleArray loadFile format ["gen%1_request.sqf", uiNamespace getVariable "BCT_generation"]')
    mod = root / "mod"
    unpack = root / "unpacked"
    if unpack.exists():
        shutil.rmtree(unpack)
    subprocess.run(["hemtt", "utils", "pbo", "unpack",
                    str(args.mod_dir / "addons/bcombat_main.pbo"), str(unpack)], check=True)
    for binary in unpack.rglob("*.sqfc"):
        binary.unlink()
    for f in ["xeh_preinit.sqf", "xeh_postinit.sqf"]:
        (unpack / f).write_text(
            f'call compile preprocessFileLineNumbers format ["gen%1_{f}", uiNamespace getVariable ["BCT_generation", 0]];')
    pack(unpack, mod / "addons/bcombat_main.pbo", prefix=r"x\bcombat\addons\main")
    gate = Admission()
    ticket, = gate.acquire([1], kind="warm server")
    try:
        docker("run", "-d", "--rm", "--name", name, "--network", "none", "--label", LABEL,
               "--log-driver", "local", "--entrypoint", "./arma3server_x64", "-w", "/arma3/server",
               "-v", f"{args.volume}:/arma3/server",
               "-v", f"{mod}:/arma3/server/mods/@bcombat:ro",
               "-v", f"{cfg}:/arma3/server/configs/test.cfg:ro",
               "-v", f"{patch}:/arma3/server/mpmissions/bcombat_warm.vr:ro", args.image,
               "-filePatching", "-world=empty", "-autoInit", "-limitFPS=1000", "-port=2302",
               "-profiles=/tmp/arma3_profiles", "-config=/arma3/server/configs/test.cfg",
               "-mod=workshop/450814997;mods/@bcombat")
        lines = collect(name, 0, markers, args.timeout or 120)
        (root / "signature").write_text(sig)
        return lines
    except BaseException:
        stop(name)
        raise
    finally:
        gate.release(ticket)


def collect(name, key, markers, timeout):
    deadline = time.monotonic() + timeout
    while True:
        log = docker("logs", "--tail", "5000", name)
        if key:
            log = log.partition(f'[BCT_RESTART] {key}"')[2]
        if f'[BCT_READY] {key}"' in log:
            break
        if time.monotonic() > deadline:
            raise RuntimeError(f"{name} timed out. Last output:\n{log[-1600:]}")
        time.sleep(0.25)
    (POOL / name / "latest.log").write_text(log)
    missing = [marker for marker in markers if f'{marker}"' not in log]
    if missing:
        raise RuntimeError(f"{name} did not load fresh scripts: {missing[:3]}\n{log[-1200:]}")
    return log.splitlines(keepends=True)


def prepare(args, mission, pack, snapshot, parse, count, sources, *, resize=False):
    if not 1 <= count <= host_capacity().live:
        raise RuntimeError("Invalid pool size for host capacity")
    names = [f"bcombat-warm-{LABEL.split('=')[1]}-{i}" for i in range(count)]
    active = workers()
    sig = signature(args, mission)
    pending = []
    for name in active:
        saved = POOL / name / "signature"
        if (resize and name not in names) or not saved.exists() or saved.read_text() != sig:
            stop(name)
    active = workers()
    pending = [name for name in names if name not in active]
    if pending:
        args.mod_dir = snapshot(args.snapshot, False)

        def boot(name):
            print(f"Starting {name}", flush=True)
            lines = start(name, args, mission, pack, sig, sources)
            errors = parse(lines).script_errors
            if errors:
                stop(name)
                raise RuntimeError(str(errors[:3]))
            print(f"Ready {name}")

        with ThreadPoolExecutor(max_workers=len(pending)) as executor:
            list(executor.map(boot, pending))
    return names


def run(args, mission, pack, snapshot, parse, shards, timeout):
    with exclusive(POOL / "lock"):
        sources = script_sources()
        names = prepare(args, mission, pack, snapshot, parse, len(shards), sources)

        def execute(name, shard):
            started = time.monotonic()
            directory = POOL / name / "patch"
            try:
                polls = POLL.findall(docker("logs", "--tail", "100", name))
                if not polls:
                    raise RuntimeError(f"{name} is not ready")
                key, tick = map(int, polls[-1])
                markers = stage(directory, key, shard.tests, sources)
                print(f"[run_tests] {name} generation {key}: {', '.join(shard.tests)}", flush=True)
                # Cover the last poll interval plus slack for Docker log delivery.
                for i in range(tick + 1, tick + 33):
                    (directory / f"go{key}_{i}.sqf").touch()
                lines = collect(name, key, markers, timeout(shard))
                for glob in (f"gen{key - 1}_*", f"go{key}_*"):
                    for path in directory.glob(glob):
                        path.unlink()
                report = parse(lines)
                if args.verbose:
                    print("".join(lines))
                if report.script_errors or not report.suite_done:
                    stop(name)
                return name, time.monotonic() - started, report, lines
            except BaseException:
                stop(name)
                raise

        with ThreadPoolExecutor(max_workers=len(names)) as executor:
            return list(executor.map(execute, names, shards))


def manage(args, mission, pack, snapshot, parse):
    with exclusive(POOL / "lock"):
        if args.action == "start":
            prepare(args, mission, pack, snapshot, parse, args.jobs, script_sources(), resize=True)
            return 0
        active = workers()
        if args.action == "stop":
            for name in active:
                stop(name)
            return 0
        print(f"Warm servers: {len(active)}")
        for name in active:
            pid = docker("inspect", "-f", "{{.State.Pid}}", name)
            polls = POLL.findall(docker("logs", "--tail", "100", name))
            state = f"ready for generation {polls[-1][0]}" if polls else "busy"
            print(f"{name} PID {pid} {state}")
        return 0
