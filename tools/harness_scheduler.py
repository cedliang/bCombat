"""Linux resource admission shared by local bCombat invocations, including worktrees."""
from __future__ import annotations

import fcntl
import json
import os
import tempfile
import time
from contextlib import contextmanager
from dataclasses import dataclass
from pathlib import Path

# Measured ~1.1 GiB per process including HC. Allow for transient startup allocations.
PROCESS_BYTES = int(1.35 * 1024**3)
# Most memory kept free for servers that grow after boot (0.1 to 0.15 GiB each) and for other programs.
# Neither grows with the machine, so a fifth of the memory is too much on a large host.
RESERVE_MAX = 8 * 1024**3


def cpu_ticks():
    fields = Path("/proc/stat").read_text().splitlines()[0].split()
    return sum(map(int, fields[1:9])), int(fields[4])


def resources():
    cpus = len(os.sched_getaffinity(0))
    mem = {line.split(":")[0]: int(line.split()[1]) * 1024
           for line in Path("/proc/meminfo").read_text().splitlines() if line.startswith(("MemTotal:", "MemAvailable:"))}
    total, free = mem["MemTotal"], mem["MemAvailable"]
    # Respect cgroup v2 quotas even when /proc describes the entire host.
    root = Path("/sys/fs/cgroup")
    for line in Path("/proc/self/cgroup").read_text().splitlines():
        if not line.startswith("0::"):
            continue
        group = (root / line[3:].lstrip("/")).resolve()
        if not group.is_relative_to(root):
            group = root
        while group.is_relative_to(root):
            try:
                quota, period = (group / "cpu.max").read_text().split()
                if quota != "max":
                    cpus = min(cpus, max(1, int(quota) // int(period)))
            except OSError:
                pass
            try:
                limit = (group / "memory.max").read_text().strip()
                if limit != "max":
                    total = min(total, int(limit))
                    free = min(free, int(limit) - int((group / "memory.current").read_text()))
            except OSError:
                pass
            group = group.parent
    return cpus, total, free


@dataclass(frozen=True)
class Capacity:
    cpus: int
    total: int
    available: int

    @property
    def reserve(self):
        return min(self.total // 5, RESERVE_MAX)

    @property
    def live(self):
        return max(1, min(self.cpus * 5 // 2, (self.total - self.reserve) // PROCESS_BYTES))

    @property
    def automatic(self):
        return max(1, min(self.live, (self.available - self.reserve) // PROCESS_BYTES))


def state_dir():
    path = Path("/tmp") / f"bcombat-workers-{os.getuid()}"
    path.mkdir(mode=0o700, exist_ok=True)
    if path.is_symlink() or path.stat().st_uid != os.getuid() or path.stat().st_mode & 0o077:
        raise RuntimeError(f"Unsafe worker state directory {path}")
    return path


@contextmanager
def exclusive(path):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        yield


class Machine:
    """What admission reads from the host. Tests pass one of their own."""

    now = staticmethod(time.monotonic)
    sleep = staticmethod(time.sleep)

    def resources(self):
        return resources()

    def ticks(self):
        return cpu_ticks()


class Admission:
    """Each ticket holds a file lock until its server exits. A crash releases the lock."""

    def __init__(self, root=None, machine=None):
        self.root = root or state_dir()
        self.machine = machine or Machine()
        self.lock = self.root / "gate"
        self.last = self.machine.ticks()
        self.sampled = self.machine.now()
        self.busy = None

    def _usage(self):
        live = starting = 0
        for path in self.root.glob("slot-*"):
            with path.open() as other:
                try:
                    fcntl.flock(other, fcntl.LOCK_EX | fcntl.LOCK_NB)
                except BlockingIOError:
                    count, boot = json.load(other)
                    live += count
                    starting += count if boot else 0
                else:
                    path.unlink()
        return live, starting

    def ready(self, ticket):
        with exclusive(self.lock):
            ticket.seek(0)
            count, _ = json.load(ticket)
            ticket.seek(0)
            json.dump([count, False], ticket)
            ticket.truncate()
            ticket.flush()

    def release(self, ticket):
        with exclusive(self.lock):
            Path(ticket.name).unlink(missing_ok=True)
            ticket.close()

    def acquire(self, costs):
        """Reserve an entire pair atomically. Queueing consumes no shard timeout."""
        needed = sum(costs)
        since = self.machine.now()
        while True:
            now = self.machine.now()
            if self.busy is None and now - self.sampled < 0.25:
                self.machine.sleep(0.25 - (now - self.sampled))
                continue
            if self.busy is None or now - self.sampled >= 0.5:
                total, idle = self.machine.ticks()
                self.busy = idle - self.last[1] < (total - self.last[0]) * 0.3
                self.last = total, idle
                self.sampled = now
            with exclusive(self.lock):
                host = Capacity(*self.machine.resources())
                live, starting = self._usage()
                # Count pending allocations before they appear in MemAvailable.
                memory_ok = host.available - (needed + starting) * PROCESS_BYTES >= host.reserve
                slots_ok = live + needed <= max(needed, host.live)
                boot_ok = starting + needed <= max(needed, host.cpus)
                if not live and not memory_ok and now - since > 10:
                    raise RuntimeError("Insufficient available RAM for the next server(s) and host reserve")
                if slots_ok and boot_ok and memory_ok and (not self.busy or not live and now - since >= 3):
                    tickets = []
                    for count in costs:
                        ticket = tempfile.NamedTemporaryFile("w+", dir=self.root, prefix="slot-", delete=False)
                        fcntl.flock(ticket, fcntl.LOCK_EX)
                        json.dump([count, True], ticket)
                        ticket.flush()
                        tickets.append(ticket)
                    return tickets
            self.machine.sleep(0.2)
