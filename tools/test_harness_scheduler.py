"""Tests of the run queue (harness_scheduler.py, arma_queue.py). No Arma, no Docker, no reading of the real host.

    python3 tools/test_harness_scheduler.py        # also part of run_tests.py self-test
"""
from __future__ import annotations

import contextlib
import fcntl
import importlib.util
import io
import json
import os
import signal
import subprocess
import sys
import tempfile
import textwrap
import time
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))
import arma_queue  # noqa: E402
import harness_scheduler as sched  # noqa: E402

GIB = sched.GIB
# CPU pressure at each share of busy CPUs, the medians of 11,470 test records on 32 CPUs (docs/plans/run_queue.md).
PRESSURE = ((0.05, 0.004), (0.15, 0.009), (0.25, 0.019), (0.35, 0.039), (0.45, 0.068), (0.55, 0.106), (0.65, 0.187),
            (0.75, 0.296), (0.85, 0.411), (1.0, 0.7))


class Host(sched.Machine):
    """A simulated machine. Its time moves only when a test moves it."""

    def __init__(self, cpus=32, total=62, used=16, other_cores=1.0, psi=True):
        self.cpus, self.total, self.used, self.other, self.psi = cpus, total * GIB, used * GIB, other_cores, psi
        self.time = time.time()
        self.ran = self.idle = 0.0
        self.servers = []
        self.stall = self.memory_stall = 0.0
        self.swap = (0, 0.0)
        self.locks = {}
        self.arma = None

    # What admission reads
    def now(self):
        return self.time

    def sleep(self, seconds):
        self.step(seconds)

    def resources(self):
        return self.cpus, self.total, int(self.total - self.used - sum(s.memory for s in self.servers))

    def ticks(self):
        return int((self.ran + self.idle) * 100), int(self.idle * 100)

    def pressure(self, kind):
        return None if not self.psi else self.stall if kind == "cpu" else self.memory_stall

    def swapped(self):
        return self.swap

    def holders(self):
        return dict(self.locks)

    def process(self, pid):
        return {1: ("/work/old", "python3 tools/run_tests.py")}.get(pid, ("", ""))

    def arma_processes(self):
        if self.arma is not None:
            return self.arma
        return sum(s.processes for s in self.servers), sum(s.memory for s in self.servers)

    # What happens on it
    def start(self, processes=1, cores=0.3, seconds=60, on_up=None, on_end=None):
        self.servers.append(SimpleNamespace(processes=processes, cores=cores, left=seconds, boot=10.0 * processes, booted=0.0,
                                            memory=0, up=None, on_up=on_up, on_end=on_end, started=self.time))

    def wants(self):
        return self.other + sum(s.processes if s.up is None else s.cores for s in self.servers)

    def step(self, seconds):
        while seconds > 1e-9:
            dt = min(0.5, seconds)
            seconds -= dt
            wanted = self.wants()
            pace = min(1.0, self.cpus / wanted) if wanted else 1.0
            busy = min(self.cpus, wanted)
            self.ran += busy * dt
            self.idle += (self.cpus - busy) * dt
            share, last = busy / self.cpus, (0.0, 0.0)
            for point in PRESSURE:
                if share <= point[0]:
                    break
                last = point
            else:
                point = (1.0001, 0.7)
            pressure = last[1] + (point[1] - last[1]) * (share - last[0]) / (point[0] - last[0])
            self.stall += (pressure - self.stall) * min(1.0, dt / 10)
            self.time += dt
            for s in list(self.servers):
                if s.up is None:
                    s.booted += dt * pace * s.processes
                    s.memory = int(min(1.0, s.booted / s.boot) * 1.2 * GIB * s.processes)
                    if s.booted >= s.boot:
                        s.up = self.time
                        if s.on_up:
                            s.on_up()
                else:
                    s.left -= dt * pace
                    if s.left <= 0:
                        self.servers.remove(s)
                        if s.on_end:
                            s.on_end(s)


class Run:
    """A harness command: missions one after another or side by side, each admitted by the queue."""

    def __init__(self, host, root, session, missions, width=99, kind="", old=None, background=False):
        self.host, self.kind, self.width, self.old = host, kind, width, old
        self.gate = old.Admission(root) if old else sched.Admission(root, host, session=session, label=session)
        if background:
            self.gate.background = True
        self.missions, self.live, self.request, self.look_at = list(missions), 0, None, 0.0
        self.asked, self.waits, self.done = host.now(), [], False

    def tick(self):
        """Look for a place as `acquire` does, without blocking the test."""
        while self.missions and self.live < self.width and self.host.now() >= self.look_at:
            processes, cores, seconds = self.missions[0]
            self.asked = self.asked or self.host.now()
            tickets = self._look(processes)
            if not tickets:
                return
            self.request = None
            self.waits.append(self.host.now() - self.asked)
            self.asked = None
            self.missions.pop(0)
            self.live += 1
            ticket, = tickets
            self.host.start(processes, cores, seconds, lambda t=ticket: self._ready(t),
                            lambda s, t=ticket: self._end(s, t))
        self.done = not self.missions and not self.live

    def _look(self, processes):
        if self.old:
            self.look_at = self.host.now() + 0.2
            try:
                tickets = self.gate.acquire([processes])
            except NoRoom:
                return None
            for t in tickets:
                self._stamp(t)
            return tickets
        self.request = self.request or sched.Request(self.gate, [processes], kind=self.kind)
        tickets = self.request.look()
        self.look_at = self.host.now() + (0 if tickets else 3.0 if self.request.why == "line" else 1.0)
        return tickets

    def _stamp(self, ticket):
        ticket.flush()
        os.utime(ticket.name, (self.host.now(), self.host.now()))

    def _ready(self, ticket):
        self.gate.ready(ticket)
        if self.old:
            self._stamp(ticket)

    def _end(self, server, ticket):
        self.live -= 1
        if self.old:
            self.gate.release(ticket)
        else:
            boot = server.up - server.started
            self.gate.release(ticket, boot=boot, boot_cpu=server.boot, gib=server.memory / GIB, cores=server.cores,
                              cpu_s=server.boot + server.cores * (self.host.now() - server.up))


class NoRoom(Exception):
    pass


def old_scheduler(host):
    """The scheduler of v1.29.1 on the simulated machine. Its loop is cut short where it would sleep."""
    spec = importlib.util.spec_from_file_location("old_scheduler", HERE / "test_data/harness_scheduler_v1_29_1.py")
    module = importlib.util.module_from_spec(spec)
    with patch.dict(sys.modules, {"old_scheduler": module}):  # dataclasses look their module up
        spec.loader.exec_module(module)

    def no_room(_seconds):
        raise NoRoom

    module.time = SimpleNamespace(monotonic=host.now, sleep=no_room)
    module.cpu_ticks = host.ticks
    module.resources = host.resources
    return module


class Simulated(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="bcombat-queue-test-")
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        for name in ("BCOMBAT_ARMA_SESSION", "BCOMBAT_ARMA_LABEL", "BCOMBAT_ARMA_QUIET", "BCOMBAT_ARMA_HOLD",
                     "BCOMBAT_ARMA_BACKGROUND"):
            guard = patch.dict(os.environ)
            guard.start()
            self.addCleanup(guard.stop)
            os.environ.pop(name, None)
        self.host = Host()

    def gate(self, session="a", host=None, background=False):
        gate = sched.Admission(self.root, host or self.host, session=session, label=session)
        gate.background = background
        return gate

    def ask(self, gate, costs, **options):
        """One request that has had time to read the CPU, and what it answered."""
        request = sched.Request(gate, costs, **options)
        tickets = request.look()
        if not tickets and request.why == "measuring":
            self.host.step(0.5)
            tickets = request.look()
        self.addCleanup(request.close)
        for ticket in tickets or ():
            self.addCleanup(ticket.close)
        return request, tickets

    def log(self):
        return [json.loads(line) for line in (self.root / "records/log.jsonl").read_text().splitlines()]


class Queue(Simulated):
    # Room -----------------------------------------------------------------------------------------------------------

    def reading(self, cpus, total, available, busy=0.0, pressure=0.0, memory_pressure=0.0, owed=0.0):
        return sched.Reading(sched.Capacity(cpus, total * GIB, int(available * GIB)), busy, pressure, memory_pressure, int(owed * GIB))

    def fits(self, reading, tickets=(), need=1, costs=None, **options):
        costs = costs or sched.Costs()
        verdict = sched.blocked(need, costs.cores("", need), costs.memory(), reading, tickets, options.pop("limits", sched.Limits()),
                                costs, 1000.0, **options)
        return verdict and verdict[0]

    def test_memory_counts_what_booting_servers_will_take(self):
        up = sched.Ticket("slot-a", 1, False, 0.0)
        booting = sched.Ticket("slot-b", 4, True, 995.0)
        host = self.reading(32, 62, 8 + 1.4)
        self.assertIsNone(self.fits(host, [up]))
        self.assertEqual(self.fits(host, [up, booting]), "memory")
        self.assertIsNone(self.fits(self.reading(32, 62, 8 + 5 * 1.36), [up, booting]))

    def test_a_ticket_that_never_boots_stops_reserving(self):
        # 27 places held for a launch that has not come, as on 24 December.
        idle = [sched.Ticket(f"slot-{i}", 1, True, 1000.0 - 121) for i in range(27)]
        host = self.reading(32, 62, 20, busy=3)
        self.assertIsNone(self.fits(host, idle))
        fresh = [sched.Ticket(f"slot-{i}", 1, True, 1000.0 - 60) for i in range(27)]
        self.assertEqual(self.fits(host, fresh), "memory")

    def test_cpu_counts_servers_the_averages_have_not_seen(self):
        busy = self.reading(32, 200, 150, busy=8)
        young = [sched.Ticket(f"slot-{i}", 1, True, 998.0) for i in range(9)]
        self.assertIsNone(self.fits(busy, young[:8]))
        self.assertEqual(self.fits(busy, young), "cpu")
        settled = [sched.Ticket(f"slot-{i}", 1, False, 1000.0 - 11) for i in range(9)]
        self.assertIsNone(self.fits(busy, settled), "ten seconds into its mission a server shows in the average")

    def test_a_boot_the_averages_have_seen_is_not_booked_again(self):
        ticket = lambda since, booting=True, up=None, **about: sched.Ticket("slot-a", 1, booting, up or since, {"since": since, **about})
        cheap = {"cores": 1.0, "boot_cores": 1.0, "mean": 0.1}
        booked = lambda t, now=1000.0: round(t.coming(now, 60)[1], 2)
        self.assertEqual([booked(ticket(1000.0 - age, **cheap)) for age in (0, 4, 10, 30)], [1.0, 0.6, 0.0, 0.0])
        self.assertEqual(booked(ticket(988.0, False, 998.0, **cheap)), 0.0)
        heavy = {**cheap, "cores": 3.5}
        self.assertEqual(booked(ticket(988.0, False, 998.0, **heavy)), 2.5, "what its mission takes beyond a boot is still to come")
        self.assertEqual(booked(ticket(980.0, False, 989.0, **heavy)), 0.0, "until it has run for as long as the averages are")
        self.assertEqual(booked(ticket(990.0, cores=1.5, boot_cores=0.0)), 1.5, "a host that has not shown its boots books in full")
        self.assertEqual(booked(ticket(990.0, cores=1.5)), 1.5, "nor does a ticket of an earlier version say")

    def test_fights_count_at_what_they_usually_take(self):
        """A fight takes little until the squads meet, so a calm moment does not make room for a second wave."""
        host = self.reading(32, 200, 150, busy=6)
        fights = [sched.Ticket(f"slot-{i}", 1, False, 900.0, {"since": 880.0, "cores": 1.1, "boot_cores": 1.0, "mean": 0.7}) for i in range(31)]
        self.assertIsNone(self.fits(host, fights[:29]))
        self.assertEqual(self.fits(host, fights), "cpu")
        cheap = [sched.Ticket(f"slot-{i}", 1, False, 900.0, {"since": 880.0, "cores": 1.0, "boot_cores": 1.0, "mean": 0.1}) for i in range(100)]
        self.assertIsNone(self.fits(host, cheap), "their number alone stops nobody")
        inside = sched.Ticket("slot-h", 4, True, 995.0, {"mean": 9.0}, subs=fights[:2])
        self.assertAlmostEqual(inside.usual(), 1.4)

    def test_pages_of_running_servers_in_swap_are_owed(self):
        self.assertIsNone(self.fits(self.reading(32, 62, 8 + 3)))
        self.assertEqual(self.fits(self.reading(32, 62, 8 + 3, owed=2)), "memory")
        gate = self.gate()
        self.host.swap = (8 * GIB, 0.25)  # Compressed to a quarter: that much of it is in memory already.
        self.assertEqual(gate.reading(self.host.now(), gate.costs()).owed, 6 * GIB)
        self.host.swap = (0, 0.0)
        self.assertEqual(gate.reading(self.host.now(), gate.costs()).owed, 6 * GIB, "one reading serves everybody for a while")
        self.host.step(sched.SWAP_EVERY)
        self.assertEqual(gate.reading(self.host.now(), gate.costs()).owed, 0)

    def test_swap_in_memory_is_told_from_swap_on_a_disk(self):
        with tempfile.TemporaryDirectory() as temp:
            machine = sched.Machine()
            machine.proc, machine.block = Path(temp, "proc"), Path(temp, "block")
            self.assertEqual(machine.swapped(), (0, 0.0), "a host that shows none of this owes nothing")
            # As a 2.22 server, its Headless Client, and the docker and bash above them show themselves (read on 25 December 2026).
            for pid, comm, words, kib in (
                    (10, "rvMain", ["./arma3server_x64", "-limitFPS=60", "-world=empty"], 3 * 1024**2),
                    (11, "rvMain", ["./arma3server_x64", "-client", "-connect=127.0.0.1"], 1024**2),
                    (12, "docker", ["docker", "run", "--rm", "image", "bash", "-c", "exec ./arma3server_x64"], 9 * 1024**2),
                    (13, "bash", ["bash", "-c", "./arma3server_x64 -client"], 9 * 1024**2),
                    (14, "kthreadd", [], 0)):
                (machine.proc / str(pid)).mkdir(parents=True)
                (machine.proc / str(pid) / "comm").write_text(comm + "\n")
                (machine.proc / str(pid) / "cmdline").write_bytes("".join(f"{w}\0" for w in words).encode())
                (machine.proc / str(pid) / "status").write_text(f"Name:\t{comm}\nVmSwap:\t {kib} kB\n")
            (machine.block / "zram0").mkdir(parents=True)
            (machine.block / "zram0" / "mm_stat").write_text(f"0 0 {4 * GIB} 0 0 0 0 0 0\n")
            meminfo = lambda free, zswap=0: (machine.proc / "meminfo").write_text(
                f"SwapTotal: {16 * 1024**2} kB\nSwapFree: {free * 1024**2} kB\nZswap: {zswap * 1024**2} kB\n")
            swaps = lambda name: (machine.proc / "swaps").write_text(f"Filename Type Size Used Priority\n{name} partition 1 1 1\n")
            meminfo(0)
            swaps("/dev/zram0")
            self.assertEqual(machine.swapped(), (4 * GIB, 0.25))
            swaps("/dev/nvme0n1p3")
            self.assertEqual(machine.swapped(), (4 * GIB, 0.0), "on a disk a page takes no memory until it comes back")
            meminfo(8, zswap=2)
            self.assertEqual(machine.swapped(), (4 * GIB, 0.25), "zswap keeps some of it in memory")
            meminfo(16)
            self.assertEqual(machine.swapped(), (0, 0.0))

    def test_arma_processes_counts_servers_and_memory_from_proc(self):
        with tempfile.TemporaryDirectory() as temp:
            machine = sched.Machine()
            machine.proc = Path(temp, "proc")
            self.assertEqual(machine.arma_processes(), (0, 0))
            for pid, comm, words, rss in (
                    (10, "rvMain", ["./arma3server_x64", "-limitFPS=60"], 1000),
                    (11, "rvMain", ["bin/arma3server_x64", "-client"], 500),
                    (12, "docker", ["docker", "run", "./arma3server_x64"], 9000),
                    (13, "rvMain", ["./arma3server_x64"], None)):
                (machine.proc / str(pid)).mkdir(parents=True)
                (machine.proc / str(pid) / "comm").write_text(comm + "\n")
                (machine.proc / str(pid) / "cmdline").write_bytes("".join(f"{w}\0" for w in words).encode())
                if rss is not None:
                    (machine.proc / str(pid) / "statm").write_text(f"{rss * 2} {rss} 0 0 0 0 0\n")
            self.assertEqual(machine.arma_processes(), (2, 1500 * os.sysconf("SC_PAGE_SIZE")))

    def test_pressure_holds_servers_back_and_a_blind_kernel_lowers_the_share(self):
        up = [sched.Ticket("slot-a", 1, False, 0.0)]
        self.assertEqual(self.fits(self.reading(32, 200, 150, busy=8, pressure=0.16), up), "pressure")
        self.assertIsNone(self.fits(self.reading(32, 200, 150, busy=18, pressure=0.14), up))
        self.assertEqual(self.fits(self.reading(32, 200, 150, busy=18, pressure=None), up), "cpu")
        self.assertEqual(self.fits(self.reading(32, 200, 150, memory_pressure=0.2), up), "memory")
        quiet = sched.Limits().quiet()
        self.assertEqual(self.fits(self.reading(32, 200, 150, busy=4, pressure=0.05), up, limits=quiet), "pressure")

    def test_the_first_server_starts_on_a_busy_machine(self):
        host = self.reading(32, 62, 40, busy=32, pressure=0.9)
        self.assertEqual(self.fits(host), "cpu")
        self.assertIsNone(self.fits(host, waited=3))
        self.assertEqual(self.fits(host, [sched.Ticket("slot-a", 1, False, 0.0)], waited=300), "cpu")
        self.assertIsNone(self.fits(self.reading(2, 16, 12), need=2, waited=3), "a pair on two CPUs")

    def test_room_scales_with_the_machine(self):
        """How many servers an idle machine starts at once, before it has costs of its own."""
        for (cpus, total, available), expected in {(4, 8, 6): 1, (8, 16, 12): 3, (16, 32, 26): 7, (32, 62, 45): 14,
                                                   (64, 256, 240): 29, (8, 128, 120): 3, (64, 16, 14): 8}.items():
            tickets = []
            while self.fits(self.reading(cpus, total, available, busy=0.3), tickets, waited=3) is None:
                tickets.append(sched.Ticket(f"slot-{len(tickets)}", 1, True, 1000.0))
            self.assertEqual(len(tickets), expected, (cpus, total))

    def test_limits_set_by_hand(self):
        up = [sched.Ticket("slot-a", 2, False, 0.0)]
        host = self.reading(32, 62, 40)
        self.assertEqual(self.fits(host, up, limits=sched.Limits(servers=2)), "servers")
        self.assertEqual(self.fits(host, limits=sched.Limits(servers=0)), "paused")
        self.assertEqual(self.fits(host, limits=sched.Limits(reserve_gib=39)), "memory")
        path = self.root / "limits.json"
        path.write_text('{"servers": 3, "pressure": "high", "unknown": 1}')
        self.assertEqual(sched.Limits.load(path), sched.Limits(servers=3))
        path.write_text("[")
        self.assertEqual(sched.Limits.load(path), sched.Limits())

    # What the host learns -------------------------------------------------------------------------------------------

    def test_costs_come_from_recent_servers(self):
        costs = sched.Costs()
        self.assertEqual((costs.memory(), costs.cores("x", 2), costs.boot_limit()), (sched.PROCESS_BYTES, 3.0, 120.0))
        seen = [{"world": "VR", "servers": 1, "gib": 1.1, "boot": 8, "boot_cores": 0.9, "kind": "x", "cores": 0.4}] * 2
        self.assertEqual(sched.Costs(seen).memory(), sched.PROCESS_BYTES, "two servers are not enough")
        costs = sched.Costs([*seen, {**seen[0], "gib": 1.2, "boot": 20, "kind": "prone", "cores": 3.5}])
        self.assertEqual(costs.memory(), int(1.2 * 1.05 * GIB))
        self.assertEqual(costs.memory("Altis"), sched.PROCESS_BYTES, "another world costs its own")
        self.assertEqual((costs.cores("x", 1), costs.cores("prone", 1), costs.cores("new", 1)), (0.9, 3.5, 0.9))
        self.assertEqual(costs.boot_limit(), 60.0)
        self.assertEqual(sched.Costs({"not": "a list"}).seen, [])

    def test_each_kind_has_its_own_costs(self):
        one = lambda kind, gib, **more: {"kind": kind, "world": "VR", "servers": 1, "gib": gib, "boot": 10, "boot_cores": 1.0, **more}
        costs = sched.Costs([one("cheap", 1.0, mean=0.1)] * 3 + [one("large", 1.8, mean=1.2, cores=1.6)] * 3 + [one("new", 1.0)] * 2)
        gib = lambda *what: round(costs.memory(*what) / GIB, 2)
        self.assertEqual((gib("VR", "cheap"), gib("VR", "large"), gib("VR", "new"), gib("VR")), (1.05, 1.89, 1.89, 1.89),
                         "a new kind is judged by the largest of its world")
        self.assertEqual((costs.mean_cores("cheap", 1), costs.mean_cores("large", 1), costs.mean_cores("new", 1)), (0.1, 1.2, None))
        self.assertEqual(costs.kinds(), [("new", 1, "VR"), ("large", 1, "VR"), ("cheap", 1, "VR")])

    def test_a_day_of_one_kind_forgets_no_other(self):
        costs = sched.Costs()
        for i in range(400):
            costs = sched.Costs(costs.learned({"kind": "rare" if i < 3 else "common", "servers": 1, "world": "VR", "gib": 1.0, "n": i}))
        self.assertEqual([c["n"] for c in costs.seen], [0, 1, 2, *range(380, 400)])

    def test_release_teaches_and_logs(self):
        gate = self.gate()
        for _ in range(3):
            _, (ticket,) = self.ask(gate, [2], kind="suite")
            self.host.step(8)
            gate.ready(ticket)
            self.host.step(30)
            gate.release(ticket, boot=8.0, boot_cpu=12.0, gib=2.2, cores=1.1, slow=None)
            gate.release(ticket, boot=99.0)  # A second release says nothing.
        self.assertAlmostEqual(gate.costs().memory() / GIB, 1.1 * 1.05, places=2)
        self.assertEqual(gate.costs().cores("suite", 2), 1.5)
        end = self.log()[-1]
        self.assertEqual((end["event"], end["servers"], end["held"], end["boot"]), ("end", 2, 38.0, 8.0))
        self.assertNotIn("slow", end)
        self.assertEqual([*self.root.glob("slot-*"), *(self.root / "line").glob("about-*")], [])

    # The line -------------------------------------------------------------------------------------------------------

    def test_sessions_take_turns_and_a_run_keeps_its_place(self):
        entry = lambda session, arrived, **more: {"session": session, "arrived": arrived, "asked": arrived, "name": f"{session}{arrived}", **more}
        tickets = [sched.Ticket("slot-1", 3, False, 0, {"session": "a"}), sched.Ticket("slot-2", 1, False, 0, {"session": "b"})]
        entries = [entry("a", 1), entry("b", 2), entry("c", 3), entry("c", 9), entry("b", 4), entry("d", 5)]
        self.assertEqual([e["name"] for e in sched.Admission.in_order(entries, tickets)], ["c3", "d5", "b2", "c9", "b4", "a1"])
        entries.append(entry("a", 8, place=True))
        self.assertEqual(sched.Admission.in_order(entries, tickets)[0]["name"], "a8", "who keeps others out is not passed")
        again = [entry("s", 1, asked=50), entry("large", 40)]
        self.assertEqual(sched.Admission.in_order(again, [])[0]["name"], "large40", "a long run's next mission waits anew")

    def test_a_fresh_shard_waits_behind_a_pair_in_its_session(self):
        root = self.root
        for cpus in (8, 32):
            with self.subTest(cpus=cpus):
                self.root = root / str(cpus)
                self.host = Host(cpus=cpus, total=2 * cpus, used=4)
                batch = self.gate("shared")
                sched.write_json(batch.records / "limits.json", {"servers": 2})
                _, (up,) = self.ask(batch, [1])
                self.host.step(1)
                pair, got = self.ask(self.gate("shared"), [2])
                self.assertEqual((got, pair.why), (None, "servers"))
                self.host.step(1)
                more, got = self.ask(batch, [1])
                self.assertEqual((got, more.why), (None, "line"))
                batch.release(up)
                both, = pair.look()
                self.assertIsNone(more.look())
                pair.gate.release(both)
                last, = more.look()
                batch.release(last)

    def test_one_sessions_many_runs_do_not_stand_ahead_of_others(self):
        self.host = Host(cpus=8, total=16, used=4, other_cores=0.5)
        crowd = [Run(self.host, self.root, "crowd", [(1, 0.3, 100)] * 3) for _ in range(6)]
        self.play(crowd, 60)
        late = Run(self.host, self.root, "late", [(1, 0.3, 60)])
        self.play([*crowd, late], 1500, until=lambda: late.waits)
        self.assertLess(late.waits[0], 110, "the newcomer gets the next place that comes free")
        self.assertGreater(sum(len(r.missions) for r in crowd), 5, "ahead of runs that have waited since before it came")

    def test_a_large_request_is_not_starved_by_small_ones(self):
        self.host = Host(cpus=8, total=16, used=4, other_cores=0.5)
        small = [Run(self.host, self.root, f"s{i}", [(1, 0.3, 40)] * 30, width=2) for i in range(4)]
        self.play(small, 100)
        large = Run(self.host, self.root, "large", [(4, 1.0, 60)])
        self.play([*small, large], 200)
        self.assertEqual(len(large.waits), 1)
        self.assertLess(large.waits[0], 120)

    # Background runs ------------------------------------------------------------------------------------------------

    def test_background_runs_come_last_and_do_not_cost_their_session_a_turn(self):
        entry = lambda session, arrived, **more: {"session": session, "arrived": arrived, "asked": arrived, "name": f"{session}{arrived}", **more}
        tickets = [sched.Ticket("slot-1", 9, False, 0, {"session": "a", "background": True}),
                   sched.Ticket("slot-2", 1, False, 0, {"session": "b"})]
        entries = [entry("a", 1, background=True), entry("c", 2, background=True), entry("b", 3), entry("a", 4)]
        self.assertEqual([e["name"] for e in sched.Admission.in_order(entries, tickets)], ["a4", "b3", "c2", "a1"])

    def test_a_background_run_waits_while_anybody_waits_and_leaves_room(self):
        self.host = Host(total=62, used=62 - 8 - 1.4 * 4)
        _, (up,) = self.ask(self.gate("b"), [1])
        self.host.step(1)
        later, tickets = self.ask(self.gate("later", background=True), [1])
        self.assertTrue(tickets, "room for itself and two more")
        again, no = self.ask(self.gate("later", background=True), [1])
        self.assertEqual((no, again.why), (None, "spare"))
        self.assertTrue(self.ask(self.gate("b"), [2])[1], "an ordinary pair starts at once")
        self.host.used -= 20 * GIB
        ordinary, no = self.ask(self.gate("c"), [30])
        self.assertEqual((no, ordinary.why), (None, "memory"))
        self.assertIsNone(again.look())
        self.assertEqual(again.why, "line", "though there is room for it")
        self.host.step(sched.PLACE_AFTER + 1)
        ordinary.close()
        self.host.used += 20 * GIB
        for _ in range(2):
            again.look()
            self.host.step(sched.PLACE_AFTER + 1)
        self.assertEqual([*self.root.glob("slot-place-*")], [], "it never keeps older checkouts out")

    def test_checkouts_from_before_the_class_do_not_wait_behind_a_background_run(self):
        """They would take it for an ordinary one that came first, while it waits for them."""
        self.host = Host(total=62, used=50)
        request, no = self.ask(self.gate("later", background=True), [9])
        self.assertIsNone(no)
        self.assertEqual(([*(self.root / "line").glob("wait-*")], len([*(self.root / "line").glob("later-*")])), ([], 1))
        self.assertEqual([e["session"] for e in self.gate().waiting(self.host.now())], ["later"])

    def test_a_background_run_holds_nobody_back(self):
        gate = self.gate(background=True)
        with self.assertRaisesRegex(RuntimeError, "gives way"):
            gate.acquire([1], alone=True)
        gate.quiet = True
        with self.assertRaisesRegex(RuntimeError, "gives way"):
            gate.acquire([1])

    def test_a_background_run_fills_idle_hours_and_costs_others_little(self):
        """A large control beside sessions that come and go: with it they wait hardly longer, and it uses what they leave."""
        for shape in ({"cpus": 8, "total": 32, "used": 6}, {"cpus": 32, "total": 62}):
            waits = {}
            for shelf in (False, True):
                with self.subTest(**shape, shelf=shelf), tempfile.TemporaryDirectory() as temp:
                    self.host = Host(**shape)
                    size, runs = shape["cpus"], []
                    if shelf:
                        runs.append(Run(self.host, temp, "shelf", [(1, 0.7, 150)] * 400, kind="fight", background=True))
                    self.play(runs, 300)
                    alone = len(self.host.servers)
                    guests = []
                    for i in range(6):
                        guests.append(Run(self.host, temp, f"guest{i}", [(1, 0.2, 40)] * (size // 4), kind="probe"))
                        self.play([*runs, *guests], 100)
                    self.play(guests, 2000)
                    self.assertTrue(all(g.done for g in guests))
                    waits[shelf] = [w for g in guests for w in g.waits]
                    if shelf:
                        self.assertGreater(alone, size // 3, "idle, the machine is the shelf's")
            mean = {k: sum(v) / len(v) for k, v in waits.items()}
            self.assertLess(mean[True], mean[False] + 20, (shape, mean))

    def test_dead_and_silent_waiters_are_passed_over(self):
        self.host = Host(total=62, used=52)
        first, no = self.ask(self.gate("a"), [4])
        self.assertIsNone(no)
        second, no = self.ask(self.gate("b"), [1])
        self.assertIsNone(no)
        self.assertEqual((first.why, second.why), ("memory", "line"))
        self.host.step(31)
        self.assertTrue(second.look(), "the first has not looked for 31 s")
        self.assertIsNone(first.look())
        first.file.close()  # Killed: the lock is gone and the file stays.
        self.gate("c").waiting(self.host.now())
        self.assertEqual([*(self.root / "line").glob("wait-*")], [])

    def test_no_memory_on_an_empty_queue_is_an_error_after_a_minute(self):
        self.host = Host(total=16, used=15)
        with self.assertRaisesRegex(RuntimeError, "No memory for an Arma server"):
            self.gate().acquire([1])
        self.assertEqual([*(self.root / "line").glob("wait-*")], [])

    # Alone, quiet, a place held for a command -------------------------------------------------------------------------

    def test_alone_waits_for_the_machine_and_keeps_it(self):
        gate = self.gate("busy")
        _, (ticket,) = self.ask(gate, [1])
        alone, no = self.ask(self.gate("solo"), [1], alone=True)
        self.assertIsNone(no)
        self.assertEqual(alone.why, "empty")
        other, no = self.ask(self.gate("other"), [1])
        self.assertEqual(other.why, "line")
        gate.release(ticket)
        place, = alone.look()
        other.look()
        self.assertEqual(other.why, "alone")
        with patch.dict(os.environ, BCOMBAT_ARMA_HOLD=Path(place.name).name):
            inner = self.gate("solo")
        self.assertTrue(self.ask(inner, [2])[1], "the command itself may start servers")
        self.gate("solo").release(place)
        self.assertTrue(other.look())

    def test_servers_inside_a_held_place_are_not_counted_twice(self):
        outer = self.gate("cohort")
        _, (place,) = self.ask(outer, [4])
        with patch.dict(os.environ, BCOMBAT_ARMA_HOLD=Path(place.name).name):
            inner = self.gate("cohort")
        started = [self.ask(inner, [1])[1][0] for _ in range(4)]
        fifth, no = self.ask(inner, [1])
        self.assertEqual((no, fifth.why), (None, "held"))
        self.assertEqual(sum(t.count for t in outer.tickets()), 4)
        self.assertEqual(outer.tickets()[0].coming(self.host.now(), 60)[0], 4)
        inner.release(started[0])
        self.assertEqual(outer.tickets()[0].coming(self.host.now(), 60)[0], 4, "the free part stays reserved while it starts")
        self.assertEqual(outer.tickets()[0].coming(self.host.now() + 61, 60)[0], 0, "but not for ever")
        self.assertTrue(fifth.look())
        outer.release(place)
        self.assertEqual(sched.Admission(self.root, self.host).held(outer.tickets()), None)

    def test_a_quiet_run_lowers_the_limits_for_everyone(self):
        with patch.dict(os.environ, BCOMBAT_ARMA_QUIET="1"):
            quiet = self.gate("quiet")
        _, (ticket,) = self.ask(quiet, [1])
        self.host.other, self.host.stall = 8.0, 0.07
        other, no = self.ask(self.gate("other"), [1])
        self.assertEqual((no, other.why), (None, "pressure"))
        quiet.release(ticket)
        self.host.stall = 0.07
        self.assertTrue(other.look())

    # Beside checkouts from before the queue ---------------------------------------------------------------------------

    def test_old_and_new_checkouts_see_each_others_servers(self):
        old = old_scheduler(self.host)
        elder, gate = old.Admission(self.root), self.gate()
        self.host.step(1)
        _, (mine,) = self.ask(gate, [2])
        self.assertEqual(elder._usage(), (2, 2))
        gate.ready(mine)
        self.assertEqual(elder._usage(), (2, 0))
        theirs, = elder.acquire([1])
        self.assertEqual(sum(t.count for t in gate.tickets()), 3)
        elder.release(theirs)
        gate.release(mine)
        self.assertEqual(elder._usage(), (0, 0))

    def test_old_checkouts_wait_once_the_first_in_line_has_waited_a_minute(self):
        self.host = Host(total=62, used=62 - 8 - 5.6)
        old = old_scheduler(self.host)
        elder = old.Admission(self.root)
        _, (up,) = self.ask(self.gate("b"), [1])
        self.gate("b").ready(up)
        self.host.step(1)
        request, no = self.ask(self.gate(), [6])
        self.assertEqual((no, request.why), (None, "memory"))
        theirs, = elder.acquire([1])
        elder.release(theirs)
        for _ in range(62):
            self.host.step(1)
            request.look()
        with self.assertRaises(NoRoom):
            elder.acquire([1])
        self.host.used -= 8 * GIB
        self.assertTrue(request.look(), "its own placeholder does not stand in its way")
        self.assertEqual([*self.root.glob("slot-place-*")], [])

    def test_old_checkouts_stay_out_while_a_run_is_alone(self):
        old = old_scheduler(self.host)
        elder = old.Admission(self.root)
        self.host.step(1)
        _, (place,) = self.ask(self.gate(), [1], alone=True)
        for need in (1, 8):
            with self.assertRaises(NoRoom):
                elder.acquire([need])
        self.gate().release(place)
        self.assertTrue(elder.acquire([1]))

    def test_an_abandoned_ticket_is_cleared_by_either_version(self):
        old = old_scheduler(self.host)
        gate = self.gate()
        _, (ticket,) = self.ask(gate, [1])
        ticket.close()
        self.assertEqual(old.Admission(self.root)._usage(), (0, 0))
        self.assertEqual(len([*(self.root / "line").glob("about-*")]), 1)
        gate.tickets()
        self.assertEqual([*(self.root / "line").glob("about-*")], [])

    def test_the_turn_of_an_old_checkout_ends_with_its_first_server(self):
        gate = self.gate("/work/old")
        _, (turn,) = self.ask(gate, [4], turn=True)
        self.assertEqual([t.count for t in gate.tickets()], [4])
        self.assertEqual([*self.root.glob("slot-*")], [], "its own harness would count a slot against itself")
        old = old_scheduler(self.host)
        elder = old.Admission(self.root)
        self.host.step(1)
        theirs, = elder.acquire([1])
        os.utime(theirs.name, (self.host.now(), self.host.now()))
        self.host.locks[os.stat(theirs.name).st_ino] = 1
        seen, = gate.tickets()
        self.assertEqual((seen.count, seen.session, seen.about["old"]), (1, "/work/old", True))
        elder.release(theirs)
        self.host.step(130)
        self.assertEqual(gate.tickets(), [], "or after a boot's time")
        gate.release(turn)

    def test_an_unreadable_ticket_counts_as_one_server(self):
        path = self.root / "slot-odd"
        path.write_text("{")
        with path.open() as held:
            fcntl.flock(held, fcntl.LOCK_SH)
            self.assertEqual([(t.count, t.booting) for t in self.gate().tickets()], [(1, False)])

    # Over time --------------------------------------------------------------------------------------------------------

    def play(self, runs, seconds, watch=None, until=lambda: False):
        end = self.host.now() + seconds
        while self.host.now() < end and not until() and not all(r.done for r in runs):
            for run in runs:
                run.tick()
            if watch:
                watch()
            self.host.step(0.5)

    def test_the_machine_fills_and_nothing_starves(self):
        """Suites, fights and probes from several sessions on machines of any size, one without pressure counters."""
        for shape in ({"cpus": 4, "total": 8, "used": 2, "other_cores": 0.3}, {"cpus": 8, "total": 16, "used": 4},
                      {"cpus": 8, "total": 64, "used": 8, "psi": False}, {"cpus": 32, "total": 62}, {"cpus": 64, "total": 256}):
            with self.subTest(**shape), tempfile.TemporaryDirectory() as temp:
                self.host = Host(**shape)
                many = shape["cpus"] >= 32
                runs = [Run(self.host, temp, "suite", [(2, 2.0, 120)] * 3 + [(1, 0.15, 90)] * 9, kind="suite"),
                        Run(self.host, temp, "fights", [(1, 0.6, 120)] * (40 if many else 8), kind="fight"),
                        *(Run(self.host, temp, f"probe{i}", [(1, 0.2, 60)] * 4, width=1) for i in range(2))]
                if shape["cpus"] > 4:
                    runs.append(Run(self.host, temp, "crouch", [(1, 3.5, 90)] * 4, kind="heavy scene"))
                track = []
                self.play(runs, 20000, lambda: track.append((self.host.resources()[2], self.host.stall)))
                self.assertTrue(all(r.done for r in runs), "everything ended")
                reserve = sched.Capacity(*self.host.resources()).reserve
                self.assertGreater(min(t[0] for t in track), 0.9 * reserve, "the reserve stayed free")
                self.assertLess(sum(t[1] > 0.2 for t in track) / len(track), 0.15, "pressure stayed where tests pass")
                probes = [w for r in runs[2:4] for w in r.waits]
                self.assertLess(sum(probes) / len(probes), 30 if many else 300, "a small session is served beside large ones")

    def test_admission_settles(self):
        """A steady demand gives a steady number of servers, not waves."""
        self.host = Host(cpus=16, total=128, used=8)
        runs = [Run(self.host, self.root, f"s{i}", [(1, 0.8, 200 + 7 * i)] * 25, kind="fight") for i in range(4)]
        self.play(runs, 400)
        counts = []
        self.play(runs, 600, lambda: counts.append(len(self.host.servers)))
        mean = sum(counts) / len(counts)
        self.assertGreater(mean, 8, "it uses the machine")
        self.assertLess(max(counts) - min(counts), 0.5 * mean, (min(counts), max(counts)))
        self.assertLess(self.host.stall, 0.2)

    def test_short_missions_fill_more_than_a_quarter_of_the_machine(self):
        """Each is mostly boot. Booked beside what the averages show, their boots counted twice."""
        self.host = Host(cpus=16, total=64, used=8)
        runs = [Run(self.host, self.root, f"s{i}", [(1, 0.15, 20)] * 100, kind="short") for i in range(3)]
        self.play(runs, 100)
        busy = []
        self.play(runs, 200, lambda: busy.append(min(1.0, self.host.wants() / 16)))
        self.assertGreater(sum(busy) / len(busy), 0.4)
        self.assertLess(self.host.stall, 0.2)

    def test_old_and_new_checkouts_share_a_machine(self):
        """Neither version takes memory the other counts on, and both finish."""
        old = old_scheduler(self.host)
        runs = [Run(self.host, self.root, "new", [(1, 0.5, 90)] * 30), Run(self.host, self.root, "pairs", [(2, 1.5, 90)] * 8),
                *(Run(self.host, self.root, "", [(1, 0.5, 90)] * 30, old=old) for _ in range(2))]
        least = []
        self.play(runs, 6000, lambda: least.append(self.host.resources()[2]))
        self.assertTrue(all(r.done for r in runs))
        self.assertGreater(min(least), 0.9 * 8 * GIB)

    # Real processes ---------------------------------------------------------------------------------------------------

    def test_processes_share_the_files_and_a_killed_one_frees_its_place(self):
        script = textwrap.dedent("""
            import sys, time
            sys.path.insert(0, sys.argv[1])
            import harness_scheduler as s
            class Fixed(s.Machine):
                def resources(self): return 4, 16 * s.GIB, 12 * s.GIB
                def ticks(self): t = int(time.time() * 1000); return t, t
                def pressure(self, kind): return 0.0
            gate = s.Admission(sys.argv[2], Fixed(), session=sys.argv[3])
            for _ in range(int(sys.argv[4])):
                ticket, = gate.acquire([1])
                print("up", flush=True)
                time.sleep(float(sys.argv[5]))
                gate.release(ticket)
        """)
        (self.root / "records").mkdir(mode=0o700)
        (self.root / "records/limits.json").write_text('{"servers": 3}')

        def start(session, times, seconds):
            return subprocess.Popen([sys.executable, "-c", script, str(HERE), str(self.root), session, str(times), str(seconds)],
                                    stdout=subprocess.PIPE, text=True)

        stuck = start("stuck", 1, 60)
        self.assertEqual(stuck.stdout.readline(), "up\n")
        others = [start(f"s{i}", 3, 0.2) for i in range(3)]
        time.sleep(1.5)
        stuck.send_signal(signal.SIGKILL)
        stuck.wait()
        stuck.stdout.close()
        for one in others:
            self.assertEqual(one.communicate(timeout=60)[0], "up\n" * 3)
            self.assertEqual(one.returncode, 0)
        up = 0
        for entry in self.log():
            up += entry["servers"] * {"start": 1, "end": -1}.get(entry["event"], 0)
            self.assertLessEqual(up, 4, "three at once, and the killed one never logs its end")
        self.assertEqual(up, 1)
        self.assertEqual([*self.root.glob("slot-*")], [])


class Command(Simulated):
    """arma_queue.py on the simulated machine, with real child processes."""

    def setUp(self):
        super().setUp()
        self.root.chmod(0o700)
        os.environ["BCOMBAT_ARMA_DIR"] = str(self.root)  # Undone with the others.
        guard = patch.object(sched, "Machine", lambda: self.host)
        guard.start()
        self.addCleanup(guard.stop)
        self.addCleanup(os.chdir, os.getcwd())
        os.chdir(self.checkout("elsewhere", None))

    def checkout(self, name, scheduler):
        folder = self.root / name
        (folder / "tools").mkdir(parents=True)
        if scheduler is not None:
            (folder / "tools/run_tests.py").write_text("")
            (folder / "tools/harness_scheduler.py").write_text(scheduler)
        return folder

    def call(self, *args):
        """(exit code, stdout, stderr) of a call"""
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            code = arma_queue.main(list(args))
        return code, out.getvalue(), err.getvalue()

    def child(self, code):
        """A command that does something with the queue's folder, `root`, and its own environment, `env`."""
        return [sys.executable, "-c", f"import json, os, pathlib\nenv, root = os.environ, pathlib.Path({str(self.root)!r})\n{code}"]

    def test_run_holds_a_place_and_passes_on_the_exit_code(self):
        code, _, _ = self.call("run", "--servers", "3", "--quiet", "--label", "cohort", "--", *self.child(
            "slot = root / env['BCOMBAT_ARMA_HOLD']\nassert json.loads(slot.read_text()) == [3, True] and env['BCOMBAT_ARMA_QUIET'] == '1'\n"
            "assert json.loads((root / 'line' / f'about-{slot.name}').read_text())['label'] == 'cohort'\nraise SystemExit(7)"))
        self.assertEqual(code, 7)
        self.assertEqual([*self.root.glob("slot-*")], [])
        _, start, end = self.log()  # It reads how busy the machine is first.
        self.assertEqual((start["servers"], start["label"], end["code"]), (3, "cohort", 7))

    def test_the_place_outlives_a_killed_front_end(self):
        gate = self.gate()
        ticket, = gate.create("slot-", [1, False]),
        child = subprocess.Popen(["sleep", "30"], pass_fds=[ticket.fileno()])
        ticket.close()
        self.assertEqual(len(gate.tickets()), 1)
        child.kill()
        child.wait()
        self.assertEqual(gate.tickets(), [])

    def test_a_command_that_is_not_there(self):
        code, _, err = self.call("run", "--servers", "1", "--", "/no/such/command")
        self.assertEqual((code, "/no/such/command" in err, [*self.root.glob("slot-*")]), (2, True, []))

    def test_a_background_command_says_so_to_what_it_starts(self):
        code, _, _ = self.call("run", "--servers", "2", "--background", "--", *self.child(
            "assert env['BCOMBAT_ARMA_BACKGROUND'] == '1'"))
        self.assertEqual((code, self.log()[-2]["background"]), (0, True))
        for other in ("--quiet", "--alone"):
            with self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
                arma_queue.main(["run", "--background", other, "--", "true"])

    def test_background_is_refused_where_the_harness_does_not_know_it(self):
        """It would run as an ordinary one and nobody would notice."""
        for name, text in (("early", "QUEUES_ITSELF = True"), ("older", "# before the queue")):
            os.chdir(self.checkout(name, text))
            for words, given in ((["--background"], {}), ([], {"BCOMBAT_ARMA_BACKGROUND": "1"})):
                with patch.dict(os.environ, given), patch.object(os, "execvpe", side_effect=AssertionError("it ran")):
                    code, _, err = self.call("run", *words, "--", "false")
                self.assertEqual((code, "older than background runs" in err), (2, True), (name, words, err))
            self.assertFalse((self.root / "records/log.jsonl").exists(), "nothing was asked for")
        # A place of a given size waits in the background whatever the checkout's own harness knows.
        self.assertEqual(self.call("run", "--servers", "2", "--background", "--", "true")[0], 0)
        self.assertTrue(self.log()[-2]["background"])

    def test_a_current_checkout_runs_in_the_background(self):
        os.chdir(self.checkout("now", (Path(sched.__file__)).read_text()))
        with patch.object(os, "execvpe", side_effect=SystemExit) as run, self.assertRaises(SystemExit):
            self.call("run", "--background", "--", "python3", "tools/run_tests.py")
        self.assertEqual(run.call_args.args[2]["BCOMBAT_ARMA_BACKGROUND"], "1")

    def test_run_asks_what_it_cannot_know(self):
        self.assertEqual(self.call("run", "--", "true")[0], 2)
        self.assertEqual(self.call("run", "--servers", "2", "--")[0], 2)

    def test_a_current_checkout_queues_itself(self):
        os.chdir(self.checkout("current", "QUEUES_ITSELF = True"))
        for words in (["run", "--label", "x", "--"], ["heavy"]):
            with patch.object(os, "execvpe", side_effect=SystemExit) as run, self.assertRaises(SystemExit):
                self.call(*words, "python3", "tools/run_tests.py")
            self.assertEqual(run.call_args.args[:2], ("python3", ["python3", "tools/run_tests.py"]))
        self.assertFalse((self.root / "records/log.jsonl").exists())

    def test_an_older_checkout_gets_a_turn(self):
        os.chdir(self.checkout("older", "# before the queue"))
        look = self.child("print(json.dumps([[p.name[:5] for p in root.glob(x)] for x in ('slot-*', 'line/turn-*')]), file=open(root / 'seen', 'w'))\n"
                          "assert 'BCOMBAT_ARMA_HOLD' not in env")
        for words in (["run", "--"], ["small"]):
            self.assertEqual(self.call(*words, *look)[0], 0)
            self.assertEqual(json.loads((self.root / "seen").read_text()), [[], ["turn-"]])
        self.assertEqual({e["session"] for e in self.log()}, {str(self.root / "older")})

    def test_the_words_of_the_temporary_queue(self):
        for word, servers in (("small", 2), ("heavy", 8), ("solo", 1)):
            self.assertEqual(self.call(word, "true")[0], 0)
            start = [e for e in self.log() if e["event"] == "start"][-1]
            self.assertEqual((start["servers"], start["alone"]), (servers, word == "solo"))

    def test_an_old_run_that_wants_quiet_gets_it_until_it_ends(self):
        with patch.dict(os.environ, BCOMBAT_ARMA_QUIET="1"):
            gate = self.gate("/work/old")
        _, (turn,) = self.ask(gate, [2], turn=True)
        self.host.step(300)
        seen, = gate.tickets()
        self.assertEqual((seen.count, seen.about["quiet"]), (0, True))
        gate.release(turn)

    def test_status(self):
        gate = self.gate("/work/first")
        _, (ticket,) = self.ask(gate, [2])
        self.host.step(20)
        gate.ready(ticket)
        elder = old_scheduler(self.host).Admission(self.root)
        self.host.step(1)
        theirs, = elder.acquire([1])
        self.addCleanup(theirs.close)
        os.utime(theirs.name, (self.host.now(), self.host.now()))
        self.host.locks[os.stat(theirs.name).st_ino] = 1
        waiting, _ = self.ask(self.gate("/work/second"), [40])
        state = json.loads(self.call("status", "--json")[1])
        self.assertEqual({(h["processes"], h["state"], h["session"], bool(h["old"])) for h in state["held"]},
                         {(2, "up", "/work/first", False), (1, "booting", "/work/old", True)})
        self.assertEqual([(w["processes"], w["why"], w["session"]) for w in state["waiting"]], [(40, waiting.why, "/work/second")])
        with patch.object(arma_queue, "arma_processes", return_value=(3, 3.6)):
            text = self.call("status")[1]
        for part in ("32 CPUs", "Held     3 server processes", "older checkout", "second", waiting.detail):
            self.assertIn(part, text)

    def test_status_json_reports_arma_processes_and_held(self):
        # An Arma process running outside the queue while the queue holds nothing.
        self.host.start(1)
        self.host.step(10)
        state = json.loads(self.call("status", "--json")[1])
        self.assertEqual(state["held"], [])
        self.assertEqual(state["arma"], {"processes": 1, "held": 0, "memory": int(1.2 * GIB)})
        text = self.call("status")[1]
        self.assertIn("Held     0 server processes. 1 Arma processes are up and take 1.2 GiB. "
                      "A warm pool or something outside the queue started the others.", text)

        # Held places include plain tickets and an outer --servers place (its inner sub-* is not counted twice).
        _, (plain,) = self.ask(self.gate("plain"), [2])
        _, (place,) = self.ask(self.gate("cohort"), [4])
        with patch.dict(os.environ, BCOMBAT_ARMA_HOLD=Path(place.name).name):
            inner = self.gate("cohort")
        _, (sub,) = self.ask(inner, [1])
        self.host.arma = (7, 8 * GIB)
        state = json.loads(self.call("status", "--json")[1])
        self.assertEqual(state["arma"], {"processes": 7, "held": 6, "memory": 8 * GIB})
        self.assertIn("Held     6 server processes. 7 Arma processes are up and take 8.0 GiB. "
                      "A warm pool or something outside the queue started the others.", self.call("status")[1])

        # When no more Arma processes are up than the queue holds, the warning stays off.
        self.host.arma = (6, 7 * GIB)
        state = json.loads(self.call("status", "--json")[1])
        self.assertEqual(state["arma"], {"processes": 6, "held": 6, "memory": 7 * GIB})
        text = self.call("status")[1]
        self.assertIn("Held     6 server processes. 6 Arma processes are up and take 7.0 GiB.", text)
        self.assertNotIn("outside the queue", text)

        # An alone ticket's sentinel count is not counted as held server processes.
        inner.release(sub)
        self.gate("cohort").release(place)
        self.gate("plain").release(plain)
        _, (solo,) = self.ask(self.gate("solo"), [1], alone=True)
        self.host.arma = (2, 2 * GIB)
        state = json.loads(self.call("status", "--json")[1])
        self.assertEqual(state["arma"], {"processes": 2, "held": 0, "memory": 2 * GIB})
        self.gate("solo").release(solo)

    def test_status_says_how_much_room_is_left(self):
        """As many servers start as the status said."""
        self.host = Host(cpus=8, total=32, used=8)
        self.call("status")
        room = json.loads(self.call("status", "--json")[1])["room"]
        gate, started = self.gate(), []
        while tickets := self.ask(gate, [1])[1]:
            started += tickets
        self.assertEqual(room["servers"], len(started))
        self.assertGreater(len(started), 0)

    def test_status_tells_cheap_kinds_from_dear_ones(self):
        gate = self.gate()
        for kind, mean, gib in (("cheap", 0.1, 1.0), ("dear", 1.0, 1.0)):
            for _ in range(3):
                _, (ticket,) = self.ask(gate, [1], kind=kind)
                self.host.step(110)
                gate.release(ticket, boot=10.0, boot_cpu=10.0, gib=gib, cores=mean, cpu_s=10 + 100 * mean)
        self.host.swap = (3 * GIB, 0.0)
        self.host.step(sched.SWAP_EVERY)
        self.call("status")
        state = json.loads(self.call("status", "--json")[1])
        kinds = {k["kind"]: k for k in state["room"]["kinds"]}
        self.assertEqual(kinds["cheap"]["now"], kinds["dear"]["now"], "a boot is a boot")
        self.assertEqual((kinds["cheap"]["ends_at"], kinds["dear"]["ends_at"]), ("memory", "CPUs"))
        self.assertGreater(kinds["cheap"]["side_by_side"], kinds["dear"]["side_by_side"])
        self.assertEqual(state["machine"]["owed"], 3 * GIB)
        text = self.call("status")[1]
        self.assertIn(f"cheap {kinds['cheap']['now']} and {kinds['cheap']['side_by_side']} (memory)", text)
        self.assertIn("3.0 of the available will go back to running servers", text)

    def test_status_marks_background_runs(self):
        _, (up,) = self.ask(self.gate("/work/shelf", background=True), [1])
        self.ask(self.gate("/work/shelf", background=True), [99])
        text = self.call("status")[1]
        self.assertIn("booting, background", text)
        self.assertIn("99 processes, background", text)

    def test_limits(self):
        self.assertEqual(self.call("limits", "--servers", "0")[0], 0)
        request, no = self.ask(self.gate(), [1])
        self.assertEqual((no, request.why), (None, "paused"))
        self.assertIn("paused", self.call("status")[1])
        self.assertIn("Undo", self.call("limits", "--pressure", "0.1")[1])
        self.assertEqual(json.loads((self.root / "records/limits.json").read_text()), {"servers": 0, "pressure": 0.1})
        self.assertEqual(self.call("limits", "--pressure", "10")[0], 2)
        self.assertIn("Nothing is set", self.call("limits", "--clear")[1])
        for ticket in request.look():
            ticket.close()

    def test_usage(self):
        self.assertIn("Nothing logged", self.call("usage")[1])
        gate, self.host.other = self.gate("/work/first"), 8.0
        _, (one,) = self.ask(gate, [1], kind="fight")
        _, (two,) = self.ask(self.gate("/work/second"), [2])
        self.host.step(1800)
        gate.release(one, boot=10.0, cpu_s=5760.0, rate=0.5)
        self.host.step(1800)
        total = json.loads(self.call("usage", "--json")[1])
        self.assertAlmostEqual(total["mean_up"], 2.5, 2)
        self.assertEqual((total["most_up"], total["servers"], total["slow"], total["rated"], total["lost"]), (3, 2, 1, 1, 0))
        self.assertAlmostEqual(total["busy"], 0.25, 2)
        self.assertAlmostEqual(total["arma_share"], 0.05, 2)
        self.assertAlmostEqual(total["sessions"]["/work/second"]["hours"], 2.0, 2)
        self.assertIn("25% busy", self.call("usage")[1])
        self.assertIn("frame rate: fight 1 of 1.", self.call("usage")[1])
        self.gate().release(two)


def main() -> int:
    result = unittest.TextTestRunner(verbosity=0).run(unittest.defaultTestLoader.loadTestsFromModule(sys.modules[__name__]))
    return 0 if result.wasSuccessful() else 1


if __name__ == "__main__":
    sys.exit(main())
