"""Conditions each test ran under, so that a failure can be tied to them.

Three sources, joined per test:
  * the mission's `[BCOMBAT_TEST] PERF` line: frame rate, simulated against real time, scheduler delay and what
    earlier tests left in the mission (initServer.sqf);
  * the container's cgroup: CPU it used and the time it waited for CPU or memory (Linux cgroup v2 only);
  * the host, sampled once a second: CPU busy, load, pressure stalls, swap traffic and live harness workers of this
    user, whichever checkout started them.

Each finished test becomes one JSON line in `.hemttout/test/history.jsonl` (see `tools/suite_history.py`).
Standard library only. Every reader degrades to missing fields rather than failing a run.
"""
from __future__ import annotations

import json
import os
import re
import subprocess
import threading
import time
from pathlib import Path

RE_PERF = re.compile(r'\[BCOMBAT_TEST\]\s+PERF\s+(\S+)\s+(.*?)"?\s*$')
# Shared state a test left changed: bCombat globals, side relations, the date (initServer.sqf).
RE_STATE = re.compile(r'\[BCOMBAT_TEST\]\s+STATE\s+(\S+)\s+left changed:\s*(.*?)"?\s*$')
# The cells a test's soldiers stood on (initServer.sqf), as "x:y": 250 m ones, or of the size a `cell=N` names.
RE_GROUND = re.compile(r'\[BCOMBAT_TEST\]\s+GROUND\s+(\S+)\s+(.*?)"?\s*$')
RE_GROUND_CELL = re.compile(r'\[BCOMBAT_TEST\]\s+GROUND\s+\S+\s+cell=(\d+)\s')
GROUND_CELL = 250
# Soldiers a test saw in the pose for dragging a wounded man (initServer.sqf). No test drags anyone: such a
# soldier cannot walk forward, and the mission rather than the test has failed.
RE_POSE = re.compile(r'\[BCOMBAT_TEST\]\s+POSE\s+(\S+)\s+drag=(\d+)\s+first=(\S+)')
# maxms and maxat: the longest frame of the test in ms and the second of the test it ended. They, and fpsmin (the engine's
# minimum over 16 frames, sampled every half second), leave out the test's first second. -1 for a shorter test.
# Records without maxms predate that: their fpsmin can be the frame that loaded the mission (near 4).
PERF_NUMBERS = ("t0", "real", "sim", "fps", "fpsmin", "ratiomin", "lag", "maxms", "maxat")
CENSUS_FIELDS = ("units", "dead", "groups", "objects", "scripts", "agents", "pfh")


def parse_state_line(line: str) -> tuple[str, list[str]] | None:
    match = RE_STATE.search(line.rstrip("\r\n"))
    if not match:
        return None
    return match.group(1), [name for name in match.group(2).split(",") if name]


def parse_ground_line(line: str) -> tuple[str, list[str]] | None:
    match = RE_GROUND.search(line.rstrip("\r\n"))
    if not match:
        return None
    return match.group(1), [cell for cell in match.group(2).split() if re.fullmatch(r"-?\d+:-?\d+", cell)]


def ground_cell_of(line: str) -> int:
    """The cell size in metres of a GROUND line. Only a run with a finer grid writes it."""
    match = RE_GROUND_CELL.search(line)
    return int(match.group(1)) if match else GROUND_CELL


def parse_pose_line(line: str) -> tuple[str, int, float] | None:
    match = RE_POSE.search(line.rstrip("\r\n"))
    if not match:
        return None
    try:
        first = float(match.group(3))
    except ValueError:
        first = -1.0
    return match.group(1), int(match.group(2)), first


def coarse_cells(rec: dict) -> set[tuple[int, int]]:
    """A record's ground as 250 m cells, whatever size it was logged in (a divisor of 250)."""
    per = GROUND_CELL // rec.get("ground_cell", GROUND_CELL)
    out = set()
    for cell in rec.get("ground", ()):
        x, y = cell.split(":")
        out.add((int(x) // per, int(y) // per))
    return out


def mark_shared_ground(tests: list[dict], reach: int = 1) -> None:
    """Note on each test the earlier tests of its mission whose soldiers stood within `reach` cells of its own.

    `tests` is one mission in order. The engine keeps some state tied to a place after the units that made it
    are gone, so a test on ground an earlier test used does not start clean.
    """
    seen = []
    for rec in tests:
        mine = coarse_cells(rec)
        shared = {}
        for name, theirs in seen:
            near = sum(1 for (x, y) in mine
                       if any(abs(x - a) <= reach and abs(y - b) <= reach for (a, b) in theirs))
            if near:
                shared[name] = near
        if shared:
            rec["ground_shared"] = shared
        if mine:
            seen.append((rec["test"], mine))


def parse_perf_line(line: str) -> tuple[str, dict] | None:
    """`[BCOMBAT_TEST] PERF test_x t0=1.0 ... before=a/b/c/d/e after=...` -> (name, fields)."""
    match = RE_PERF.search(line.rstrip("\r\n"))
    if not match:
        return None
    fields: dict = {}
    for pair in match.group(2).split():
        key, _, value = pair.partition("=")
        if key in PERF_NUMBERS:
            try:
                fields[key] = float(value)
            except ValueError:
                pass
        elif key in ("before", "after"):
            parts = value.split("/")
            if 5 <= len(parts) <= len(CENSUS_FIELDS) and all(p.lstrip("-").isdigit() for p in parts):
                fields[key] = dict(zip(CENSUS_FIELDS, map(int, parts)))
    return match.group(1), fields


# --------------------------------------------------------------------------------------------------------------
# Host


def _read(path: str) -> str | None:
    try:
        return Path(path).read_text()
    except OSError:
        return None


def _cpu_ticks() -> tuple[int, int] | None:
    text = _read("/proc/stat")
    if not text:
        return None
    fields = list(map(int, text.splitlines()[0].split()[1:9]))
    return sum(fields), fields[3] + fields[4]


def _psi_totals(text: str | None) -> dict[str, int]:
    """`some ... total=N` and `full ... total=N` in microseconds."""
    out: dict[str, int] = {}
    for line in (text or "").splitlines():
        parts = line.split()
        if parts and parts[-1].startswith("total="):
            out[parts[0]] = int(parts[-1][6:])
    return out


def _vmstat() -> dict[str, int]:
    out = {}
    for line in (_read("/proc/vmstat") or "").splitlines():
        key, _, value = line.partition(" ")
        if key in ("pswpin", "pswpout", "pgmajfault"):
            out[key] = int(value)
    return out


def _meminfo() -> dict[str, int]:
    out = {}
    for line in (_read("/proc/meminfo") or "").splitlines():
        key = line.split(":")[0]
        if key in ("MemAvailable", "SwapFree", "SwapTotal"):
            out[key] = int(line.split()[1]) // 1024
    return out


def _harness_workers(root: Path | None) -> int | None:
    """Server processes holding admission slots (tools/harness_scheduler.py), this user's checkouts included."""
    if root is None:
        return None
    live = 0
    for path in root.glob("slot-*"):
        if path.name.startswith("slot-place-"):
            continue  # Room kept free for the first in line.
        try:
            live += int(json.loads(path.read_text() or "[0]")[0])
        except (OSError, ValueError, IndexError, TypeError):
            continue
    return live


class HostSampler:
    """Samples the host once a second on a daemon thread. `window(t0, t1)` summarises a monotonic interval."""

    def __init__(self, slots_root: Path | None = None, interval: float = 1.0):
        self.slots_root = slots_root
        self.interval = interval
        self.samples: list[dict] = []
        self._stop = threading.Event()
        self._thread = threading.Thread(target=self._run, daemon=True)

    def __enter__(self):
        self._thread.start()
        return self

    def __exit__(self, *_exc):
        self._stop.set()
        self._thread.join(timeout=2 * self.interval)

    def _snapshot(self) -> dict:
        return {
            "mono": time.monotonic(),
            "cpu": _cpu_ticks(),
            "psi": {k: _psi_totals(_read(f"/proc/pressure/{k}")) for k in ("cpu", "memory", "io")},
            "vm": _vmstat(),
        }

    def _run(self) -> None:
        prev = self._snapshot()
        while not self._stop.wait(self.interval):
            try:
                cur = self._snapshot()
                dt = cur["mono"] - prev["mono"]
                if dt <= 0:
                    continue
                rec: dict = {"mono": cur["mono"]}
                if cur["cpu"] and prev["cpu"]:
                    total = cur["cpu"][0] - prev["cpu"][0]
                    idle = cur["cpu"][1] - prev["cpu"][1]
                    rec["busy"] = 1 - idle / total if total > 0 else 0.0
                for kind in ("cpu", "memory", "io"):
                    some_now = cur["psi"][kind].get("some")
                    some_then = prev["psi"][kind].get("some")
                    if some_now is not None and some_then is not None:
                        rec[f"{kind}_stall"] = (some_now - some_then) / 1e6 / dt
                for key, name in (("pswpin", "swap_in"), ("pswpout", "swap_out"), ("pgmajfault", "majflt")):
                    if key in cur["vm"] and key in prev["vm"]:
                        rec[name] = cur["vm"][key] - prev["vm"][key]
                load = _read("/proc/loadavg")
                if load:
                    rec["load1"] = float(load.split()[0])
                mem = _meminfo()
                if "MemAvailable" in mem:
                    rec["mem_avail_mb"] = mem["MemAvailable"]
                if "SwapFree" in mem and "SwapTotal" in mem:
                    rec["swap_used_mb"] = mem["SwapTotal"] - mem["SwapFree"]
                workers = _harness_workers(self.slots_root)
                if workers is not None:
                    rec["workers"] = workers
                self.samples.append(rec)
                prev = cur
            except (OSError, ValueError, KeyError, IndexError):
                continue

    def window(self, start: float, end: float) -> dict:
        rows = [s for s in self.samples if start <= s["mono"] <= end + self.interval]
        if not rows:
            return {}
        out: dict = {"host_samples": len(rows)}

        def col(key):
            return [r[key] for r in rows if key in r]

        for key, label in (("busy", "host_busy"), ("cpu_stall", "host_cpu_stall"),
                           ("memory_stall", "host_mem_stall"), ("io_stall", "host_io_stall")):
            values = col(key)
            if values:
                out[f"{label}_mean"] = round(sum(values) / len(values), 3)
                out[f"{label}_max"] = round(max(values), 3)
        for key, label in (("load1", "host_load_max"), ("workers", "workers_max"),
                           ("swap_used_mb", "swap_used_mb_max")):
            values = col(key)
            if values:
                out[label] = max(values)
        values = col("mem_avail_mb")
        if values:
            out["mem_avail_mb_min"] = min(values)
        for key in ("swap_in", "swap_out", "majflt"):
            values = col(key)
            if values:
                out[f"host_{key}"] = sum(values)
        return out


# --------------------------------------------------------------------------------------------------------------
# Container


def cgroup_dir(container_id: str) -> Path | None:
    """The container's cgroup v2 directory under the systemd or cgroupfs driver, if readable."""
    for path in (Path(f"/sys/fs/cgroup/system.slice/docker-{container_id}.scope"),
                 Path(f"/sys/fs/cgroup/docker/{container_id}")):
        if (path / "cpu.stat").is_file():
            return path
    return None


def container_snapshot(directory: Path | None) -> dict | None:
    if directory is None:
        return None
    snap: dict = {"mono": time.monotonic()}
    for line in (_read(str(directory / "cpu.stat")) or "").splitlines():
        key, _, value = line.partition(" ")
        if key in ("usage_usec", "throttled_usec"):
            snap[key] = int(value)
    for kind in ("cpu", "memory", "io"):
        totals = _psi_totals(_read(str(directory / f"{kind}.pressure")))
        if "some" in totals:
            snap[f"{kind}_some"] = totals["some"]
    cached = 0
    for line in (_read(str(directory / "memory.stat")) or "").splitlines():
        key, _, value = line.partition(" ")
        if key == "pgmajfault":
            snap["pgmajfault"] = int(value)
        elif key == "file":
            cached = int(value)
    swap = _read(str(directory / "memory.swap.current"))
    if swap and swap.strip().isdigit():
        snap["swap_bytes"] = int(swap)
    held = _read(str(directory / "memory.current"))
    if held and held.strip().isdigit():
        # What the kernel has moved to swap is the container's as well, and it will want it back.
        snap["held_bytes"] = int(held) - cached + snap.get("swap_bytes", 0)
    return snap


class Meter:
    """The most memory and CPU one container took. Feed it a snapshot every few seconds.

    Memory leaves out cached files, which the kernel gives back. CPU is the highest mean over about ten seconds, and
    starts afresh at `mission_started`, so that the boot does not count as the mission's need."""

    EVERY, SPAN = 5.0, 10.0

    def __init__(self):
        self.held_bytes: int | None = None
        self.cores: float | None = None
        self.cpu_seconds: float | None = None
        self._cpu: list[tuple[float, int]] = []

    def mission_started(self) -> None:
        self._cpu, self.cores = [], None

    def add(self, snap: dict | None) -> None:
        if not snap:
            return
        if "held_bytes" in snap:
            self.held_bytes = max(self.held_bytes or 0, snap["held_bytes"])
        if "usage_usec" in snap:
            self.cpu_seconds = snap["usage_usec"] / 1e6
            self._cpu.append((snap["mono"], snap["usage_usec"]))
            while len(self._cpu) > 2 and snap["mono"] - self._cpu[1][0] >= self.SPAN:
                self._cpu.pop(0)
            span = snap["mono"] - self._cpu[0][0]
            if span >= self.SPAN:
                self.cores = max(self.cores or 0.0, (snap["usage_usec"] - self._cpu[0][1]) / 1e6 / span)


def container_delta(before: dict | None, after: dict | None) -> dict:
    """CPU cores used and the shares of the interval this container stalled on CPU, memory and IO."""
    if not before or not after:
        return {}
    dt = after["mono"] - before["mono"]
    if dt <= 0:
        return {}
    out: dict = {}
    if "usage_usec" in before and "usage_usec" in after:
        out["ctr_cpu_cores"] = round((after["usage_usec"] - before["usage_usec"]) / 1e6 / dt, 3)
    for kind in ("cpu", "memory", "io"):
        key = f"{kind}_some"
        if key in before and key in after:
            out[f"ctr_{kind}_stall"] = round((after[key] - before[key]) / 1e6 / dt, 3)
    if "pgmajfault" in before and "pgmajfault" in after:
        out["ctr_majflt"] = after["pgmajfault"] - before["pgmajfault"]
    if "swap_bytes" in after:
        out["ctr_swap_mb"] = round(after["swap_bytes"] / 2**20, 1)
    return out


class ContainerWatch:
    """Reads the container's ID from a `docker run --cidfile` file once it appears, then its cgroup."""

    def __init__(self, cidfile: Path):
        self.cidfile = cidfile
        self.directory: Path | None = None

    def snapshot(self) -> dict | None:
        if self.directory is None:
            try:
                cid = self.cidfile.read_text().strip()
            except OSError:
                return None
            if cid:
                self.directory = cgroup_dir(cid)
        return container_snapshot(self.directory)


# --------------------------------------------------------------------------------------------------------------
# Records


def checkout_revision(repo: Path) -> str:
    try:
        rev = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=repo, capture_output=True, text=True,
                             check=True).stdout.strip()
        dirty = subprocess.run(["git", "status", "--porcelain", "--untracked-files=no"], cwd=repo,
                               capture_output=True, text=True, check=True).stdout.strip()
        return rev + ("+dirty" if dirty else "")
    except (OSError, subprocess.CalledProcessError):
        return "unknown"


def describe(record: dict) -> str:
    """One line of conditions for a failed test in the summary."""
    perf = record.get("perf", {})
    parts = []
    if "fps" in perf:
        parts.append(f"server {perf['fps']:.0f} fps (" + (
            f"longest frame {perf['maxms']:.0f} ms at {perf.get('maxat', -1):.0f} s of the test" if perf.get("maxms", -1) >= 0
            else f"min {perf.get('fpsmin', -1):.0f}") + ")")
    if "ratiomin" in perf and "sim" in perf and perf.get("real"):
        parts.append(f"sim/real {perf['sim'] / perf['real']:.2f} (min {perf['ratiomin']:.2f})")
    if "lag" in perf:
        parts.append(f"script delay {perf['lag']:.2f} s")
    if "t0" in perf:
        parts.append(f"started at mission {perf['t0']:.0f} s as test {record.get('position', '?')}")
    if "ctr_cpu_cores" in record:
        parts.append(f"container {record['ctr_cpu_cores']:.2f} cores, CPU wait {record.get('ctr_cpu_stall', 0):.0%}"
                     f", memory wait {record.get('ctr_memory_stall', 0):.0%}")
    if "host_busy_mean" in record:
        parts.append(f"host busy {record['host_busy_mean']:.0%} (max {record.get('host_busy_max', 0):.0%})"
                     f", load {record.get('host_load_max', 0):.0f}, swap-in {record.get('host_swap_in', 0)} pages")
    if "workers_max" in record:
        parts.append(f"{record['workers_max']} harness servers live")
    if record.get("drag_pose"):
        parts.append(f"{record['drag_pose']} soldiers stuck in the pose for dragging a wounded man from mission "
                     f"{record.get('drag_pose_first', -1):.0f} s, so the mission rather than the test failed")
    if record.get("state_changed"):
        parts.append("left changed " + ",".join(record["state_changed"])[:200])
    if record.get("ground_shared"):
        parts.append("on ground earlier tests used: " + ", ".join(
            f"{name.removeprefix('test_')} ({count} cells)" for name, count in record["ground_shared"].items())[:200])
    before, after = perf.get("before"), perf.get("after")
    if before and after:
        parts.append("mission " + "/".join(str(before.get(k, "?")) for k in CENSUS_FIELDS) + " -> "
                     + "/".join(str(after.get(k, "?")) for k in CENSUS_FIELDS) + " " + "/".join(CENSUS_FIELDS))
    return "; ".join(parts) or "no conditions recorded"


def append_history(path: Path, records: list[dict], lock) -> None:
    if not records:
        return
    try:
        path.parent.mkdir(parents=True, exist_ok=True)
        with lock(path.with_suffix(".lock")):
            with path.open("a", encoding="utf-8") as out:
                for rec in records:
                    out.write(json.dumps(rec, sort_keys=True) + "\n")
    except OSError:
        pass


def environment() -> dict:
    load = _read("/proc/loadavg")
    return {"host": os.uname().nodename, "cpus": len(os.sched_getaffinity(0)) if hasattr(os, "sched_getaffinity")
            else os.cpu_count(), "load1_at_start": float(load.split()[0]) if load else None}
