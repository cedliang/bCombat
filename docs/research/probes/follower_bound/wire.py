"""Add the follower trace to a runner checkout's teamfight benches. Undo with `git checkout -- tools` in that checkout.

    python3 wire.py RUNNER_CHECKOUT
"""
import shutil, sys
from pathlib import Path
bench = Path(sys.argv[1]) / 'tools/test_harness/bcombat_test.VR/bench'
shutil.copy(Path(__file__).with_name('follower_trace.sqf'), bench / 'follower_trace.sqf')
LOAD = 'call compile preprocessFileLineNumbers "bench\\teamfight_layouts.sqf";\n'
for name in ('bench_teamfight.sqf', 'bench_teamfight_altis.sqf'):
    p = bench / name; s = p.read_text()
    if 'follower_trace' in s: continue
    for old, new in ((LOAD, LOAD + 'call compile preprocessFileLineNumbers "bench\\follower_trace.sqf";\n'),
                     ('\t[createHashMapFromArray [\n\t\t["scenario", _name],', '\tFBT_run = true;\n\tFBT_done = false;\n\t[_allUnits] spawn FBT_watch;\n\t[createHashMapFromArray [\n\t\t["scenario", _name],'),
                     ('\t]] call BTF_runObservedFight;\n', '\t]] call BTF_runObservedFight;\n\tFBT_run = false;\n\t[{ FBT_done }, 5, 0.1] call BCT_waitUntil;\n')):
        assert s.count(old) == 1, (name, old, s.count(old)); s = s.replace(old, new)
    p.write_text(s)
