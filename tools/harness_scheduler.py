"""Who may start an Arma server now: one queue for every bCombat checkout of a user on a Linux host.

A server, or a server with its Headless Client, starts once it holds a ticket. `Admission.acquire` waits for its turn and
for room, `ready` says that the server is up, `release` gives the place back. Every run_tests.py command and every probe
that calls its `dispatch` does this by itself. tools/arma_queue.py does it for other commands and shows the queue.

On disk, in /tmp/bcombat-workers-<uid>. Checkouts of different age share these files, so the first two never change:

    gate      locked while anyone reads or changes the rest
    slot-*    a ticket, [processes, booting] and nothing else, locked by its holder for life. Unlocked means abandoned
    line/     unknown to checkouts from before this queue, which never look here
      wait-*  a request in the line, locked by its waiter
      later-* the same from a background run. Checkouts from before that class do not look for it and never wait behind it
      about-* who holds the ticket of that name and what it is expected to take
      turn-*  a command of an older checkout that has had its turn; its harness takes slots by the old rule
      sub-*   a server started inside a place held for a whole command, already counted by that place's slot
      pulse   CPU readings of the last seconds, so that a new arrival need not measure first
      swapped what running servers have in swap, read every few seconds by whoever looks first

The objects in line/ may gain keys. Readers ignore what they do not know and do without what is missing. The order of the
line is a courtesy between versions; room is checked again under the gate by whoever starts something.

The log, the learned costs and the limits set by hand are kept in ~/.local/state/bcombat-arma, which survives a restart.
"""
from __future__ import annotations

import fcntl
import json
import os
import sys
import tempfile
import time
import uuid
from contextlib import contextmanager
from dataclasses import dataclass, field, fields, replace
from pathlib import Path
from statistics import median

ROOT = Path(__file__).resolve().parents[1]
QUEUES_ITSELF = True  # tools/arma_queue.py looks for this word to tell a checkout's age.
GIB = 1024**3
# What a server process may take before this host has run three. Measured 1.1 to 1.25 GiB, the client included.
PROCESS_BYTES = int(1.35 * GIB)
# Most memory kept free for servers that grow after boot (0.1 to 0.15 GiB each) and for other programs.
# Neither grows with the machine, so a fifth of the memory is too much on a large host.
RESERVE_MAX = 8 * GIB
# CPUs a process may take while it boots, before this host has shown its own figure. Measured 0.9 to 2.
PROCESS_CORES = 1.5
# Seconds until a load shows in the averages admission works with. The kernel's shortest pressure average is this long.
WINDOW = 10.0
# The first in line keeps checkouts from before this queue out once it has waited this long. They cannot see the line.
PLACE_AFTER = 60.0
# A waiter that has not looked for this long is passed over until it looks again.
SILENT_AFTER = 30.0
# Without memory for one server on an otherwise empty queue, give up after this long.
HOPELESS_AFTER = 60.0
# Seconds one reading of the servers' swapped pages serves everybody. It looks at every process of the machine.
SWAP_EVERY = 5.0
LOG_BYTES = 16 * 1024**2


class Cancelled(RuntimeError):
    """The run was stopped from outside while it waited or while its servers were up."""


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
    process: int = PROCESS_BYTES

    @property
    def reserve(self):
        return min(self.total // 5, RESERVE_MAX)

    @property
    def most(self):
        """The number checkouts from before the queue stop at. A run that is alone takes this many places to keep them out.
        Admission counts no processes: a cheap server and a fight are told apart by what their kind has cost."""
        return max(1, self.cpus * 5 // 2)

    @property
    def live(self):
        """Server processes the memory would hold if nothing else needed any."""
        return max(1, (self.total - self.reserve) // self.process)

    @property
    def spare(self):
        """Processes a background run leaves room for, so that an ordinary command finds a place without waiting for an end.
        On 32 CPUs that is a server with its client, or the two sides of a comparison."""
        return max(1, self.cpus // 16)

    @property
    def automatic(self):
        """How many missions to share work out over, before anything is known of their cost."""
        return max(1, min(self.most, (self.available - self.reserve) // self.process))


def private_dir(path):
    path.mkdir(mode=0o700, parents=True, exist_ok=True)
    if path.is_symlink() or path.stat().st_uid != os.getuid() or path.stat().st_mode & 0o077:
        raise RuntimeError(f"Unsafe worker state directory {path}")
    return path


def state_dir():
    """Shared by every checkout of this user. BCOMBAT_ARMA_DIR moves it, for trying the queue out beside the real one."""
    return private_dir(Path(os.environ.get("BCOMBAT_ARMA_DIR") or Path("/tmp") / f"bcombat-workers-{os.getuid()}"))


def record_dir():
    """The log, the learned costs and the limits set by hand. Beside the tickets if the home directory is closed."""
    if not os.environ.get("BCOMBAT_ARMA_DIR"):
        path = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state") / "bcombat-arma"
        try:
            path.mkdir(mode=0o700, parents=True, exist_ok=True)
            if os.access(path, os.W_OK):
                return path
        except OSError:
            pass
    return private_dir(state_dir() / "records")


def host_capacity():
    """What the machine holds, with a server's memory as this host has shown it."""
    return Capacity(*resources(), process=Costs(read_json(record_dir() / "costs.json")).memory())


@contextmanager
def exclusive(path):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        yield


def read_json(path, default=None):
    try:
        return json.loads(Path(path).read_text())
    except (OSError, ValueError):
        return default


def write_json(path, value):
    draft = path.with_name(f"{path.name}.{os.getpid()}.new")
    draft.write_text(json.dumps(value))
    draft.replace(path)


def checkout_of(path):
    """The checkout a path lies in, which stands for the session working there."""
    here = Path(path)
    for folder in (here, *here.parents):
        if (folder / "tools/run_tests.py").is_file():
            return str(folder)
    return str(here)


def short(text, length=70):
    text = " ".join(str(text).split())
    return text if len(text) <= length else text[:length - 1] + "…"


# ----------------------------------------------------------------------------------------------------------------------
# What the machine says


def arma_processes(proc=Path("/proc")):
    """The /proc folders of the Arma servers and clients this user can see, whoever started them.

    By the program they were started as. The server renames itself: on 2.22 `comm` says rvMain, and docker and bash
    carry arma3server_x64 further along their own command lines."""
    for folder in Path(proc).glob("[0-9]*"):
        try:
            program = (folder / "cmdline").read_bytes().partition(b"\0")[0]
        except OSError:
            continue
        if program.rpartition(b"/")[2] == b"arma3server_x64":
            yield folder


class Machine:
    """What admission reads from the host. Tests pass one of their own."""

    now = staticmethod(time.time)
    sleep = staticmethod(time.sleep)
    proc, block = Path("/proc"), Path("/sys/block")

    def resources(self):
        return resources()

    def ticks(self):
        """CPU time so far, all of it and the idle part. Waiting for a disk leaves a CPU free."""
        ticks = list(map(int, Path("/proc/stat").read_text().splitlines()[0].split()[1:9]))
        return sum(ticks), ticks[3] + ticks[4]

    def pressure(self, kind):
        """Share of the last ten seconds in which some task waited for `kind`. None where the kernel does not say."""
        try:
            return float(Path(f"/proc/pressure/{kind}").read_text().split()[1].partition("=")[2]) / 100
        except (OSError, ValueError, IndexError):
            return None

    def swapped(self):
        """(bytes that running Arma servers have in swap, share of swapped bytes that swap itself keeps in memory).

        Compressed swap is memory: zram, or zswap in front of a disk. A page there still takes a third or so of its size,
        and all of it again once it is needed. On a disk it takes nothing until then."""
        servers = kept = 0
        try:
            memory = {k: int(v.split()[0]) * 1024 for k, _, v in
                      (line.partition(":") for line in (self.proc / "meminfo").read_text().splitlines()) if v.split()}
            used = memory.get("SwapTotal", 0) - memory.get("SwapFree", 0)
            if used <= 0:
                return 0, 0.0
            kept = memory.get("Zswap", 0)
            for line in (self.proc / "swaps").read_text().splitlines()[1:]:
                name = Path(line.split()[0]).name
                if name.startswith("zram"):
                    kept += int((self.block / name / "mm_stat").read_text().split()[2])
        except (OSError, ValueError, IndexError):
            return 0, 0.0
        for folder in arma_processes(self.proc):
            try:
                servers += next(int(line.split()[1]) * 1024 for line in (folder / "status").read_text().splitlines()
                                if line.startswith("VmSwap:"))
            except (OSError, ValueError, IndexError, StopIteration):
                continue
        return servers, min(1.0, kept / used)

    def holders(self):
        """Which process holds the lock on which file, by inode. This names holders whatever version they run."""
        out = {}
        try:
            for line in Path("/proc/locks").read_text().splitlines():
                parts = line.split()
                if "->" not in parts and parts[1] == "FLOCK":
                    out[int(parts[5].rpartition(":")[2])] = int(parts[4])
        except (OSError, ValueError, IndexError):
            pass
        return out

    def process(self, pid):
        """(checkout, command line) of a process."""
        try:
            command = Path(f"/proc/{pid}/cmdline").read_bytes().replace(b"\0", b" ").decode(errors="replace").strip()
            return checkout_of(os.readlink(f"/proc/{pid}/cwd")), command
        except OSError:
            return "", ""

    def arma_processes(self):
        """(how many, memory in bytes) of the Arma server processes this user can see, whoever started them."""
        count = pages = 0
        for folder in arma_processes(self.proc):
            try:
                count, pages = count + 1, pages + int((folder / "statm").read_text().split()[1])
            except (OSError, ValueError, IndexError):
                continue
        return count, pages * os.sysconf("SC_PAGE_SIZE")


@dataclass(frozen=True)
class Reading:
    """The machine at one look. `busy` is CPUs in use over up to ten seconds. `owed` is memory that running servers will want
    back from swap: the machine calls it available, and it is not."""
    capacity: Capacity
    busy: float | None = None
    pressure: float | None = None
    memory_pressure: float | None = None
    owed: int = 0


@dataclass(frozen=True)
class Limits:
    """How full the machine may get. Shares, which mean the same on any host. `arma_queue.py limits` changes them.

    Tests fail no more often than on a quiet host up to 10% CPU pressure, hardly more up to 20%, and more than twice as often
    above (docs/plans/run_queue.md). On 32 CPUs 15% is about 60% of them busy, 5% about 40%."""
    cpu_share: float = 0.70
    pressure: float = 0.15
    servers: int | None = None
    reserve_gib: float | None = None

    BLIND_SHARE = 0.55  # the CPU share where the kernel reports no pressure

    def quiet(self):
        return replace(self, cpu_share=min(self.cpu_share, 0.40), pressure=min(self.pressure, 0.05))

    @classmethod
    def load(cls, path):
        kept = read_json(path, {})
        known = {f.name for f in fields(cls)}
        return cls(**{k: v for k, v in kept.items() if k in known and type(v) in (int, float)}
                   if isinstance(kept, dict) else {})


class Costs:
    """What servers took on this host. Each finished one leaves a line; the recent ones say what to expect."""

    KEEP, RECENT, ENOUGH = 300, 20, 3

    def __init__(self, seen=()):
        self.seen = [one for one in seen if isinstance(one, dict)] if isinstance(seen, (list, tuple)) else []

    def _recent(self, what, **match):
        out = []
        for one in reversed(self.seen):
            if type(one.get(what)) in (int, float) and all(one.get(k) == v for k, v in match.items()):
                out.append(one[what])
                if len(out) == self.RECENT:
                    break
        return out

    def memory(self, world="VR", kind=None):
        """Bytes per process: the largest of the recent ones of this kind, or of the world while the kind is new, and a little."""
        for match in ({"kind": kind, "world": world}, {"world": world})[kind is None:]:
            seen = self._recent("gib", **match)
            if len(seen) >= self.ENOUGH:
                return int(max(seen) * 1.05 * GIB)
        return PROCESS_BYTES

    def shown_boot(self, processes):
        """CPUs a server and its client take while they boot, or 0 until this host has shown it."""
        boots = self._recent("boot_cores", servers=processes)
        return round(median(boots), 2) if len(boots) >= self.ENOUGH else 0.0

    def boot_cores(self, processes):
        return self.shown_boot(processes) or PROCESS_CORES * processes

    def cores(self, kind, processes):
        """CPUs a server and its client take at their busiest: booting, or in this kind of run if that is more."""
        own = self._recent("cores", kind=kind, servers=processes)
        return round(max(self.boot_cores(processes), median(own) if own else 0), 2)

    def mean_cores(self, kind, processes):
        """CPUs they take on average once they are up, or None for a kind this host has not run."""
        own = self._recent("mean", kind=kind, servers=processes)
        return round(median(own), 2) if own else None

    def kinds(self):
        """(kind, processes, world) of what ran here lately, newest first."""
        return list(dict.fromkeys((one["kind"], one.get("servers", 1), one.get("world", "VR"))
                                  for one in reversed(self.seen) if one.get("kind")))

    def learned(self, one):
        """The list with one more server in it. Each kind keeps its recent ones, so that a day of one kind forgets no other."""
        kept, count = [], {}
        for old in reversed([*self.seen, one]):
            key = old.get("kind"), old.get("servers"), old.get("world")
            count[key] = count.get(key, 0) + 1
            if count[key] <= self.RECENT:
                kept.append(old)
        return kept[:self.KEEP][::-1]

    def boot_limit(self):
        """Seconds after which a ticket that still says it is booting no longer reserves anything."""
        boots = self._recent("boot")
        return min(300.0, max(45.0, 3 * max(boots))) if len(boots) >= self.ENOUGH else 120.0


# ----------------------------------------------------------------------------------------------------------------------
# Tickets


@dataclass
class Ticket:
    """One place taken: a slot, or the turn of a command from an older checkout."""
    name: str
    count: int
    booting: bool
    since: float  # when it became what it is: taken, or up
    about: dict = field(default_factory=dict)
    subs: list = field(default_factory=list)

    @property
    def placeholder(self):
        return self.name.startswith("slot-place-")

    @property
    def alone(self):
        return bool(self.about.get("alone"))

    @property
    def session(self):
        return self.about.get("session", "")

    def coming(self, now, boot_limit):
        """(processes whose memory is not taken yet, CPUs that the averages do not show yet)."""
        if self.placeholder or self.alone and not self.subs:
            return 0, 0.0
        booting = self.booting and now - self.since < boot_limit
        cores = self.about.get("cores", self.count * PROCESS_CORES)
        # The averages have seen as much of its boot as they are long. Booked in full as well, a run of short missions
        # would count twice and fill a quarter of the machine.
        seen = self.about.get("boot_cores", 0.0) * min(1.0, max(0.0, now - self.about.get("since", now)) / WINDOW)
        if self.subs:
            # Those started inside, and the rest of the place, or two half-started groups could each wait for the other.
            both = [one.coming(now, boot_limit) for one in self.subs]
            left = max(0, self.count - sum(one.count for one in self.subs)) if booting else 0
            return sum(p for p, _ in both) + left, sum(c for _, c in both) + left * cores / max(1, self.count)
        new = booting or not self.booting and now - self.since < WINDOW
        return self.count if booting else 0, max(0.0, cores - seen) if new else 0.0

    def usual(self):
        """CPUs it takes on average once up, as its kind has shown, whether or not it does at this moment. 0 if unknown."""
        if self.subs:
            return sum(one.usual() for one in self.subs)
        return 0.0 if self.booting or self.placeholder else self.about.get("mean") or 0.0


def who(about):
    return short(f"{Path(about.get('session') or '?').name}: {about.get('label') or 'unknown command'}", 90)


def blocked(need, cores, memory, host, tickets, limits, costs, now, *, waited=0.0, alone=False, cpu=True):
    """Why `need` processes cannot start now, as (short word, sentence), or None if there is room."""
    others = [t for t in tickets if not t.placeholder]
    taken = next((t for t in others if t.alone), None)
    if taken:
        return "alone", f"{who(taken.about)} has the machine to itself"
    live = sum(t.count for t in others)
    if limits.servers == 0:
        return "paused", "the queue is paused (arma_queue.py limits --clear)"
    if alone and live:
        return "empty", f"waits for {live} server process{'es' * (live > 1)} to end"
    if limits.servers is not None and live and live + need > limits.servers:
        return "servers", f"{live} server processes hold a place, {limits.servers} may"
    boot_limit = costs.boot_limit()
    coming = [t.coming(now, boot_limit) for t in others]
    booked = sum(processes * t.about.get("memory", memory) for t, (processes, _) in zip(others, coming))
    reserve = host.capacity.reserve if limits.reserve_gib is None else limits.reserve_gib * GIB
    free = host.capacity.available - booked - reserve - host.owed
    if need * memory > free:
        return "memory", (f"needs {need * memory / GIB:.1f} GiB and {max(0, free) / GIB:.1f} are free, beyond {reserve / GIB:.1f}"
                          f" kept back and {booked / GIB:.1f} that booting servers will take"
                          + (f". Running servers have pages in swap that will need {host.owed / GIB:.1f}" if host.owed >= GIB / 10 else ""))
    if live and (host.memory_pressure or 0) >= 0.10:
        return "memory", f"programs waited for memory in {host.memory_pressure:.0%} of the last ten seconds"
    if not cpu or not live and waited >= 3:
        return None  # The first server starts even on a busy machine, or nothing ever would.
    if host.busy is None:
        return "measuring", "reads how busy the machine is"
    share = limits.cpu_share if host.pressure is not None else min(limits.cpu_share, limits.BLIND_SHARE)
    room, new = share * host.capacity.cpus, sum(c for _, c in coming)
    # A fight takes little until the squads meet. Counted by the moment alone, a second wave would start on top of the first.
    busy = max(host.busy, sum(t.usual() for t in others))
    if busy + new + cores > room:
        return "cpu", (f"needs {cores:.1f} CPUs. {busy:.1f} are in use or soon will be and new servers will take {new:.1f}, of "
                       f"{room:.1f} that may be filled")
    if host.pressure is not None and host.pressure >= limits.pressure:
        return "pressure", (f"programs waited for a CPU in {host.pressure:.0%} of the last ten seconds, "
                            f"{limits.pressure:.0%} is the limit")
    return None


class Request:
    """One wait for a group of servers that start together."""

    def __init__(self, gate, costs, *, kind="", world="VR", alone=False, turn=False, older=False):
        self.gate, self.costs, self.kind, self.world = gate, list(costs), kind, world
        self.alone, self.turn, self.older = alone, turn, older
        self.need = sum(self.costs)
        self.asked = self.looked = gate.machine.now()
        self.first_since = None
        self.why, self.detail = "", ""
        self.waited_for = {}
        self.file = self.place = None

    def entry(self, now):
        # Keep the same sort key across checkouts. Each group joins when it asks.
        return {**self.gate.about(), "arrived": self.asked, "asked": self.asked, "seen": now, "need": self.need,
                "kind": self.kind, "why": self.why, "detail": self.detail, "alone": self.alone,
                "place": self.place is not None}

    def look(self):
        """Tickets if the turn has come and there is room, else None with the reason in `why` and `detail`."""
        gate, now = self.gate, self.gate.machine.now()
        with exclusive(gate.lock):
            if self.why:
                self.waited_for[self.why] = self.waited_for.get(self.why, 0) + now - self.looked
            self.looked = now
            costs, tickets = gate.costs(), gate.tickets()
            reading = gate.reading(now, costs)
            limits = Limits.load(gate.records / "limits.json")
            cores = [costs.cores(self.kind, n) for n in self.costs]
            memory = costs.memory(self.world, self.kind)
            if gate.quiet or any(t.about.get("quiet") for t in tickets):
                limits = limits.quiet()
            hold = gate.held(tickets)
            ahead = [] if hold else gate.ahead(self, tickets, now)
            if ahead:
                verdict = "line", f"{len(ahead)} ahead, first {who(ahead[0])}"
                self.first_since = None
                self._drop_place()
            else:
                self.first_since = now if self.first_since is None else self.first_since
                if hold:
                    # The command has had its turn. Its servers share the place it holds, and memory must still be there.
                    inside = sum(t.count for t in hold.subs)
                    others = [t for t in tickets if t is not hold] + hold.subs
                    verdict = ("held", f"the command's own servers fill the {hold.count} it holds") \
                        if not hold.alone and inside and inside + self.need > hold.count else \
                        blocked(self.need, sum(cores), memory, reading, others, limits, costs, now,
                                waited=now - self.asked, cpu=hold.alone)
                else:
                    verdict = blocked(self.need, sum(cores), memory, reading, tickets, limits, costs, now,
                                      waited=now - self.asked, alone=self.alone)
                    if verdict is None and gate.background and any(not t.placeholder for t in tickets):
                        spare = reading.capacity.spare
                        less = blocked(self.need + spare, sum(cores) + costs.boot_cores(1) * spare, memory, reading, tickets,
                                       limits, costs, now)
                        if less:
                            verdict = "spare", (f"a background run leaves room for {spare} more server process{'es' * (spare > 1)}. "
                                                f"Counting {'them' if spare > 1 else 'it'}: {less[1]}")
            if verdict is None:
                return self._admit(now, hold, cores, memory, reading, tickets, costs)
            self.why, self.detail = verdict
            if not ahead and not hold and not self.place and not gate.background and \
                    (self.alone or now - self.first_since >= PLACE_AFTER):
                self._take_place(reading)
            if not self.file:
                self.file = gate.create("later-" if gate.background else "wait-", folder=gate.line)
                gate.log(now, "wait", servers=self.need, kind=self.kind, why=self.why)
            self._write(now)
            alive = any(not t.placeholder for t in tickets)
        if self.why == "memory" and not alive and now - self.first_since >= HOPELESS_AFTER:
            raise RuntimeError(f"No memory for an Arma server, and no other is up that could end: {self.detail}")
        return None

    def _write(self, now):
        self.file.seek(0)
        json.dump(self.entry(now), self.file)
        self.file.truncate()
        self.file.flush()

    def _take_place(self, reading):
        # Counted as a booting server by checkouts that cannot see the line, and by nobody else.
        count = reading.capacity.most if self.alone else self.need
        self.place = self.gate.create("slot-place-", [count, not self.alone])

    def _drop_place(self):
        if self.place:
            self.gate.remove(self.place)
            self.place = None

    def _admit(self, now, hold, cores, memory, reading, tickets, costs):
        gate, out = self.gate, []
        for count, take in zip(self.costs, cores):
            about = {**gate.about(), "since": now, "servers": count, "cores": take, "memory": memory, "kind": self.kind,
                     "boot_cores": costs.shown_boot(count), "mean": costs.mean_cores(self.kind, count),
                     "world": self.world, "alone": self.alone, "quiet": gate.quiet}
            if hold:
                ticket = gate.create("sub-", [count, True], {**about, "hold": hold.name}, folder=gate.line)
            elif self.turn:
                ticket = gate.create("turn-", [count, True], about, folder=gate.line)
            elif self.alone:
                # The count keeps older checkouts out. It would also keep out a command that is one of them.
                ticket = gate.create("slot-", [0 if self.older else reading.capacity.most, False], about)
            else:
                ticket = gate.create("slot-", [count, True], about)
            out.append(ticket)
        self.close()
        up = sum(t.count for t in tickets if not t.placeholder and not t.alone)
        gate.log(now, "start", servers=self.need, kind=self.kind, waited=round(now - self.asked, 1),
                 waited_for={k: round(v, 1) for k, v in self.waited_for.items()}, up=up, turn=self.turn, alone=self.alone,
                 inside=bool(hold), background=gate.background, tickets={Path(t.name).name: n for t, n in zip(out, self.costs)})
        return out

    def close(self):
        self._drop_place()
        if self.file:
            self.gate.remove(self.file)
            self.file = None


class Admission:
    """One run's dealings with the queue. A ticket holds a file lock until its server exits; a crash releases it."""

    def __init__(self, root=None, machine=None, *, session=None, label=None):
        self.root = Path(root) if root else state_dir()
        self.records = private_dir(self.root / "records") if root else record_dir()
        self.line = private_dir(self.root / "line")
        self.lock = self.root / "gate"
        self.machine = machine or Machine()
        self.run = uuid.uuid4().hex[:8]
        self.session = session or os.environ.get("BCOMBAT_ARMA_SESSION") or str(ROOT)
        self.label = short(label or os.environ.get("BCOMBAT_ARMA_LABEL") or
                           " ".join([Path(sys.argv[0]).name, *sys.argv[1:]]), 200)
        self.quiet = os.environ.get("BCOMBAT_ARMA_QUIET") == "1"
        # Takes room only while nobody else waits for it. Each of its servers asks anew, so an ordinary run is next at the
        # latest when one of them ends.
        self.background = os.environ.get("BCOMBAT_ARMA_BACKGROUND") == "1"
        self.hold = os.environ.get("BCOMBAT_ARMA_HOLD", "")

    # Asking and giving back ---------------------------------------------------------------------------------------------

    def acquire(self, costs, *, kind="", world="VR", cancel=None, **mode):
        """Wait for the turn and the room of a group that starts together, and return one ticket for each of `costs`.
        Setting the event `cancel` ends the waiting.

        A cost is the processes of one ticket: 1 for a server, 2 with a Headless Client. Waiting consumes no shard timeout.
        Do not keep a ticket that ends only once another is granted: two such programs would wait for each other for ever.
        `arma_queue.py run --servers N` holds the whole number from the start."""
        if self.background and (self.quiet or mode.get("alone")):
            raise RuntimeError("A background run gives way to the others, so it cannot hold them back: not with quiet, alone or "
                               "twice the speed")
        request = Request(self, costs, kind=kind, world=world, **mode)
        try:
            while True:
                if cancel and cancel.is_set():
                    raise Cancelled("The run was stopped while it waited")
                tickets = request.look()
                if tickets:
                    return tickets
                self.machine.sleep(1.0 if request.why == "line" else 0.5)
        finally:
            request.close()

    def boot_limit(self):
        return self.costs().boot_limit()

    def ready(self, ticket):
        """The server is up: its memory is taken and shows, so the ticket stops reserving it."""
        with exclusive(self.lock):
            if ticket.closed:
                return
            ticket.seek(0)
            count, booting = json.load(ticket)
            if not booting:
                return
            ticket.seek(0)
            json.dump([count, False], ticket)
            ticket.truncate()
            ticket.flush()
            path = self._about_path(Path(ticket.name).name)
            write_json(path, {**(read_json(path) or {}), "up": self.machine.now()})

    def release(self, ticket, **took):
        """Give the place back. `took` is what the server used, from which the next ones are judged: gib and cores for
        the container, boot and boot_cpu in seconds, and anything else worth logging."""
        with exclusive(self.lock):
            if ticket.closed:
                return
            now, about = self.machine.now(), read_json(self._about_path(Path(ticket.name).name)) or {}
            self.remove(ticket)
            count = about.get("servers", 1)
            took = {k: v for k, v in took.items() if v is not None}
            self.log(now, "end", ticket=Path(ticket.name).name, servers=count, kind=about.get("kind", ""),
                     held=round(now - about.get("since", now), 1), **took)
            if took.get("boot"):
                up = now - about.get("since", now) - took["boot"]
                learned = {"kind": about.get("kind", ""), "world": about.get("world", "VR"), "servers": count,
                           "mean": round(max(0.0, took["cpu_s"] - took["boot_cpu"]) / up, 2)
                           if up >= WINDOW and took.get("cpu_s") and took.get("boot_cpu") else None,
                           "boot": took["boot"], "cores": took.get("cores"),
                           "gib": round(took["gib"] / count, 3) if took.get("gib") else None,
                           "boot_cores": round(took["boot_cpu"] / took["boot"], 2) if took.get("boot_cpu") else None}
                path = self.records / "costs.json"
                write_json(path, Costs(read_json(path)).learned(learned))

    # The files ----------------------------------------------------------------------------------------------------------

    def about(self):
        return {"session": self.session, "run": self.run, "label": self.label, "pid": os.getpid(), "quiet": self.quiet,
                "background": self.background}

    def _about_path(self, name):
        return self.line / f"about-{name}"

    def create(self, prefix, value=None, about=None, *, folder=None):
        """A locked file. Call with the gate held."""
        made = tempfile.NamedTemporaryFile("w+", dir=folder or self.root, prefix=prefix, delete=False)
        fcntl.flock(made, fcntl.LOCK_EX)
        if value is not None:
            json.dump(value, made)
            made.flush()
        if about is not None:
            write_json(self._about_path(Path(made.name).name), about)
        return made

    def remove(self, made):
        Path(made.name).unlink(missing_ok=True)
        self._about_path(Path(made.name).name).unlink(missing_ok=True)
        made.close()

    def _locked(self, paths, tidy):
        """(path, text, status) of the files whose owner is alive. The others are cleared away."""
        for path in sorted(paths):
            try:
                with path.open() as other:
                    try:
                        fcntl.flock(other, fcntl.LOCK_EX | fcntl.LOCK_NB)
                    except BlockingIOError:
                        yield path, other.read(), os.fstat(other.fileno())
                    else:
                        if tidy:
                            path.unlink(missing_ok=True)
                            self._about_path(path.name).unlink(missing_ok=True)
            except FileNotFoundError:
                continue

    def tickets(self, tidy=True):
        """Every place taken, whichever version of the harness took it."""
        out, inside, holders = [], [], None
        for path, text, status in self._locked([*self.root.glob("slot-*"), *self.line.glob("sub-*"),
                                                *self.line.glob("turn-*")], tidy):
            try:
                count, booting = json.loads(text)
            except (ValueError, TypeError):
                count, booting = 1, False
            about = read_json(self._about_path(path.name))
            since = status.st_mtime
            if about:
                since = about.get("since" if booting else "up", about.get("since", since))
            else:
                holders = self.machine.holders() if holders is None else holders
                session, command = self.machine.process(holders.get(status.st_ino, 0))
                about = {"session": session, "label": command, "pid": holders.get(status.st_ino), "old": True}
            ticket = Ticket(path.name, count, bool(booting), since, about)
            (inside if path.name.startswith("sub-") else out).append(ticket)
        for one in out:
            one.subs = [t for t in inside if t.about.get("hold") == one.name]
        if tidy:  # An older checkout clears an abandoned slot without knowing of the file beside it.
            for path in self.line.glob("about-*"):
                name = path.name.removeprefix("about-")
                if not (self.root / name).exists() and not (self.line / name).exists():
                    path.unlink(missing_ok=True)
        return self._settle_turns(out)

    def _settle_turns(self, tickets):
        """A turn stands for the servers its command is about to start. It ends when the first of them has a slot."""
        now, limit, out = self.machine.now(), None, []
        for one in tickets:
            if one.name.startswith("turn-"):
                limit = self.boot_limit() if limit is None else limit
                started = any(t.about.get("old") and t.session == one.session and t.since >= one.since for t in tickets)
                if started or now - one.since >= limit:
                    if not one.about.get("quiet"):
                        continue
                    one.count, one.booting = 0, False  # The command still runs and still wants the machine calm.
            out.append(one)
        return out

    def held(self, tickets):
        """The place held for the command this program runs in, if any."""
        return next((t for t in tickets if self.hold and t.name == self.hold), None)

    def waiting(self, now, tidy=True):
        """The requests in the line whose waiter is alive and looking."""
        out = []
        for path, text, _ in self._locked([*self.line.glob("wait-*"), *self.line.glob("later-*")], tidy):
            try:
                entry = json.loads(text)
            except ValueError:
                continue
            if now - entry.get("seen", now) <= SILENT_AFTER:
                out.append({**entry, "name": path.name})
        return out

    @staticmethod
    def in_order(entries, tickets):
        """The line. First whoever already keeps older checkouts out, so that it cannot be passed again. Then sessions in
        turn: the next place goes to the one with the fewest server processes, and among equals to the one that has
        the oldest pending request. Within a session each new group joins at the back. Background runs come
        after everyone else, in turn among themselves, and what they hold does not count against their session."""
        line = sorted((e for e in entries if e.get("place")), key=lambda e: e.get("asked", 0))
        for later in (False, True):
            holds, waiting = {}, {}
            for t in tickets:
                if not t.placeholder and bool(t.about.get("background")) == later:
                    holds[t.session] = holds.get(t.session, 0) + (1 if t.alone else t.count)
            for e in sorted(entries, key=lambda e: (e.get("arrived", 0), e.get("asked", 0), e.get("name", ""))):
                if not e.get("place") and bool(e.get("background")) == later:
                    waiting.setdefault(e.get("session", ""), []).append(e)
            while waiting:
                session = min(waiting, key=lambda s: (holds.get(s, 0), min(e.get("asked", 0) for e in waiting[s]), s))
                line.append(waiting[session].pop(0))
                holds[session] = holds.get(session, 0) + line[-1].get("need", 1)
                if not waiting[session]:
                    del waiting[session]
        return line

    def ahead(self, request, tickets, now):
        own = Path(request.file.name).name if request.file else "~"  # Not filed yet: last among equals.
        others = [e for e in self.waiting(now) if e["name"] != own]
        line = self.in_order([*others, {**request.entry(now), "name": own}], tickets)
        return line[:next(i for i, e in enumerate(line) if e["name"] == own)]

    # Measurements and records -------------------------------------------------------------------------------------------

    def costs(self):
        return Costs(read_json(self.records / "costs.json"))

    def reading(self, now, costs):
        """The machine now. CPU use is averaged from the readings every waiter leaves in `pulse`."""
        capacity = Capacity(*self.machine.resources(), process=costs.memory())
        total, idle = self.machine.ticks()
        kept = read_json(self.line / "pulse", [])
        kept = [s for s in kept if isinstance(s, list) and len(s) == 3 and 0 <= now - s[0] <= 1.5 * WINDOW
                and s[1] <= total] if isinstance(kept, list) else []
        base = next((s for s in reversed(kept) if now - s[0] >= WINDOW), kept[0] if kept else None)
        busy = None
        if base and now - base[0] >= 0.4 and total > base[1]:
            busy = max(0.0, 1 - (idle - base[2]) / (total - base[1])) * capacity.cpus
        if not kept or now - kept[-1][0] >= 0.5:
            write_json(self.line / "pulse", [*kept, [now, total, idle]])
        kept = read_json(self.line / "swapped")
        if isinstance(kept, list) and len(kept) == 2 and 0 <= now - kept[0] < SWAP_EVERY:
            owed = kept[1]
        else:
            servers, share = self.machine.swapped()
            owed = int(servers * (1 - share))
            write_json(self.line / "swapped", [now, owed])
        return Reading(capacity, busy, self.machine.pressure("cpu"), self.machine.pressure("memory"), owed)

    def log(self, now, event, **details):
        """One line of what happened, with the machine's CPU counters, from which any stretch of time can be summed up."""
        path = self.records / "log.jsonl"
        try:
            total, idle = self.machine.ticks()
            entry = {"t": round(now, 1), "event": event, "run": self.run, "session": self.session, "label": self.label,
                     **details, "ticks": [total, idle]}
            if path.exists() and path.stat().st_size > LOG_BYTES:
                path.replace(path.with_suffix(".old.jsonl"))
            with path.open("a") as out:
                out.write(json.dumps(entry) + "\n")
        except OSError:
            pass  # A full disk must not stop a run.
