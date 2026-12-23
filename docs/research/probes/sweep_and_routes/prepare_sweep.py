"""Put the sweep probe into the team fight of a disposable checkout: prepare_sweep.py CHECKOUT"""
import pathlib
import shutil
import sys

here = pathlib.Path(__file__).resolve().parent
bench = pathlib.Path(sys.argv[1]) / "tools/test_harness/bcombat_test.VR/bench"
shutil.copy(here / "sweep.sqf", bench / "sweep.sqf")
observer = bench / "teamfight_observer.sqf"
text = observer.read_text()
for old, new in [
    ("BTF_observerVersion = 2;\n", 'BTF_observerVersion = 2;\ncall compile preprocessFileLineNumbers "bench\\sweep.sqf";\n'),
    ("	// Main sampling loop (0.5 s", "	call SW_start;\n	// Main sampling loop (0.5 s"),
    ('	removeMissionEventHandler ["EachFrame", _efEh];\n', '	removeMissionEventHandler ["EachFrame", _efEh];\n	[_scenario] call SW_stop;\n'),
]:
    assert text.count(old) == 1, old
    text = text.replace(old, new)
observer.write_text(text)
