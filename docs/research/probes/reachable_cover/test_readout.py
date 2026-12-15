"""Offline checks. No server is needed."""
import copy
import unittest
from collections import Counter
from design import ARMS, assignments, sign
from measure import kept, signs
from overlay import selector, once


class Designs(unittest.TestCase):
    def test_balanced(self):
        layouts, sites = Counter(), Counter()
        for r in range(1,19):
            for i, row in enumerate(assignments("course", r, ARMS[:4])):
                k, name, _, along, offset, facing, bearing = row
                layouts[name,along,offset,facing,sign(r)] += 1
                sites[name,i] += 1
                self.assertEqual(bearing, 0)
        for arm in ARMS[:4]:
            self.assertEqual([n for (a,*_),n in layouts.items() if a == arm], [1]*36)
            self.assertEqual([sites[arm,i] for i in range(9)], [4]*9)

    def test_angle_mirrors(self):
        for panel in ("concrete","stone"):
            for arm in ARMS[:4]:
                count = Counter((sign(r),row[5],row[6]) for r in range(1,7)
                                for row in assignments(panel,r,ARMS[:4]) if row[1] == arm)
                self.assertEqual(len(count),12)
                self.assertEqual(set(count.values()),{1})

    def test_other_treatments(self):
        test = ("A","G","K","S")
        for panel, size in (("obstruction",8),("materials",12),("bearings",12)):
            layouts = Counter((tuple(row[2:]),sign(r)) for r in range(1,size+1)
                        for row in assignments(panel,r,test) if row[1]=="G")
            self.assertEqual(len(layouts),size*2)
            self.assertEqual(set(layouts.values()),{1})
        balance = Counter()
        for r in range(1,17):
            rows = assignments("townBurst",r,test)
            self.assertEqual(len(set(row[1] for row in rows)),1)
            balance[rows[0][1],rows[0][-1],r%4 in (0,3)] += 1
        self.assertEqual(len(balance),16)
        self.assertEqual(set(balance.values()),{1})

    def test_injection(self):
        self.assertRaises(ValueError, once, "a a", "a", "b")
        self.assertRaises(ValueError, once, "", "a", "b")
        for detailed in (False,True):
            code = selector(detailed).decode()
            self.assertEqual("RC_rows" in code, detailed)
            self.assertEqual("diag_tickTime" in code, detailed)
            for command in ("doMove ", "moveTo ", "doFollow ", "doStop ", "setVariable ", "reveal ", "sleep "):
                self.assertNotIn(command, code)

    def test_reference_budgets(self):
        from reference import reference
        from read_reference import BUDGETS, winners
        body = reference().decode()
        self.assertNotIn("_rcState set [1,0]",body)
        self.assertIn("_rcState set [1,(_rcState select 1)-1]",body)
        rows = [["snapshot",0,"knowledge","evade","ready",False,False,[],[True],102]]
        for label in BUDGETS:
            count = 0 if label in ("stock","price","old") else 2 if label in ("objects","verify") else 1
            rows.extend([["audit",0,label,0,[0,0],1,"ready",102,0,0,[[5,0,0],[-6,0,0]][:count]],
                         ["auditOption",0,label,0,"press",0]])
        self.assertEqual(len(winners(rows,"refPair")),len(BUDGETS))
        rows[-2][10].pop()
        self.assertRaises(ValueError,winners,rows,"refPair")

    def test_repeated_actor(self):
        self.assertRaises(ValueError,assignments,"course",1,["A","B","C","A"])


class Outcome(unittest.TestCase):
    @staticmethod
    def sample(t, x=0, exposed=False, alive=True):
        return ["sample",0,t,[x,0,0],0,0,"STAND","",exposed,False,False,0,alive,True]

    def test_deadline(self):
        samples = [self.sample(10+i/10) for i in range(11)]
        self.assertEqual(kept(samples,[2.2,0,0]),(1,10))
        self.assertEqual(kept(samples,[]),(0,None))
        for row in samples:
            row[2] += .01
        self.assertEqual(kept(samples,[0,0,0]),(0,None))

    def test_breaks(self):
        seq = [self.sample(i/10) for i in range(16)]
        for change in (self.sample(.8,2.201),self.sample(.8,0,True),self.sample(.8,0,False,False)):
            samples = copy.deepcopy(seq)
            samples[8] = change
            self.assertEqual(kept(samples,[0,0,0]),(.7,None))

    def test_late_events(self):
        from read_street import validate
        meta = {"world":"Altis", "params":["detail","street",60,1],
                "design":["Altis",True,False,assignments("street",1,ARMS[:4])]}
        data = [["field",1,0,0,False,False]]
        for site,arm,_ in meta["design"][3]:
            for i in range(9):
                actor = site*10+i
                data.append(["spawn",actor,site,arm if i<6 else "A",[],0,False])
                if i<6:
                    data.extend(["live",actor,t,t/4,True,*([0]*10),True] for t in range(240))
        data.append(["fieldEnd",61.01,240,0])
        late = ["fired",0,61.1,False]
        validate(meta,data+[["postField",0,late]])
        self.assertRaises(ValueError,validate,meta,data+[late])
        self.assertRaises(ValueError,validate,meta,data[:-1]+[late,data[-1]])

    def test_street_cutoff(self):
        from read_street import decisions
        meta = {"design":["Altis",True,True,[[0,"G",0]]],"params":["detail","street",60,1],"run":"check"}
        pick = ["choose",0,1,0,100,100,1,"incoming fire","ready","evade","knowledge","","",0,0,1,
                [0,0],"cover",55,[2,2,0],[],[],"bounded",False,True]
        option = ["option",0,1,"cover",55,[2,2,0],2,"full",0]
        rows = [["field",0],pick,option]
        for i in range(44):
            rows.append(["live",0,i,i/4,True,[2,2,0],0,0,"",0,i<40,1])
        result, = decisions(meta,rows)
        self.assertEqual((result["observed"],result["completed"]),(0,None))
        rows.append(["live",0,44,11.02,True,[2,2,0],0,0,"",0,False,1])
        result, = decisions(meta,rows)
        self.assertEqual((result["observed"],result["completed"]),(1,1))
        rows[-1] = ["live",0,44,11.02,False]
        result, = decisions(meta,rows)
        self.assertEqual((result["censor"],result["completed"]),("death",None))

    def test_mission_tie(self):
        entries = [dict(a="A",b="D",run=run,sustain=value,changed=1) for run,value in
                   [("one",1),("one",-1),("two",1)]]
        pair, = signs(entries)
        self.assertEqual((pair["missions"],pair["tied"],pair["better"],pair["differencePP"]),(2,1,1,50))


if __name__ == "__main__":
    unittest.main()
