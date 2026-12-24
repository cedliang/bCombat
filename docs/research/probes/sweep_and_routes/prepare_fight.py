"""Count route answers in every benchmark of a disposable checkout: prepare_fight.py CHECKOUT"""
import pathlib
import shutil
import sys

here = pathlib.Path(__file__).resolve().parent
bench = pathlib.Path(sys.argv[1]) / "tools/test_harness/bcombat_test.VR/bench"
shutil.copy(here / "fight.sqf", bench / "fight.sqf")
helpers = bench / "helpers.sqf"
line = '\ncall compile preprocessFileLineNumbers "bench\\fight.sqf";\n'
if line not in helpers.read_text():
    helpers.write_text(helpers.read_text() + line)
