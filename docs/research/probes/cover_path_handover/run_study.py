"""Build a temporary mission over the pinned formation history observer."""
import argparse
from hashlib import sha256
from pathlib import Path
import sys
import tempfile
import subprocess
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(Path("docs/research/probes/formation_path").resolve()))
import experiment as fp
from experiment import PANEL, edit, launch, replay

ORDERS = ("westward", "eastward")
STUDIES = (*ORDERS, "observe", "dry")


def task_source():
    source = subprocess.check_output(["git", "show", f"{replay.commit}:addons/main/lib/task.sqf"])
    if sha256(source).hexdigest() != "62f3809b7b4e734c4c78048a7b66278010e696d39c92a8fad4c00a9732dd3de2":
        raise ValueError("unexpected task revision")
    return source.decode().split("bcombat_fnc_task_move_to_cover = ", 1)[1].split("\n};", 1)[0] + "\n};"


def orders(folder, study, body):
    # Both arms take the regular west decision through native dispatch. Only
    # the argument to the original travel call varies. Do not rewrite _pos,
    # the reservation, the owner target, the original request or the path EH.
    marker = "[_unit, _pos, _moveStance, _planBefore] call bcombat_fnc_cover_travel;"
    body = edit(body, marker, '''
            private _cpOrder = _pos;
            if (((_unit getVariable ["FP_lane",[-1]])#0) >= 6) then {
                private _cpFrom = getPosATL _unit;
                _cpOrder = +_pos;
                _cpOrder set [0, (_cpFrom#0) + CP_sign * abs ((_pos#0) - (_cpFrom#0))];
                _unit setVariable ["CP_script",_thisScript];
            };
            [_unit, _cpOrder, _moveStance, _planBefore] call bcombat_fnc_cover_travel;''')
    marker = "private _issuedAt = time;"
    body = edit(body, marker, marker + '''
        if (!isNil { _unit getVariable "CP_script" }) then {
            [_unit,"isolated"] call FP_capture;
            sleep 6;
            [_unit,"polling"] call FP_capture;
        };''')
    history = folder / "history.sqf"
    marker = 'FP_log pushBack ["fp",_id,time,diag_frameNo,_kind,_extra,'
    history.write_text(edit(history.read_text(), marker, '''
        if (_kind == "frame" && { !isNil { _man getVariable "CP_script" } }) then {
            private _actual = [_man] call bcombat_fnc_cover_issued_move;
            _extra = [
                ((_man getVariable ["bcombat_task",[]]) param [0,scriptNull]) isEqualTo (_man getVariable "CP_script"),
                [_man,"move"] call bcombat_fnc_owner_holds,
                if (_actual isEqualTo []) then { [] } else { _actual vectorDiff _origin },
                _man checkAIFeature "MOVE",_man checkAIFeature "PATH"
            ];
        };
        ''' + marker))
    sign = 1 if study == "eastward" else -1
    return f"CP_sign = {sign};\n", body


def overlay(folder, study, placement):
    fp.overlay(folder, placement)
    body = task_source()
    if study in ORDERS:
        preamble, body = orders(folder, study, body)
    else:
        from instrument import snaps
        preamble, body = snaps(study, body)
    (folder / "capture.sqf").write_text(preamble + "\nCP_task = " + body)
    entry = folder / "probe.sqf"
    marker = 'call compile preprocessFileLineNumbers "history.sqf";'
    text = edit(entry.read_text(), marker, marker + '''
call compile preprocessFileLineNumbers "capture.sqf";
CP_registry = bcombat_task_registry get "bcombat_fnc_task_move_to_cover";
CP_saved = CP_registry#0;
CP_registry set [0,CP_task];
''' + f'["cpStudy","{study}",bcombat_hop_snap_dist] call BCR_log;')
    marker = 'removeMissionEventHandler ["EachFrame",FP_monitor];'
    text = edit(text, marker, marker + '''
CP_registry set [0,CP_saved];
if (!isNil "CP_log") then {
    _rows append CP_log;
    _rows pushBack ["cpCount",count CP_log];
};''')
    entry.write_text(text)


def run(output, study, placement, rotation):
    dest = output.resolve() / study / placement
    log = dest / f"detail-{PANEL}-{rotation:02d}.rpt"
    if log.exists():
        raise FileExistsError(log)
    with tempfile.TemporaryDirectory() as temp:
        folder = Path(temp) / fp.FREEZE.name
        overlay(folder, study, placement)
        with patch.object(launch, "HERE", folder):
            replay.replay("VR", PANEL, [rotation], dest)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("study", choices=STUDIES)
    parser.add_argument("rotation", type=int, choices=(2,4))
    parser.add_argument("placements", nargs="+", choices=("base","west"))
    args = parser.parse_args()
    if launch.run.harness._git("ls-files", "--others", "--exclude-standard", "addons", "tools"):
        parser.error("untracked runtime or harness files")
    for placement in args.placements:
        run(args.output, args.study, placement, args.rotation)
