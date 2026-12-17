"""Boundary tests and optional archive replay for the position observer."""
from collections import defaultdict
from pathlib import Path
from types import SimpleNamespace
import os
import unittest

from compare_value import analyse, evidence, outcome, recent
from launch_value import HERE, layout, read
from readout import Poll, View


def signal(fix=True):
    return [["2:71",True,True,.2,-1,.04,fix,False,"EAST",.3,-1],
            [[0,75,1.5],5.85,5.85,[5,6,7,6,76],1,"",["Middle"],True]]


class Observations(unittest.TestCase):
    def test_permitted_inputs(self):
        source = (HERE/"read.sqf").read_text()
        self.assertEqual(source.count("targetKnowledge"),1)
        for term in ("CP_", "PV_localWall", "getPosASL _target", "eyePos _target",
                     "aimPos", "reveal ", "doMove", "setVariable", "setUnitPos"):
            self.assertNotIn(term,source)

    def test_roles(self):
        for side in (True,False):
            for i in range(1,9):
                trial = layout(i,side)
                self.assertEqual(len({p[0] for p in trial}),9)
                if side:
                    self.assertTrue(all(p[4]=="pin" for p in trial))
                else:
                    self.assertEqual(sum(p[10]=="hidden" for p in trial),int(i in (2,3,6,7)))

    def test_missing_contact_and_report(self):
        self.assertIsNone(evidence([])["freshView"])
        source = signal(False)
        source[0][3] = -1
        self.assertFalse(evidence(source)["freshView"])
        self.assertIsNone(evidence([source[0],[]])["bodyNear"])

    def test_distant_blocker(self):
        source = signal()
        source[1][3][2] = 76
        source[1][4] = .5
        f = evidence(source)
        self.assertEqual(f["bodyNear"],2)
        self.assertEqual(f["shouldersNear"],1)
        self.assertFalse(f["freshView"])

    def test_past_only_here_same_focus(self):
        f = evidence(signal())
        obs = [(1,[0,0],f),(.9,[0,0],f),(4,[0,0],f),(3,[0,.31],f),(3,[0,0],dict(f,target="other"))]
        r = recent(4,[0,0],f,obs,obs)
        self.assertEqual((r["history"],r["recentPrimary"],r["recentApertureShots"]),(1,1,1))
        self.assertFalse(recent(4,[0,0],evidence([]),obs,obs)["recentView"])

    def test_leave_then_return(self):
        view = View(7,0,1,1,True,True,.1,-1,.1,True,.2,4,True,True,[],[],[],[],"STAND")
        seq = [Poll(t,SimpleNamespace(pos=[x,0]),view) for t,x in ((0,0),(.1,.4),(.2,0))]
        shots = [dict(at=t,x=0,y=0,matched=1,mask=7,screen=1) for t in (0,.02,.1,.21)]
        r = outcome(0,[0,0],seq,shots,.25)
        self.assertEqual(r["here"],.1)
        self.assertEqual(r["nextScreenHits"],1)


@unittest.skipUnless(os.environ.get("PV_ARCHIVE"), "provide the original archive")
class Original(unittest.TestCase):
    def test_real_decisions(self):
        root = Path(os.environ["PV_ARCHIVE"])
        path, = (root/"runs").glob("*/*-on-1.rpt")
        meta,raw = read(path)
        tables = defaultdict(list)
        analyse(meta,raw,tables,None)
        search = {r["role"]:r for r in tables["searches"]}
        for name in ("edge","blind"):
            self.assertTrue(search[name]["admitted"] and search[name]["fix"])
            self.assertFalse(search[name]["close"])
        self.assertTrue(search["edge"]["freshView"])
        self.assertFalse(search["blind"]["freshView"])
        self.assertEqual(search["rise"]["term_engage"],15)

    def test_concealed_move(self):
        root = Path(os.environ["PV_ARCHIVE"])
        path, = (root/"runs").glob("*/*-off-2.rpt")
        meta,raw = read(path)
        tables = defaultdict(list)
        analyse(meta,raw,tables,None)
        sample, = [r for r in tables["checks"] if r["role"]=="shutter" and r["clock"]==34.5]
        self.assertGreater(sample["view"],.5)
        self.assertGreater(sample["observerError"],15)
        self.assertFalse(sample["fix"])


if __name__=="__main__":
    unittest.main()
