"""Regression tests for held posture offers and observation boundaries."""
import os
from pathlib import Path
import unittest

from checks import read,validate_panel
from fine_design import CASES, READ, agenda
from fine_read import prediction_table
from panels import schedule


class Fine(unittest.TestCase):
    def test_assignments(self):
        for panel in CASES:
            rows = schedule(panel,1)
            self.assertEqual(len({r[0] for r in rows}),9)
            self.assertEqual(rows[::-1],schedule(panel,2))
            changes = agenda(panel)
            self.assertEqual(changes,sorted(changes))
            for role in rows:
                end, = [t for t,tag in changes if tag=="return" and (t in (9,13))==(role[10]=="nudge")
                        and (t==27)==(role[10]=="late")]
                if role[10]=="nudge":
                    self.assertEqual(end,dict((stage,t) for t,stage in changes)["adjust"]+1)
                else:
                    self.assertEqual(end,27 if role[10]=="late" else 22)

    def test_missing_is_not_negative(self):
        def offer(predict,actual,observed):
            return dict(panel="p",arm="up",site="s",observed=observed,hold=True,sent=True,
                        forecast=predict,extra=predict,clear=predict,joint=actual,used=actual,both=actual,broad=actual)
        rows = [offer(0,1,1),offer(None,1,1),offer(1,0,1),offer(1,1,1),offer(0,0,1),offer(1,1,0)]
        result = next(prediction_table(rows))
        self.assertEqual([result[k] for k in ("n","tp","fp","tn","fn","unknown","unknownSuccess")],
                         [5,1,1,1,1,1,1])

    @unittest.skipUnless(os.environ.get("CP_ARCHIVE"),"no archived missions")
    def test_guard_and_read_order(self):
        root = Path(os.environ["CP_ARCHIVE"],"fine","recognition")
        meta,rows = read(next(root.glob("readSide-trace-*/*-2.rpt")))
        a = next(r for r in rows if r[0]=="fine" and not r[5])
        a[10] = False
        with self.assertRaisesRegex(ValueError,"without permission"):
            validate_panel(meta,rows)
        a[10] = True
        rows.remove(next(r for r in rows if r[0]=="forecast"))
        with self.assertRaisesRegex(ValueError,"missing forecast"):
            validate_panel(meta,rows)

    def test_read_only(self):
        text = Path(__file__).with_name("opening.sqf").read_text()
        for word in ("CP_lanes","CP_view","_plan","eyePos _enemy","getPosASL _enemy","setVariable",
                     "playAction","setUnitPos","reveal ","doWatch"):
            self.assertNotIn(word,text)
        self.assertTrue(set(READ).issubset(CASES))


if __name__=="__main__":
    unittest.main()
