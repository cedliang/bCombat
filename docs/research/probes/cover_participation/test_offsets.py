"""Check the adjustment schedule, eligibility evidence and distinctions between issue and completion."""
import os
from pathlib import Path
from types import SimpleNamespace
import unittest

from checks import read, validate_panel
from offset_design import CASES, agenda
from offset_read import periods, pulse_rows
from panels import schedule


class Offsets(unittest.TestCase):
    def test_fixed_design(self):
        for case in CASES:
            changes = agenda(case)
            self.assertEqual(changes, sorted(changes))
            rows = schedule(case,1)
            self.assertEqual(len({r[0] for r in rows}),9)
            self.assertEqual(rows[::-1],schedule(case,2))
            for row in rows:
                for start,end in row[11]:
                    self.assertIn((start,"adjust"),changes)
                    if end>=0:
                        self.assertIn((end,"return"),changes)
            actual = [["change",name,t+.03,t] for t,name in changes]
            a,b = {name:(a,b) for name,a,b in periods(actual)}["trial"]
            self.assertEqual((a,b),(12.03,32.03 if case=="offsetOrder" else 48.03))

    def test_return_needs_evidence(self):
        plan = [None]*10+["AdjustR",[[12,16]]]
        pose = "amovpknlmstpsraswrfldnon"
        adjusted = "aadjpknlmstpsraswrfldright"
        entry = ["pulse",0,12,0,False,"AdjustR","",pose,""]
        back = ["pulse",0,16,0,True,"AdjustL","",adjusted,""]
        def poll(t,state):
            return SimpleNamespace(t=t,body=SimpleNamespace(anim=state))
        seq = [poll(13,adjusted),poll(17,pose)]
        def report():
            row, = pulse_rows({},plan,[entry,back],seq,48)
            return row
        self.assertEqual(report()["completed"],1)
        back[6] = "busy"
        self.assertIsNone(report()["restored"])
        self.assertEqual(report()["completed"],0)
        back[6] = ""
        seq[0] = poll(13,adjusted.replace("right","left"))
        self.assertEqual(report()["completed"],0)
        entry[6] = "restricted"
        with self.assertRaisesRegex(ValueError,"return without entry"):
            report()

    @unittest.skipUnless(os.environ.get("CP_ARCHIVE"),"no archived missions")
    def test_detect_invalid_offer(self):
        root = Path(os.environ["CP_ARCHIVE"],"displacement","holds")
        meta,rows = read(next(root.glob("offset-trace-*/*-10.rpt")))
        pulse = next(r for r in rows if r[0]=="pulse" and not r[6])
        pulse[11] = False
        with self.assertRaisesRegex(ValueError,"pulse without permission"):
            validate_panel(meta,rows)
        pulse[11] = True
        pulse[3] = 77
        with self.assertRaisesRegex(ValueError,"pulse assignment"):
            validate_panel(meta,rows)


if __name__=="__main__":
    unittest.main()
