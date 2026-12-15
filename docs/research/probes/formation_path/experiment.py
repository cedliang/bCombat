"""Run a disposable overlay from the pinned confirmation checkout."""
import argparse
from pathlib import Path
import shutil
import sys
from tempfile import TemporaryDirectory
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
FREEZE = Path("docs/research/probes/cover_freeze").resolve()
if not __debug__:
    raise SystemExit("enable assertions for the historical reader")
sys.path.insert(0, str(FREEZE / "confirmation"))
import replay

launch = replay.launch
PANEL = "suddenGroupOn"
OFFSETS = {"base": [0, -8, 0], "west": [-3, -7.4162, 0], "east": [3, -7.4162, 0],
           "late": [0, -8, 0]}


def edit(text, marker, replacement):
    if text.count(marker) != 1:
        raise ValueError(f"unexpected fixture at {marker}")
    return text.replace(marker, replacement)


def overlay(folder, condition):
    folder.mkdir()
    for script in FREEZE.glob("*.sqf"):
        shutil.copy(script, folder)
    shutil.copy(HERE / "history.sqf", folder)
    entry = folder / "probe.sqf"
    source = entry.read_text()
    offset = OFFSETS[condition]
    # Mirror only the subject spawn helper, retaining its arguments and group creation.
    helpers = (launch.run.harness.MISSION_SRC_DIR / "tests/helpers.sqf").read_text()
    spawn = helpers.split("BCT_spawnUnit = ", 1)[1].split("\n};", 1)[0] + "\n};"
    made = "private _grp = createGroup [_side, true];"
    spawn = edit(spawn, made, made + '''
    FP_log pushBack ["fpGroup",_arm,time,diag_frameNo,count units _grp];''')
    marker = "private _u = [west, _start, _class] call BCT_spawnUnit;"
    source = edit(source, marker, '''private _u = [west, _start, _class] call FP_spawn;
    [_u,_arm,_start] call FP_attach;''')
    marker = "for \"_i\" from 0 to 8 do {"
    source = edit(source, marker, f'''call compile preprocessFileLineNumbers "history.sqf";
FP_spawn = {spawn}
["fpOffset","{condition}",{offset}] call BCR_log;
{marker}''')
    source = edit(source, "private _back = _start vectorAdd [0,-8,0];",
                  f"private _back = _start vectorAdd ([[0,-8,0],{offset}] select (_arm >= 6));")
    for marker, extra in [
        ('_u forceSpeed 0;', '[_u,"held"] call FP_capture;'),
        ('_u setVariable ["BCR_partner",_other];',
         '[_u,"paired",[getDir _other,["MOVE","PATH","TARGET","AUTOTARGET","FIREWEAPON"] apply { _other checkAIFeature _x }]] call FP_capture;'),
        ('if (_arm >= 6) then { (group _u) selectLeader _other };', '[_u,"role"] call FP_capture;'),
        ('(group _u) setCombatMode "YELLOW";', '''
    _u setVariable ["FP_source",_s];
    [_u,"placed",[(getPosATL _s) vectorDiff _start,(getPosATL _wall) vectorDiff _start,
        (getPosATL (_wall getVariable "BCR_otherWall")) vectorDiff _start]] call FP_capture;'''),
        ('{ deleteVehicle _x } forEach ((_u getVariable "BCR_screen") getVariable "BCR_veil");',
         '[_u,"contact"] call FP_capture;'),
    ]:
        source = edit(source, marker, marker + "\n    " + extra)
    source = edit(source, 'if (_paired && { _tick == 0 }) then { _u forceSpeed -1 };', '''
                if (_paired && { _tick == 0 }) then {
                    [_u,"beforeFree"] call FP_capture;
                    _u forceSpeed -1;
                    [_u,"free"] call FP_capture;
                };''')
    marker = '["clock", _t0, time - _t0, _tick, _gap, _sign] call BCR_log;'
    source = edit(source, marker, marker + '''
removeMissionEventHandler ["EachFrame",FP_monitor];
bcombat_fnc_owner_log = FP_owner;
bcombat_fnc_cover_dispatch = FP_dispatch;
_rows append FP_log;
_rows pushBack ["fpCount",count FP_log];''')
    entry.write_text(source)
    variant = folder / "variants.sqf"
    marker = "private _result = _this call BCR_originalTravel;"
    variant.write_text(edit(variant.read_text(), marker, '''
    private _fpPos = _goal vectorDiff ((_u getVariable "FP_lane")#1);
    [_u,"enter",_fpPos] call FP_capture;
    private _result = _this call BCR_originalTravel;
    [_u,"return",[_result,_fpPos]] call FP_capture;'''))
    if condition == "late":
        # Diagnostic only. Can the same route be reported before the first
        # native cover order? The existing task deadline continues to run.
        marker = '[_u,"enter",_fpPos] call FP_capture;'
        variant.write_text(edit(variant.read_text(), marker, '''
    if (((_u getVariable "FP_lane")#0) >= 6 && { isNil { _u getVariable "FP_late" } }) then {
        _u setVariable ["FP_late",true];
        [_u,"late",_fpPos] call FP_capture;
        sleep 0.75;
    };
    ''' + marker))


def run(root, condition, rotation):
    dest = root.resolve() / condition
    log = dest / f"detail-{PANEL}-{rotation:02d}.rpt"
    if log.exists():
        raise FileExistsError(log)
    with TemporaryDirectory() as temp:
        folder = Path(temp) / FREEZE.name
        overlay(folder, condition)
        with patch.object(launch, "HERE", folder):
            replay.replay("VR", PANEL, [rotation], dest)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("rotation", type=int, choices=[2, 4])
    parser.add_argument("conditions", nargs="+", choices=OFFSETS)
    args = parser.parse_args()
    if launch.run.harness._git("ls-files", "--others", "--exclude-standard", "addons", "tools"):
        parser.error("untracked runtime or harness files")
    for name in args.conditions:
        run(args.output, name, args.rotation)
