"""Small log fragments exercise joins, refusals and the denominator of a house success."""
from collections import Counter, defaultdict
import unittest

import houses
import run


def sample(arm, lines, count=1):
    flags = ",".join(["true" if arm == "all" else "false"] * 3)
    settings = f'["settings",true,true,{flags}]'
    data = [settings, *lines.splitlines(), f'["done",{count},0]', settings]
    return houses.scans(["[EDGES] " + line for line in data], arm)[0]


class Saved(unittest.TestCase):
    def test_losing_watch_and_unidentified_end(self):
        lines = [
            '"[BTF_ROSTER] [[31,3,7,""E"",1,""unit"",""2:218""]]"',
            '[PLACE] ["solve",28.89,31,"fight",11.0016,[[6.99997,"watch"]],false,""]',
            '[BC_ACT] ["OPT",0,28.89,"2:218","cover run","cover",51.22,[["corner","travel"],[3,-10.70]]]',
            '[BC_ACT] ["OPT",0,28.89,"2:218","cover run","cover",51.48,[["travel"],[-11.32]]]',
            '[BC_ACT] ["OPEN","2:23",28.89,"2:218","cover run","incoming fire",51.48]',
            '[PLACE] ["solve",47.992,22,"halt",2.99835,[[0,""]],true,""]',
            '[PLACE] ["solve",118.568,42,"halt",5.9967,[],true,""]',
        ]
        counts, margins = defaultdict(Counter), defaultdict(list)
        houses.history(lines, "all", counts, margins)
        self.assertEqual(margins["all", "watch", False], [(3.26, -.62)])
        self.assertEqual(counts["all", "halt"], dict(search=2, blank=1, **{"end 1": 1, "end 0": 1}))
        with self.assertRaises(ValueError):
            houses.history(lines[:4], "all", counts, margins)

    def test_no_frame_or_live_writes_in_private_question(self):
        # The house observer copies a function of the unmerged corner_places branch.
        if "bcombat_fnc_corner_place = {" not in (run.HERE.parents[3] / "addons/main/lib/corner.sqf").read_text():
            self.skipTest("this checkout has no bcombat_fnc_corner_place")
        source = run.house_observer().decode()
        question = source[source.index("HP_corner_place = {"):source.index("HP_corner_find = {")]
        self.assertIn('[_unit, false] call bcombat_fnc_cover_blacklist_purge', question)
        self.assertIn("call bcombat_fnc_corner_lanes", question)
        self.assertNotIn("bcombat_corner_frame", question)
        self.assertNotIn("setVariable", source)
        self.assertNotIn("call bcombat_fnc_is_in_detail_range", source)
        self.assertIn("HP_frame != diag_frameNo", source)


class Geometry(unittest.TestCase):
    def test_pilot_and_shortlist(self):
        row, = sample("all", """["six",1,7,[2,3],-1,0]
["scan",1,"evade",0,7,6.81744,false,"ineligible","not priced",0,true,true,false,"unknown",0,26.9995,"incoming fire"]""")
        self.assertTrue(row.other)
        self.assertFalse(row.calls)
        row, = sample("all", """["six",1,5,[0,2],2,2]
["look",1,false,true,"fight",2.5,[]]
["scan",1,"fight",0,5,6,false,"blind","available",1,true,true,false,"unknown",0,14,"incoming fire"]""")
        self.assertFalse(row.other)

    def test_first_failure_and_missing_evidence(self):
        data = """["look",1,true,true,"no edge",0,[false,false,[-1,-1,-1],"OOOOOOOOOOOOOXXXX","OOOOOOOOOOOOOOOOOOOOOOOOOOXXXXXXX"]]
["scan",1,"halt",0,1,7,true,"blocked","available",1,true,true,false,"unknown",0,1,"halt"]"""
        row, = sample("all", data)
        self.assertEqual(row.looks[0][2], "no edge")
        with self.assertRaises(ValueError):
            sample("all", data.splitlines()[1])
        with self.assertRaises(ValueError):
            sample("all", data.replace("OOOOOOOOOOOOOXXXX", "O"))

    def test_bracket_and_height_are_independent_of_adjacency(self):
        grid = "O" * 17
        fine = "B" + "O" * 32
        ray = [False, False, [.85, .85, -1], grid, fine]
        self.assertEqual(houses.edge_group(ray), (False, "no complete screen", "BBO", True))
        ray[0:2] = [True, True]
        self.assertEqual(houses.edge_group(ray), (True, "at standoff", "BBO", True))

    def test_veto_and_no_point_cannot_count_as_failed_searches(self):
        veto, unknown = sample("base", """["scan",1,"halt",0,0,-1,false,"","not priced",0,true,true,true,"",0,0,"halt"]
["scan",2,"evade",0,0,-1,false,"","not priced",0,false,true,false,"unknown",0,0,"hit"]""", 2)
        self.assertFalse(veto.examined or unknown.examined)

    def test_counts_by_search_and_before_selection(self):
        data = """["supplement"]
["house",1,["pass","clearance","pass"],[["fight",7,false,false,true,false]],1,1,0,[["watch",4]]]
["house",1,["pass","pass"],[["watch",5,false,false,false,true],["fight",3,false,false,false,false]],0,0,0,[]]
["scan",1,"halt",0,1,4.5,false,"blind","not priced",0,true,true,false,"",2,5,"halt"]
["house",2,["pass","area"],[],0,0,0,[["watch",8]]]
["scan",2,"halt",0,0,-1,false,"","not priced",0,true,true,false,"",1,1,"halt"]"""
        first, second = sample("base", data, 2)
        self.assertTrue(first.has(("fight",)) and first.has(("watch",)))
        self.assertEqual(first.extra(), -1.5)
        self.assertFalse(second.has())
        self.assertEqual(second.discarded, [["watch", 8]])
        with self.assertRaises(ValueError):
            sample("base", data.replace('[["watch",8]]', '[]'), 2)
        with self.assertRaises(ValueError):
            sample("all", data, 2)


if __name__ == "__main__":
    unittest.main()
