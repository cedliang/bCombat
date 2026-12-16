"""Check ownership, cohort boundaries and linked observations with real and corrupted records."""
from collections import defaultdict
import os
from pathlib import Path
import unittest

from checks import read, validate_panel
from decision_design import CASES, DURATION, agenda
from decision_read import observation
from panels import schedule
from second_read import integrity
from study import overlays


class Design(unittest.TestCase):
    def test_design(self):
        for case in CASES:
            roles = schedule(case,1)
            self.assertEqual(9,len(set(s[0] for s in roles)))
            self.assertEqual(roles[::-1],schedule(case,2))
            self.assertEqual(sorted(agenda(case)),agenda(case))
            self.assertEqual(sum(s[1]=="order" for s in agenda(case)),1)
            self.assertEqual(sum(s[1]=="return" for s in agenda(case)),int(case in DURATION))

    def test_cue_separation(self):
        for panel in ("ownerTurn","ownerHidden"):
            text = overlays(panel,False)["lateral.sqf"].decode()
            for term in ("CP_view","CP_landmark","reveal ","doWatch","getPosASL _enemy"):
                self.assertNotIn(term,text)
            self.assertEqual(text.count("aimPos _enemy"),2 if panel=="ownerTurn" else 0)
        text = overlays("stepStops",False)["lateral.sqf"].decode()
        for term in ("doMove","task_set","setPos","setDir","reveal "):
            self.assertNotIn(term,text)


@unittest.skipUnless(os.getenv("CP_ARCHIVE"),"no archive")
class Archive(unittest.TestCase):
    def setUp(self):
        self.root = Path(os.environ["CP_ARCHIVE"])/"handoff"

    def mission(self,panel,mode="trace"):
        path, = (p for p in self.root.glob(f"*/{panel}-{mode}-*/*-1.rpt") if p.parent.parent.name!="pilots")
        return read(path)

    def test_changed_owner(self):
        m,rows = self.mission("ownerWall")
        b = next(r for r in rows if r[0]=="clearRise" and not r[4])
        b[6] += 1
        with self.assertRaisesRegex(ValueError,"invalid return"):
            validate_panel(m,rows)

    def test_no_late_brake(self):
        m,rows = self.mission("stepOrder")
        b = next(r for r in rows if r[0]=="brake" and not r[3])
        b[7] = True
        with self.assertRaisesRegex(ValueError,"unauthorised brake"):
            validate_panel(m,rows)

    def test_lighter_observer(self):
        m,rows = self.mission("ownerWall","light")
        data = defaultdict(list)
        observation(m,rows,data)
        self.assertEqual(len(data["subjects"]),9)
        self.assertTrue(all(r["highScreened"] is r["fullUse"] is None for r in data["windows"]))

    def test_timing_and_pose(self):
        m,rows = self.mission("timeWall")
        data = defaultdict(list)
        observation(m,rows,data)
        for r in data["windows"]:
            self.assertEqual(r["opposingPrimary"],0)
            self.assertEqual(r["opposingOther"],r["opposing"])
            self.assertLessEqual(r["highScreened"],r["shelteredHits"])
            self.assertLessEqual(r["highSight"],r["highClear"])
            self.assertLessEqual(r["highClear"],r["high"])
        for r in data["subjects"]:
            late = next((s for s in rows if s[:2]==["lateReturn",r["id"]]),None)
            self.assertEqual(r["lateWhy"],late[3] if late else None)
        b = next(r for r in rows if r[0]=="extend")
        b[4] += 1
        with self.assertRaisesRegex(ValueError,"unassigned extension"):
            validate_panel(m,rows)

    def test_second_archive(self):
        integrity(self.root/"comparison")


if __name__=="__main__":
    unittest.main()
