"""Offline admission tests with real slot locks and controlled CPU and RAM readings."""
from __future__ import annotations

import itertools
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

if __package__:
    from . import harness_scheduler as scheduler, run_conditions
else:
    import harness_scheduler as scheduler
    import run_conditions

GIB = 1024**3


class AdmissionTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.host = (4, 64 * GIB, 60 * GIB)
        self.busy = False
        self.ticks = itertools.count(100, 100)
        patches = [
            patch.object(scheduler, "resources", side_effect=lambda: self.host),
            patch.object(scheduler, "_physical_memory", return_value=self.host[1:]),
            patch.object(scheduler.os, "cpu_count", return_value=self.host[0]),
            patch.object(scheduler.time, "monotonic", side_effect=itertools.count()),
            patch.object(scheduler, "cpu_ticks", side_effect=self.cpu_ticks),
        ]
        for item in patches:
            item.start()
            self.addCleanup(item.stop)
        self.fast = scheduler.Admission(self.root, accelerated=True)
        self.normal = scheduler.Admission(self.root)

    def cpu_ticks(self):
        total = next(self.ticks)
        return total, 0 if self.busy else total

    def blocked(self, gate, costs):
        # Fail the first queue sleep. No polling, real host load or race with release.
        with patch.object(scheduler.time, "sleep", side_effect=TimeoutError):
            with self.assertRaises(TimeoutError):
                for ticket in gate.acquire(costs):
                    gate.release(ticket)

    def test_automatic_workers(self):
        workers = scheduler.Capacity(*self.host).benchmark_workers
        self.assertEqual(workers(accelerated=False, client=False), 10)
        self.assertEqual(workers(accelerated=False, client=True), 5)
        self.assertEqual(workers(accelerated=True, client=False), 4)
        self.assertEqual(workers(accelerated=True, client=True), 2)
        workers = scheduler.Capacity(32, 8 * GIB, 6 * GIB).benchmark_workers
        self.assertEqual(workers(accelerated=True, client=True), 1)
        with self.assertRaisesRegex(RuntimeError, "RAM"):
            scheduler.Capacity(32, 2 * GIB, 2 * GIB).benchmark_workers(accelerated=True, client=True)

    def test_shared_limit_and_legacy_reservation(self):
        a, b = self.fast.acquire([2, 2])
        self.fast.ready(a)
        self.assertEqual(self.normal._usage(), (4, 2))
        self.assertEqual(run_conditions._harness_workers(self.root), 4)
        # What a checkout with the old two-field JSON protocol counts.
        slots = [json.loads(p.read_text()) for p in self.root.glob("slot-*")]
        self.assertEqual(sum(cost for cost, boot in slots), 10)
        self.assertEqual(sum(cost for cost, boot in slots if boot), 2)
        self.fast.ready(b)
        self.blocked(self.normal, [1])
        self.fast.release(a)
        self.blocked(self.normal, [1, 2])
        peer, = self.normal.acquire([2])
        self.normal.ready(peer)
        self.fast.release(b)
        self.assertFalse(list(self.root.glob("slot-cpu-*")))
        # Only normal workers remain. The previous 2.5x live cap applies again.
        more = self.normal.acquire([2, 2])
        self.assertEqual(self.normal._usage(), (6, 4))
        for ticket in [peer, *more]:
            self.normal.release(ticket)

    def test_existing_workers_and_crash_recovery(self):
        initial, = self.normal.acquire([1])
        self.normal.ready(initial)
        self.blocked(self.fast, [2, 2])
        self.assertEqual(self.normal._usage(), (1, 0))
        first, = self.fast.acquire([1])
        other = scheduler.Admission(self.root, accelerated=True)
        second, = other.acquire([2])
        self.assertEqual(len(list(self.root.glob("slot-cpu-*"))), 1)
        first.close()
        self.blocked(self.normal, [2])
        second.close()
        self.assertEqual(self.normal._limits(), (1, 0, None))
        self.normal.release(initial)

    def test_pending_client_memory(self):
        self.host = (8, 8 * GIB, 6 * GIB)  # Three process budgets free.
        first, = self.fast.acquire([2])
        self.blocked(self.fast, [2])
        self.blocked(self.normal, [2])
        self.assertEqual(self.normal._usage(), (2, 2))
        self.fast.release(first)

    def test_small_affinity(self):
        self.host = (1, 64 * GIB, 60 * GIB)
        with self.assertRaisesRegex(RuntimeError, "logical CPU"):
            scheduler.Capacity(*self.host).benchmark_workers(accelerated=True, client=True)
        with self.assertRaisesRegex(RuntimeError, "logical CPU"):
            self.fast.acquire([2])
        ticket, = self.fast.acquire([1])
        self.host = (4, 64 * GIB, 60 * GIB)
        self.fast.ready(ticket)
        self.blocked(self.normal, [1])
        self.fast.release(ticket)

    def test_no_forced_start_on_busy_host(self):
        self.busy = True
        with patch.object(scheduler.time, "sleep"):
            with self.assertRaisesRegex(RuntimeError, "busy"):
                self.fast.acquire([1])
            ticket, = self.normal.acquire([1])
            self.normal.release(ticket)


if __name__ == "__main__":
    unittest.main()
