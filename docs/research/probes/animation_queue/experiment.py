"""Run from the historical harness checkout, with the archived cover_freeze directory."""
import argparse
from pathlib import Path
import shutil
import sys
from tempfile import TemporaryDirectory
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
FREEZE = Path("docs/research/probes/cover_freeze").resolve()
if not __debug__:
    raise SystemExit("enable Python assertions for the confirmation checks")
sys.path.insert(0, str(FREEZE / "confirmation"))
import replay

launch = replay.launch
run = launch.run


def calibrate(log):
    with TemporaryDirectory() as temp:
        root = Path(temp)
        shutil.copy(run.HERE / "server.sqf", root)
        topic = root / HERE.name
        topic.mkdir()
        for name in ("probe.sqf", "frames.sqf"):
            shutil.copy(HERE / name, topic)
        with patch.object(run, "HERE", root), patch.object(run, "BASE", launch.BASE), \
             patch.object(sys, "argv", ["run.py", HERE.name, "--mode", "native",
                                        "--case", "calibration", "--window", "9", "--log", str(log)]):
            if run.main():
                raise SystemExit("invalid calibration")


def insert(file, marker, before="", after=""):
    text = file.read_text()
    if text.count(marker) != 1:
        raise ValueError(f"unexpected fixture at {marker}")
    file.write_text(text.replace(marker, before + marker + after))


def observe(panel, rotation, dest):
    # Only the generated mission gets these hooks. Leave the scheduled 10 Hz
    # stimulus, ordinary owner/event records and original acceptance checks intact.
    with TemporaryDirectory() as temp:
        folder = Path(temp) / FREEZE.name
        folder.mkdir()
        for script in FREEZE.glob("*.sqf"):
            shutil.copy(script, folder)
        shutil.copy(HERE / "frames.sqf", folder)
        entry = folder / "probe.sqf"
        insert(entry, "private _t0 = time;", before='''
call compile preprocessFileLineNumbers "frames.sqf";
(_lanes apply { [_x#0,_x#6,_x#5,_x#1] }) call AQ_start;
''')
        insert(entry, '["clock", _t0, time - _t0, _tick, _gap, _sign] call BCR_log;', after='''
call AQ_finish;
_rows append AQ_rows;
''')
        insert(entry, 'params ["_u", "_path"];', after='''
        if (!isNil "AQ_subjects") then {
            private _lane = AQ_subjects select (AQ_subjects findIf { _x#0 == _u });
            AQ_rows pushBack ["route",_lane#1,time,diag_frameNo,count _path,
                if (_path isEqualTo []) then { [] } else { (_path select -1) vectorDiff (_lane#2) }];
        };
''')
        # Bound the actual command separately from the later owner log. A
        # scheduled function can yield, so keep both frame numbers.
        insert(folder / "variants.sqf", "private _result = _this call BCR_originalTravel;",
               before='''private _aqEnter = [time,diag_frameNo];
    ''', after='''
    private _aqExit = [time,diag_frameNo];
    private _lane = AQ_subjects select (AQ_subjects findIf { _x#0 == _u });
    AQ_rows pushBack ["dispatch",_lane#1,_aqEnter,_aqExit,_result,
        _goal vectorDiff (_lane#2),currentCommand _u,_u knowsAbout (_lane#3)];
''')
        with patch.object(launch, "HERE", folder):
            replay.replay("VR", panel, [rotation], dest)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("mode", choices=("calibrate", "reference", "observe"))
    parser.add_argument("rotations", nargs="*", type=int)
    args = parser.parse_args()
    if run.harness._git("ls-files", "--others", "--exclude-standard", "addons", "tools"):
        parser.error("untracked gameplay or harness files in the pinned checkout")
    if args.mode == "calibrate":
        if args.rotations:
            parser.error("calibration has no rotations")
        calibrate(args.output / "calibration.rpt")
        return
    if not args.rotations or any(r not in range(1, 10) for r in args.rotations):
        parser.error("supply rotation numbers from 1 to 9")
    panel = "suddenGroupOn"
    dest = args.output.resolve() / args.mode
    for rotation in args.rotations:
        log = dest / f"detail-{panel}-{rotation:02d}.rpt"
        if log.exists():
            raise FileExistsError(log)
        if args.mode == "reference":
            replay.replay("VR", panel, [rotation], dest)
        else:
            observe(panel, rotation, dest)


if __name__ == "__main__":
    main()
