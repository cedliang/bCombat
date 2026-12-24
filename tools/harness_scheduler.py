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
from typing import IO

# Measured ~1.1 GiB per process including HC. Allow for transient startup allocations.
PROCESS_BYTES = int(1.35 * 1024**3)
# Most memory kept free for servers that grow after boot (0.1 to 0.15 GiB each) and for other programs.
# Neither grows with the machine, so a fifth of the memory is too much on a large host.
RESERVE_MAX = 8 * 1024**3


def cpu_ticks():
    fields = Path("/proc/stat").read_text().splitlines()[0].split()
    return sum(map(int, fields[1:9])), int(fields[4])


def _physical_memory():
    mem = {line.split(":")[0]: int(line.split()[1]) * 1024
           for line in Path("/proc/meminfo").read_text().splitlines() if line.startswith(("MemTotal:", "MemAvailable:"))}
    return mem["MemTotal"], mem["MemAvailable"]


def resources():
    cpus = len(os.sched_getaffinity(0))
    total, free = _physical_memory()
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

    def benchmark_workers(self, *, accelerated: bool, client: bool) -> int:
        """Count missions, charging a client as another process. Admission rechecks free RAM."""
        cost = 1 + int(client)
        if accelerated and self.cpus < cost:
            raise RuntimeError("Accelerated benchmark needs one logical CPU per server and client")
        if self.total - self.reserve < cost * PROCESS_BYTES:
            raise RuntimeError("Insufficient RAM for one benchmark mission and host reserve")
        processes = min(self.automatic, self.cpus) if accelerated else self.automatic
        return max(1, processes // cost)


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


@dataclass
class _Ticket:
    worker: IO[str]
    ceiling: IO[str] | None

    def close(self):
        self.worker.close()
        if self.ceiling:
            self.ceiling.close()


class Admission:
    """Each ticket holds a file lock until its server exits. A crash releases the lock."""

    def __init__(self, root=None, *, accelerated=False):
        self.accelerated = accelerated
        self.root = root or state_dir()
        self.lock = self.root / "gate"
        self.last = cpu_ticks()
        self.sampled = time.monotonic()
        self.busy = None

    def _ceiling(self, host):
        # One shared reservation until the last accelerated worker exits, even on a crash.
        # Older checkouts understand [processes, booting]. Reserve their excess live
        # slots, with no pending RAM, even if their CPU affinity or cgroup is wider.
        path = self.root / f"slot-cpu-{host.cpus}"
        if not path.exists():
            physical = Capacity(os.cpu_count() or host.cpus, *_physical_memory())
            path.write_text(json.dumps([max(0, physical.live - host.cpus), False]))
        guard = path.open()
        fcntl.flock(guard, fcntl.LOCK_SH)
        return guard

    def _usage(self):
        return self._limits()[:2]

    def _limits(self):
        live = starting = 0
        ceiling = None
        for path in self.root.glob("slot-*"):
            with path.open() as other:
                try:
                    fcntl.flock(other, fcntl.LOCK_EX | fcntl.LOCK_NB)
                except BlockingIOError:
                    if path.name.startswith("slot-cpu-"):
                        cpus = int(path.name.removeprefix("slot-cpu-"))
                        ceiling = min(ceiling, cpus) if ceiling is not None else cpus
                        continue
                    count, boot = json.load(other)
                    live += count
                    starting += count if boot else 0
                else:
                    path.unlink()
        return live, starting, ceiling

    def ready(self, ticket):
        with exclusive(self.lock):
            worker = ticket.worker
            worker.seek(0)
            count, _ = json.load(worker)
            worker.seek(0)
            json.dump([count, False], worker)
            worker.truncate()
            worker.flush()

    def release(self, ticket):
        with exclusive(self.lock):
            Path(ticket.worker.name).unlink(missing_ok=True)
            ticket.close()
            if ticket.ceiling:
                self._limits()  # Retire the shared reservation on the last release.

    def acquire(self, costs):
        """Reserve an entire pair atomically. Queueing consumes no shard timeout."""
        needed = sum(costs)
        since = time.monotonic()
        while True:
            now = time.monotonic()
            if self.busy is None and now - self.sampled < 0.25:
                time.sleep(0.25 - (now - self.sampled))
                continue
            if self.busy is None or now - self.sampled >= 0.5:
                total, idle = cpu_ticks()
                self.busy = idle - self.last[1] < (total - self.last[0]) * 0.3
                self.last = total, idle
                self.sampled = now
            with exclusive(self.lock):
                host = Capacity(*resources())
                live, starting, ceiling = self._limits()
                if self.accelerated:
                    if live:
                        since = now  # Time spent behind other workers isn't host starvation.
                    if needed > host.cpus:
                        raise RuntimeError("Accelerated group needs one logical CPU per server and client")
                    ceiling = min(host.cpus, ceiling) if ceiling is not None else host.cpus
                # Count pending allocations before they appear in MemAvailable.
                memory_ok = host.available - (needed + starting) * PROCESS_BYTES >= host.reserve
                slots_ok = live + needed <= max(needed, host.live)
                if ceiling is not None:
                    slots_ok = slots_ok and live + needed <= ceiling
                boot_ok = starting + needed <= max(needed, host.cpus)
                if not live and not memory_ok and now - since > 10:
                    raise RuntimeError("Insufficient available RAM for the next server(s) and host reserve")
                if self.accelerated and not live and self.busy and now - since > 10:
                    raise RuntimeError("Host too busy for an accelerated benchmark")
                cpu_ok = not self.busy or (not self.accelerated and not live and now - since >= 3)
                if slots_ok and boot_ok and memory_ok and cpu_ok:
                    tickets = []
                    for count in costs:
                        ticket = tempfile.NamedTemporaryFile("w+", dir=self.root, prefix="slot-", delete=False)
                        fcntl.flock(ticket, fcntl.LOCK_EX)
                        json.dump([count, True], ticket)
                        ticket.flush()
                        tickets.append(_Ticket(ticket, self._ceiling(host) if self.accelerated else None))
                    return tickets
            time.sleep(0.2)
