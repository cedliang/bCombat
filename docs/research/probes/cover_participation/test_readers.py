"""Offline tests of metric boundaries. Set CP_ARCHIVE to exercise real checksum failures too."""
from dataclasses import dataclass
import json
import os
from pathlib import Path
import shutil
from tempfile import TemporaryDirectory
import unittest

from checks import read
from episodes import incoming, reacquisition
from historical import first_screen, quiet_windows, shot_class
from panels import schedule
from readout import Poll, View, actions, evidence_times, fresh, gaps, screen, sight, spans, windows
from shortlist import render


def sample(t,visible=True):
    view = View(7,0,int(visible),0,True,True,t,0,.01,True,.1,4,
                True,False,[],[],[],[],"STAND")
    return Poll(t,Body(),view)


@dataclass
class Body:
    claimed: bool = False


class Conditions(unittest.TestCase):
    def test_information(self):
        v = sample(1).view
        self.assertTrue(sight(v) and screen(v))
        self.assertFalse(sight(v._replace(fix=False)))
        self.assertFalse(sight(v._replace(offset=2.001)))
        blind = v._replace(eye=.5)
        self.assertTrue(fresh(blind))
        self.assertFalse(sight(blind))
        self.assertTrue(sight(blind._replace(aim=.51)))
        self.assertFalse(screen(blind._replace(other=7,wall=3)))

    def test_no_bridge(self):
        track = [sample(t,False) for t in (0,.125,1,1.125)]
        self.assertEqual([(a,b) for a,b,_ in spans(track,0,1.25)],
                         [(0,.125),(1,1.125),(1.125,1.25)])
        self.assertEqual(list(gaps(track,[1.16],0,1.25,.25)),[(0,.125),(1,1.16),(1.16,1.25)])

    def test_reacquisition_and_verified_action_are_different(self):
        polls = [sample(t,t==0 or t>=3) for t in (i/4 for i in range(16))]
        lost, = reacquisition({},polls,[dict(at=1.3,matched=1)],4,.25)
        self.assertEqual((lost["at"],lost["until"],lost["during"],lost["result"]),(.25,3,1,"renewed"))
        self.assertFalse(list(reacquisition({},polls[1:],[],4,.25)))
        cut, = reacquisition({},polls[:11],[],2.75,.25)
        self.assertEqual(cut["result"],"cutoff")
        partial, = reacquisition({},polls[:10]+polls[13:],[],4,.25)
        self.assertEqual(partial["result"],"gap")

    def test_end(self):
        meta = {"params":["detail","interrupt",38]}
        timing = [["change","adjust",12],["change","order",13.5],["change","gone",18]]
        self.assertEqual(list(windows(meta,timing)),[("encounter",0,18),("opening",0,18),
                                                    ("before",9,12),("adjust",12,13.5)])

    def test_lost_on_obstacle_placement(self):
        track = [sample(i/4,i>=10) for i in range(12)]
        self.assertFalse(list(reacquisition({},track,[],3,.25)))
        first, = reacquisition({},track,[],3,.25,prior_sight=True)
        self.assertEqual((first["fromStart"],first["span"],first["result"]),(1,2.5,"renewed"))

    def test_unique_serial_and_missing_evidence(self):
        v = list(sample(1).view)
        shot = ["shot",0,1,False,1,"primary",v,[1,1],"STOP","CROUCH","",True]
        event = ["impact",0,1.1,True,1,True]
        miss = [*shot[:4],2,*shot[5:]]
        observations = list(actions({"id":0},[shot,miss,event,event,["impact",0,1.1,True,2,False]],False))
        self.assertEqual([s["matched"] for s in observations],[1,0])
        self.assertEqual(observations[0]["callbacks"],2)
        shot[6] = []
        light, = actions({"id":0},[shot,event],True)
        self.assertIsNone(light["screen"])
        self.assertEqual(light["matched"],1)
        shot[3],event[3] = True,False
        received, = incoming({},[shot,event,event])
        self.assertIsNone(received["screened"])
        event.append(v)
        received, = incoming({},[shot,event])
        self.assertEqual(received["screened"],1)

    def test_shared_clock(self):
        v = list(sample(1).view)
        first = ["shot",0,1,False,1,"primary",v,[1,1],"STOP","CROUCH","",True]
        last = [*first[:4],2,*first[5:]]
        log = [["owner",0,1,[0,"cover","holding"],[],[],[]],first,
               ["owner",0,1,[0,"cover","released"],[],[],[]],last]
        events = list(actions({"id":0},log,False))
        self.assertEqual([s["holding"] for s in events],[1,0])
        self.assertEqual(list(evidence_times(events,log)),[1,1])


class Earlier(unittest.TestCase):
    def test_brackets_and_sustained_interval(self):
        ts = [i/4 for i in range(6)]
        track = [[None,None,None,t,*([None]*6),t==0] for t in ts]
        self.assertEqual(shot_class(track,ts,.15),"uncertain")
        self.assertEqual(shot_class(track,ts,.25),"screen")
        self.assertEqual(shot_class(track,ts,1.25),"uncertain")
        self.assertEqual(first_screen(track),.25)
        self.assertIsNone(first_screen(track[:-1]))
        self.assertEqual(quiet_windows(1,30,[2,12,14]),[(2,12),(14,30)])

    def test_balanced_roles(self):
        for on,off in (("pressure","pressureOff"),("step","still"),("existing","retained")):
            for i in range(1,13):
                self.assertEqual(schedule(on,i),schedule(off,i))
        self.assertIn(b"CP_outdoor =",render())


@unittest.skipUnless(os.getenv("CP_ARCHIVE"),"optional raw archive checks")
class Archive(unittest.TestCase):
    def test_reject_even_a_parseable_edit(self):
        source = next(Path(os.environ["CP_ARCHIVE"]).glob("wall/station-trace*"))
        with TemporaryDirectory() as work:
            root = Path(work)/"example"
            shutil.copytree(source,root)
            path = next(root.glob("*-1.rpt"))
            read(path)
            with path.open("a") as stream:
                stream.write("\n")
            with self.assertRaisesRegex(ValueError,"index mismatch"):
                read(path)
            p = root/"plan.json"
            plan = json.loads(p.read_text())
            plan[0]["params"][3] = 99
            p.write_text(json.dumps(plan))
            with self.assertRaisesRegex(ValueError,"plan mismatch"):
                read(path)


if __name__=="__main__":
    unittest.main()
