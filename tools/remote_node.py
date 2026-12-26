#!/usr/bin/env python3
"""Run this checkout's Arma servers on another machine over SSH: `--on HOST` of run_tests.py and arma_queue.py.

HOST is anything `ssh` takes: an alias from ~/.ssh/config, a name, user@name. The other machine needs Linux, Docker,
Python 3, the same game and CBA in its volume, and a key that logs in without a question. It needs no checkout and runs no
service. What a run needs is copied to ~/.cache/bcombat-node there, under its digest, and goes after three days unused.

One command starts one helper there, `serve` below. It gets the whole list of servers and hands it to that machine's own
`run_tests.dispatch`, so waiting, pairing, learned costs and limits are those of that machine's queue. On the wire is one
JSON object a line. The caller sends the job and then an empty line every few seconds. The helper sends what it prints,
each server's result and log as it ends, and a last word.

When the caller goes silent or its connection closes, the helper stops its own servers and ends, which gives back its places.
Should the helper be killed as well, each container ends at its own time limit. The caller never falls back to its own
machine: a measurement meant for one must not mix two.

Reasons and measurements: docs/plans/remote_host.md. Standard library only.
"""
from __future__ import annotations

import argparse
import dataclasses
from datetime import datetime, timedelta
from functools import lru_cache
import io
import json
import os
from pathlib import Path
import queue
import select
import shlex
import shutil
import signal
import subprocess
import sys
import tarfile
import threading
import time

if __package__:
    from . import harness_scheduler as sched
    from .benchmark_analysis import manifest as artifacts
else:
    import harness_scheduler as sched
    from benchmark_analysis import manifest as artifacts

HERE = Path(__file__).resolve().parent
SSH = ["ssh", "-T", "-o", "BatchMode=yes", "-o", "ConnectTimeout=10", "-o", "ServerAliveInterval=5", "-o", "ServerAliveCountMax=6"]
BEAT = 5.0
SILENCE = 30.0  # seconds without a word after which either side gives the other up
STOPPING = 40.0  # seconds the helper gets to stop its servers once it is told to
OUTLIVE = 60  # seconds a container may outlast its deadline before it ends by itself
RESULT_FIELDS = ("container_name", "elapsed", "captured_lines", "timings", "boot_seconds", "tests", "started_wall", "started_utc",
                 "finished_utc", "launch_index", "boot_cpu_seconds", "peak_gib", "peak_cores", "cpu_seconds", "peak_bytes")

# Runs on the other machine before anything of ours is there. `have` says which entries of the cache exist and drops old
# ones, `take` unpacks new ones. An entry appears under its name only once it is whole.
RECEIVE = r"""
import json, os, pathlib, shutil, sys, tarfile, time, uuid
root = pathlib.Path.home() / ".cache/bcombat-node"
root.mkdir(mode=0o700, parents=True, exist_ok=True)
what, *names = sys.argv[1:]
if what == "have":
    have = []
    for name in names:
        try:
            os.utime(root / name)
            have.append(name)
        except FileNotFoundError:
            pass
    for old in root.iterdir():
        try:
            if time.time() - old.stat().st_mtime > 3 * 86400:
                shutil.rmtree(old, ignore_errors=True)
        except FileNotFoundError:
            pass
    print(json.dumps([str(root), have]))
else:
    new = root / (".new-" + uuid.uuid4().hex)
    new.mkdir()
    try:
        with tarfile.open(fileobj=sys.stdin.buffer, mode="r|") as tar:
            tar.extractall(new, **({"filter": "data"} if hasattr(tarfile, "data_filter") else {}))
        if not (new / "whole").is_file():
            sys.exit("The upload was cut short")
        for name in names:
            os.utime(new / name)
            try:
                (new / name).rename(root / name)
            except OSError:
                if not (root / name).is_dir():  # Another run may have brought the same one.
                    raise
    finally:
        shutil.rmtree(new, ignore_errors=True)
"""


# ----------------------------------------------------------------------------------------------------------------------
# The calling side


def check_host(host: str) -> str:
    if not host or host.startswith("-") or any(c.isspace() or not c.isprintable() for c in host):
        raise RuntimeError(f"--on takes an SSH destination such as an alias or user@name, not {host!r}")
    return host


def ssh(host: str, *words: str) -> list[str]:
    return [*SSH, "--", check_host(host), shlex.join(words)]


def last_line(host: str, done: subprocess.CompletedProcess):
    """The JSON a command there answered with. A login shell may have printed something before it."""
    if done.returncode:
        said = (done.stderr or b"").decode(errors="replace").strip()
        raise RuntimeError(f"{host}: {said or f'the command there ended with {done.returncode}'}")
    try:
        return json.loads(done.stdout.splitlines()[-1])
    except (ValueError, IndexError):
        raise RuntimeError(f"{host}: no usable answer: {done.stdout[-200:].decode(errors='replace')!r}") from None


def files_of(source: Path) -> dict[str, Path]:
    """What a cache entry holds, by its path there: a folder's files, or the one file as `it`."""
    if not source.is_dir():
        return {"it": source}
    return {p.relative_to(source).as_posix(): p for p in sorted(source.rglob("*")) if p.is_file()}


def entry_of(source: Path) -> str:
    return (f"tree-{artifacts.tree_digest(source)}" if source.is_dir() else f"file-{artifacts.file_digest(source)}")


def harness_entry() -> tuple[str, dict[str, Path]]:
    """This checkout's harness without its tests and missions."""
    files = {f"tools/{p.relative_to(HERE).as_posix()}": p for p in sorted([*HERE.glob("*.py"), *HERE.glob("benchmark_analysis/*.py")])
             if not p.name.startswith("test_")}
    return "harness-" + artifacts.digest({name: artifacts.file_digest(p) for name, p in files.items()}), files


def send(host: str, entries: dict[str, dict[str, Path]]) -> Path:
    """Bring what is missing there and return the folder of the cache."""
    root, have = last_line(host, subprocess.run(ssh(host, "python3", "-c", RECEIVE, "have", *entries), capture_output=True, stdin=subprocess.DEVNULL))
    missing = [name for name in entries if name not in have]
    if missing:
        proc = subprocess.Popen(ssh(host, "python3", "-c", RECEIVE, "take", *missing), stdin=subprocess.PIPE, stdout=subprocess.DEVNULL,
                                stderr=subprocess.PIPE)
        said, broken = [], None
        reader = threading.Thread(target=lambda: said.append(proc.stderr.read()), daemon=True)
        reader.start()

        def add(tar, name, data=None):
            info = tarfile.TarInfo(name)
            info.mtime = time.time()
            if data is None:
                info.type, info.mode = tarfile.DIRTYPE, 0o755
                tar.addfile(info)
            else:
                info.size, info.mode = len(data), 0o644
                tar.addfile(info, io.BytesIO(data))

        try:
            with tarfile.open(fileobj=proc.stdin, mode="w|") as tar:
                for name in missing:
                    add(tar, name)
                    for inside, path in entries[name].items():
                        add(tar, f"{name}/{inside}", path.read_bytes())
                add(tar, "whole", b"")
            proc.stdin.close()
        except OSError as exc:
            broken = exc
            try:
                proc.stdin.close()
            except OSError:
                pass
        code = proc.wait()
        reader.join(timeout=5)
        if code or broken:
            text = b"".join(said).decode(errors="replace").strip()
            raise RuntimeError(f"{host}: the files did not arrive: {text or broken or code}")
    return Path(root)


def installation(image: str, volume: str) -> dict:
    """What decides how a server behaves here, apart from what a run brings along."""
    def docker(*words):
        done = subprocess.run(["docker", *words], capture_output=True, text=True, stdin=subprocess.DEVNULL)
        if done.returncode:
            raise RuntimeError(done.stderr.strip() or f"docker {words[0]} failed")
        return done.stdout

    docker("volume", "inspect", volume)  # `docker run` would create a missing one.
    about = json.loads(docker("image", "inspect", image))[0]
    # The digest of the registry. The ID of the same image differs between Docker's ways of storing images.
    digests = sorted(d.rpartition("@")[2] for d in about.get("RepoDigests") or ()) or [about["Id"]]
    text = docker("run", "--rm", "--pull=never", "--network=none", "-v", f"{volume}:/arma3/server:ro", "-w", "/arma3/server",
                  "--entrypoint", "timeout", image, "120", "/bin/bash", "-c", """
set -euo pipefail
export LC_ALL=C
grep '"buildid"' steamapps/appmanifest_233780.acf | tr -dc 0-9; echo
sha256sum < arma3server_x64 | cut -c1-64
cd workshop/450814997
find . -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -c1-64
""")
    build, server, cba = text.split()
    return {"game build": build, "server program": server, "CBA files": cba, "image": digests}


def differences(here: dict, there: dict) -> list[str]:
    out = []
    for name, value in here.items():
        same = bool(set(value) & set(there[name])) if name == "image" else value == there[name]
        if not same:
            out.append(name + " " + " and ".join(f"{str(v[0] if isinstance(v, list) else v)[:19]} {where}"
                                                for v, where in ((value, "here"), (there[name], "there"))))
    return out


@dataclasses.dataclass(frozen=True)
class Node:
    """A machine that was reached and has the same installation."""
    host: str
    harness: tuple[str, dict]
    capacity: sched.Capacity
    environment: dict

    def tool(self, root: Path) -> str:
        return str(root / self.harness[0] / "tools/remote_node.py")


@lru_cache(maxsize=None)
def connect(host: str, image: str, volume: str) -> Node:
    """Reach the machine and compare the two installations. Raises before anything has started."""
    entry = harness_entry()
    root = send(host, dict([entry]))
    there = subprocess.Popen(ssh(host, "python3", str(root / entry[0] / "tools/remote_node.py"), "installation", image, volume),
                             stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    try:
        here = installation(image, volume)
    finally:
        out, err = there.communicate()
    answer = last_line(host, subprocess.CompletedProcess([], there.returncode, out, err))
    other = differences(here, answer["installation"])
    if other:
        raise RuntimeError(f"{host} has another installation, so its results would not compare: {'; '.join(other)}")
    return Node(host, entry, sched.Capacity(**answer["capacity"]), answer["environment"])


def wanted(args) -> Node | None:
    """The machine this command's servers belong on: --on, or $BCOMBAT_ARMA_ON for whatever calls `dispatch`. None is this one."""
    host = getattr(args, "on", None) or os.environ.get("BCOMBAT_ARMA_ON")
    if not host:
        return None
    check_host(host)
    if getattr(args, "pool", False):
        raise RuntimeError("--pool keeps its servers on this machine. Omit it, or omit --on")
    if getattr(args, "clock", None) or getattr(args, "time_scale", 1) not in (None, 1) or getattr(args, "server_fps", None) is not None:
        raise RuntimeError("A benchmark clock (--time-scale 2, --server-fps) is measured for this machine and cannot go with --on")
    if os.environ.get("BCOMBAT_ARMA_HOLD"):
        raise RuntimeError("This command holds places on this machine (arma_queue.py run --servers or --alone) and would run on "
                           f"{host}. Start it without them")
    return connect(host, args.image, args.volume)


def shifted(result: dict, mono: float, wall: float) -> dict:
    """The other machine's times on this one's clocks."""
    def utc(text):
        form = "%Y-%m-%dT%H:%M:%S.%fZ"
        return text and (datetime.strptime(text, form) + timedelta(seconds=wall)).strftime(form)

    tests = [{**t, **{k: t[k] + mono for k in ("start_mono", "end_mono") if k in t}} for t in result["tests"]]
    start = result["started_wall"]
    return {**result, "tests": tests, "started_wall": None if start is None else start + wall,
            "started_utc": utc(result["started_utc"]), "finished_utc": utc(result["finished_utc"])}


def run(node: Node, harness, args, run_id: str, tasks, *, paired, server_cfg, world, pair_order, max_live, cancel=None, on_result=None):
    """`dispatch` on another machine. `harness` is the run_tests module that was asked, whose launch script goes along."""
    if harness.subprocess is not subprocess or getattr(harness._run_single_shard, "__name__", "") != "_run_single_shard":
        raise RuntimeError("This runner replaces parts of the harness that would not go along to another machine. Run it without --on")
    names, entries = {}, dict([node.harness])
    for path in [server_cfg, *(path for _, pbo, _, mod in tasks for path in (pbo, mod))]:
        if path not in names:
            names[path] = entry_of(Path(path))
            entries[names[path]] = files_of(Path(path))
    print(f"[run_tests] The servers run on {node.host}, in its own queue (python3 tools/arma_queue.py status --on {node.host})", flush=True)
    root = send(node.host, entries)
    calling = os.environ.get("BCOMBAT_ARMA_SESSION") or str(sched.ROOT)
    label = os.environ.get("BCOMBAT_ARMA_LABEL") or " ".join([Path(sys.argv[0]).name, *sys.argv[1:]])
    job = {
        "run_id": run_id, "world": world, "paired": paired, "pair_order": pair_order, "max_live": max_live, "silence": SILENCE, "beat": BEAT,
        "args": {"image": args.image, "volume": args.volume, "verbose": bool(args.verbose), "timeout": args.timeout,
                 "jobs": getattr(args, "jobs", None), "limit_fps": getattr(args, "limit_fps", None), "idle_fps": getattr(args, "idle_fps", None)},
        "env": {"BCOMBAT_ARMA_SESSION": f"{os.uname().nodename}/{calling}", "BCOMBAT_ARMA_LABEL": f"from {os.uname().nodename}: {label}",
                **{k: os.environ[k] for k in ("BCOMBAT_ARMA_QUIET", "BCOMBAT_ARMA_BACKGROUND") if k in os.environ}},
        "launch": harness.CONTAINER_LAUNCH_SCRIPT, "server_cfg": names[server_cfg], "entries": list(entries),
        "tasks": [{"spec": dataclasses.asdict(spec), "pbo": names[pbo], "label": label, "mod": names[mod]} for spec, pbo, label, mod in tasks],
    }
    kept = harness.TEST_OUT_DIR / "remote" / run_id
    results: dict[int, object] = {}
    inbox: queue.Queue = queue.Queue()
    heard = [time.monotonic()]
    over = threading.Event()
    # In a session of its own, or Ctrl-C would cut the connection before the helper could say that it has stopped.
    proc = subprocess.Popen(ssh(node.host, "python3", "-u", node.tool(root), "serve"), stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                            start_new_session=True)

    def listen():
        rest = b""
        while chunk := os.read(proc.stdout.fileno(), 1 << 16):
            heard[0] = time.monotonic()
            *lines, rest = (rest + chunk).split(b"\n")
            for line in lines:
                if line.startswith(b'{"say"'):  # Anything else is a login shell's greeting.
                    inbox.put((time.monotonic(), time.time(), json.loads(line)))
        inbox.put(None)

    def beat():
        try:
            proc.stdin.write(json.dumps(job).encode() + b"\n")
            proc.stdin.flush()
            while not over.wait(BEAT):
                proc.stdin.write(b"\n")
                proc.stdin.flush()
            proc.stdin.close()  # The helper takes this for the end.
        except OSError:
            pass

    threads = [threading.Thread(target=one, daemon=True) for one in (listen, beat)]
    for one in threads:
        one.start()

    def lost(why):
        text = f"{why}. No test has failed by this"
        if results:
            text += f". The logs of the {len(results)} of {len(tasks)} servers that had finished are in {kept}"
        return RuntimeError(text)

    mono = wall = float("inf")
    silent = False
    try:
        while True:
            if cancel and cancel.is_set():
                raise sched.Cancelled("The run was stopped")
            try:
                item = inbox.get(timeout=0.5)
            except queue.Empty:
                if time.monotonic() - heard[0] > SILENCE:
                    silent = True
                    raise lost(f"Nothing was heard from {node.host} for {SILENCE:.0f} s")
                continue
            if item is None:
                raise lost(f"The connection to {node.host} or the helper there ended early")
            at_mono, at_wall, word = item
            # The message that was quickest on its way shows best how far the clocks are apart.
            mono, wall = min(mono, at_mono - word["mono"]), min(wall, at_wall - word["wall"])
            if word["say"] == "print":
                print(word["text"], file=sys.stderr if word["err"] else sys.stdout, flush=True)
            elif word["say"] == "result":
                sent = shifted(word["result"], mono, wall)
                index = word["index"]
                result = results[index] = harness.ShardResult(
                    spec=tasks[index][0], report=harness.TestReport(**sent.pop("report")), **sent,
                    environment={**node.environment, "host": node.host})
                kept.mkdir(parents=True, exist_ok=True)
                (kept / f"{result.container_name}.log").write_text("".join(result.captured_lines), encoding="utf-8")
                if on_result:
                    on_result(index, result)
            elif word["say"] == "failed":
                raise lost(f"{node.host}: {word['text']}")
            elif word["say"] == "done":
                for index, tests in enumerate(word["conditions"]):
                    for record, more in zip(results[index].tests, tests, strict=True):
                        record.update(more)
                shutil.rmtree(kept, ignore_errors=True)
                return [results[i] for i in range(len(tasks))]
    except KeyboardInterrupt:
        print(f"\n[run_tests] Stopping the servers on {node.host}...", file=sys.stderr, flush=True)
        raise
    finally:
        over.set()
        try:
            proc.wait(timeout=1 if silent else STOPPING)
        except subprocess.TimeoutExpired:
            print(f"[run_tests] No word that the servers on {node.host} have stopped. They stop {SILENCE:.0f} s after the connection "
                  "is lost, or at their time limit", file=sys.stderr, flush=True)
        finally:
            proc.kill()
            proc.wait()


def queue_command(host: str, words: list[str]) -> int:
    """An arma_queue.py command on the other machine's queue."""
    entry = harness_entry()
    root = send(host, dict([entry]))
    return subprocess.call(ssh(host, "python3", str(root / entry[0] / "tools/arma_queue.py"), *words), stdin=subprocess.DEVNULL)


# ----------------------------------------------------------------------------------------------------------------------
# The other side


class Relay(io.TextIOBase):
    """Stands in for stdout or stderr and passes on whole lines."""

    def __init__(self, say, err):
        self.say, self.err, self.rest, self.lock = say, err, "", threading.Lock()

    def writable(self):
        return True

    def write(self, text):
        with self.lock:
            *lines, self.rest = (self.rest + text).split("\n")
        for line in lines:
            self.say("print", text=line, err=self.err)
        return len(text)


def serve() -> int:
    """Run one job for a caller on the other end of stdin and stdout."""
    import run_tests as harness

    begun = b""
    while b"\n" not in begun:
        if not select.select([0], [], [], SILENCE)[0] or not (chunk := os.read(0, 1 << 16)):
            return 1
        begun += chunk
    job = json.loads(begun.partition(b"\n")[0])
    cancel, outbox, wire = threading.Event(), queue.Queue(), os.fdopen(os.dup(1), "wb")
    for number in (signal.SIGTERM, signal.SIGHUP, signal.SIGINT):
        signal.signal(number, lambda *_: cancel.set())
    root = HERE.parents[1]

    def say(what, **more):
        outbox.put({"say": what, **more})

    def speak():
        """A thread of its own, so that a slow line does not hold up the servers' clocks."""
        broken = False
        while True:
            try:
                word = outbox.get(timeout=job["beat"])
            except queue.Empty:
                word = {"say": "beat"}
            if word is None:
                return
            if not broken:
                try:
                    wire.write(json.dumps({**word, "mono": time.monotonic(), "wall": time.time()}).encode() + b"\n")
                    wire.flush()
                except OSError:
                    broken = True
                    cancel.set()

    def listen():
        touched = time.monotonic()
        while select.select([0], [], [], job["silence"])[0] and os.read(0, 4096):
            if time.monotonic() - touched > 3600:  # A long run must not lose its files to the clearing of old ones.
                touched = time.monotonic()
                for name in job["entries"]:
                    os.utime(root / name)
        cancel.set()

    speaker = threading.Thread(target=speak, daemon=True)
    speaker.start()
    threading.Thread(target=listen, daemon=True).start()
    say("beat")
    sys.stdout, sys.stderr = Relay(say, False), Relay(say, True)
    for name in ("HOLD", "ON", "QUIET", "BACKGROUND"):
        os.environ.pop(f"BCOMBAT_ARMA_{name}", None)
    os.environ.update(job["env"])
    harness.CONTAINER_LAUNCH_SCRIPT = job["launch"]
    tasks = [(harness.ShardSpec(**t["spec"]), root / t["pbo"] / "it", t["label"], root / t["mod"]) for t in job["tasks"]]

    def finished(index, result):
        say("result", index=index, result={**{k: getattr(result, k) for k in RESULT_FIELDS}, "report": dataclasses.asdict(result.report)})

    code = 1
    try:
        results = harness.dispatch(
            argparse.Namespace(**job["args"]), job["run_id"], tasks, paired=job["paired"], server_cfg=root / job["server_cfg"] / "it",
            world=job["world"], pair_order=job["pair_order"], max_live=job["max_live"], cancel=cancel, on_result=finished, outlive=OUTLIVE)
        # What dispatch adds once all have ended: the order of admission and the host's load during each test.
        say("done", conditions=[[{k: v for k, v in t.items() if k == "admitted" or k in ("workers_max", "swap_used_mb_max", "mem_avail_mb_min")
                                  or k.startswith("host_")} for t in r.tests] for r in results])
        code = 0
    except Exception as exc:
        # A container that Docker was still creating when it was told to stop. Only names this job could have given.
        ours = {harness.container_name_of(job["run_id"], spec, label, len(tasks) > 1) for spec, _, label, _ in tasks}
        there = subprocess.run(["docker", "ps", "-a", "--format", "{{.Names}}"], capture_output=True, text=True).stdout.split()
        for name in ours.intersection(there):
            harness._stop_container(name)
        say("failed", text=str(exc) or type(exc).__name__)
    outbox.put(None)
    speaker.join(timeout=10)
    return code


def main(argv: list[str]) -> int:
    if argv[:1] == ["serve"]:
        code = serve()
        os._exit(code)  # A thread may still hang on a dead connection.
    if argv[:1] == ["installation"] and len(argv) == 3:
        import run_conditions
        try:
            print(json.dumps({"installation": installation(*argv[1:]), "capacity": dataclasses.asdict(sched.host_capacity()),
                              "environment": run_conditions.environment()}))
            return 0
        except (OSError, RuntimeError, ValueError) as exc:
            print(exc, file=sys.stderr)
            return 1
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
