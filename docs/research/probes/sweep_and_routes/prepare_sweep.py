"""Put the sweep probe into the team fight of a disposable checkout: prepare_sweep.py CHECKOUT [client]

With "client" the fight is registered as test_cm_sweep, for `run_tests.py --hc -k test_cm_sweep`, and its soldiers belong to
the Headless Client.
"""
import pathlib
import shutil
import sys

here = pathlib.Path(__file__).resolve().parent
mission = pathlib.Path(sys.argv[1]) / "tools/test_harness/bcombat_test.VR"
bench = mission / "bench"
shutil.copy(here / "sweep.sqf", bench / "sweep.sqf")
observer = bench / "teamfight_observer.sqf"


def patch(path, *changes):
    text = path.read_text()
    for old, new in changes:
        assert text.count(old) == 1, old
        text = text.replace(old, new)
    path.write_text(text)


if sys.argv[2:] == ["client"]:
    shutil.copy(here / "sweep_client.sqf", bench / "sweep_client.sqf")
    observer.write_text(observer.read_text() + '\ncall compile preprocessFileLineNumbers "bench\\sweep_client.sqf";\n')
    (mission / "tests/test_cm_sweep.sqf").write_text(
        'BCB_scenarioManifest = [[BCT_currentTest, "broken_ground_24v24_w"]];\n'
        '[[{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 30, 0.2] call BCT_waitUntil, "client connected"] call BCT_assertTrue;\n'
        'call compile preprocessFileLineNumbers "bench\\bench_teamfight.sqf";\n'
        'BCB_scenarioManifest = nil;\n')
    patch(mission / "initServer.sqf", ("private _tests = [\n", 'private _tests = [\n\t["test_cm_sweep", "tests\\test_cm_sweep.sqf"],\n'))
else:
    patch(
        observer,
        ("BTF_observerVersion = 2;\n", 'BTF_observerVersion = 2;\ncall compile preprocessFileLineNumbers "bench\\sweep.sqf";\n'),
        ("	// Main sampling loop (0.5 s", "	call SW_start;\n	// Main sampling loop (0.5 s"),
        ('	removeMissionEventHandler ["EachFrame", _efEh];\n', '	removeMissionEventHandler ["EachFrame", _efEh];\n	[_scenario] call SW_stop;\n'),
    )
