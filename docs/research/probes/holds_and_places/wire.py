"""Put the dry run of holds (place.sqf, holds_probe.sqf) into the teamfight benchmarks of a runner checkout.

    python3 wire.py RUNNER_CHECKOUT          undo with `git checkout -- tools` in that checkout

Use a detached checkout for it and never the branch one works on. The mod is not touched: both arms of an `ab` run
from that checkout carry the same build and the same probe.
"""
import shutil
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
bench = Path(sys.argv[1]) / 'tools/test_harness/bcombat_test.VR/bench'
shutil.copy(HERE / 'place.sqf', bench / 'holds_place.sqf')
shutil.copy(HERE / 'holds_probe.sqf', bench / 'holds_probe.sqf')
LOAD = 'call compile preprocessFileLineNumbers "bench\\teamfight_layouts.sqf";\n'
START = '\t[createHashMapFromArray [\n\t\t["scenario", _name],'
END = '\t]] call BTF_runObservedFight;\n'
for name in ('bench_teamfight.sqf', 'bench_teamfight_altis.sqf'):
    path = bench / name
    text = path.read_text()
    if 'holds_probe' in text:
        continue
    for old, new in ((LOAD, LOAD + 'call compile preprocessFileLineNumbers "bench\\holds_place.sqf";\ncall compile preprocessFileLineNumbers "bench\\holds_probe.sqf";\n'),
                     (START, '\t[_allUnits] call HP_start;\n' + START),
                     (END, END + '\tcall HP_stop;\n')):
        assert text.count(old) == 1, (name, old, text.count(old))
        text = text.replace(old, new)
    path.write_text(text)
print('wired', bench)
