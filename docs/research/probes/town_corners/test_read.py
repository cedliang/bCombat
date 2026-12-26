"""Synthetic observer records include rare and disabled-setting clauses."""
from collections import Counter
import json
from pathlib import Path
import tempfile
import unittest

import read


class Census(unittest.TestCase):
    def setUp(self):
        self.sample = list(read.records(Path(__file__).with_name("sample.txt").read_text().splitlines()))
        self.turns = {"2:5": False, "2:8": True}

    def test_every_row_once(self):
        counts, keys, extra = read.census(self.sample, self.turns)
        self.assertEqual(counts, Counter({name: 1 for name in read.ROWS}))
        self.assertEqual(len(keys), len(self.sample))
        self.assertEqual(len(self.sample) - 1, counts.total())
        self.assertEqual(extra["contact"], counts.total())
        self.assertEqual(extra["holds"], counts.total() - 3)

    def test_incoming_and_unknown_cover(self):
        row = self.sample[-1]
        row[4], row[6] = True, -1
        counts, _, extra = read.census([row], {})
        self.assertEqual(counts, {"Still, open": 1})
        self.assertEqual(extra["unplaced"], 1)
        self.assertEqual(extra["incoming only"], 1)

    def test_duplicate_and_missing_turn_rejected(self):
        with self.assertRaisesRegex(ValueError, "duplicate"):
            read.census(self.sample * 2, self.turns)
        with self.assertRaisesRegex(ValueError, "missing turn"):
            read.census(self.sample, {})

    def test_turn_state_beats_stale_refusal_and_motion(self):
        row = self.sample[0]
        row[7:12] = [1, "out", "not permitted", -1, "2:8"]
        for state in ("out", "fire", "back", "fix"):
            row[8] = state
            self.assertEqual(read.classify(row, self.turns), "Turn with fire")
        row[11] = ""
        for state in ("seat", "away", "wait", "watch"):
            row[8] = state
            self.assertEqual(read.classify(row, self.turns), "Offered, not seated")

    def test_search_history(self):
        row = self.sample[4]
        row[9], row[12] = "no edge", "busy"
        self.assertEqual(read.classify(row, {}), "Failed / no edge")
        row[8] = "ended"
        self.assertEqual(read.classify(row, {}), "Barred / busy")
        row[8], row[9] = "ask", "no line past the edge"
        with self.assertRaisesRegex(ValueError, "unsplit"):
            read.classify(row, {})
        row[9] = "new reason"
        with self.assertRaisesRegex(ValueError, "unknown"):
            read.classify(row, {})

    def test_geometry_counts_events_once_at_each_radius(self):
        f = read.Fight({"town": "town", "slot": 3}, {}, [])
        known = dict(kind="hold", source="ready", held=False, point=[1, 2, 3])
        f.events = {1: known, 2: dict(known, point=[]), 3: dict(known, source="unknown"),
                    4: dict(known, kind="stay")}
        answers = {("town", 3, i): (2.2, 5, "wall") for i in f.events}
        counts = read.distances([f], answers, "hold")
        self.assertEqual(counts["total"], 3)
        self.assertEqual(counts["usable"], 1)
        self.assertEqual(counts["possible", 5], 1)
        self.assertEqual(counts["end", 2.2], 1)
        self.assertEqual(counts["line", 2.2], 0)
        self.assertEqual(counts["line", 5], 1)
        self.assertEqual(counts["line", 20], 1)

    def test_interrupted_event_requires_two_equal_copies_and_one_close(self):
        a = dict(kind="hold", source="ready", who=2, at=5.0, point=[4, 5, 6], start=[1, 2, 3],
                 n=2, held=False, spots=[[2, 3, 4]])
        b = dict(a, at=5.02, spots=[[2, 3, 4], [3, 4, 5], [3, 4, 5]])
        for bad in ([], [(2, 5), (2, 5.02)]):
            with self.assertRaisesRegex(ValueError, "lost destinations"):
                read.reconcile({1: a, 2: b}, [], bad)
        with self.assertRaisesRegex(ValueError, "lost destinations"):
            read.reconcile({1: a, 2: dict(b, spots=b["spots"][:-1] + [[0, 0, 0]])}, [], [(2, 5)])
        events = {1: a, 2: b}
        self.assertEqual(read.reconcile(events, [], [(2, 5)]), 1)
        self.assertEqual(list(events), [2])
        self.assertEqual(len(b["spots"]), 2)

    def test_replay_has_to_belong_to_this_event(self):
        f = read.Fight(dict(town="town", slot=1, mod="same"), {}, [])
        f.events[1] = dict(start=[0, 1, 2])
        header = json.dumps(dict(ok=True, slot=0, town="town", mod="same"))
        row = json.dumps(["edge", 1, 1, read.key(f.events[1]), 4, 6, "house"])
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "town.rpt"
            path.write_text(header + "\n[TC] " + row)
            self.assertEqual(read.geometry(Path(tmp), [f]), {("town", 1, 1): (4, 6, "house")})
            f.events[1]["start"][0] = 1
            with self.assertRaisesRegex(ValueError, "stale"):
                read.geometry(Path(tmp), [f])


if __name__ == "__main__":
    unittest.main()
