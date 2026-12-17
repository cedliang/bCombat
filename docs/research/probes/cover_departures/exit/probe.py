"""Extend the departure journal with a read-only opportunity test at release."""
from pathlib import Path
import sys
from unittest.mock import patch

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import launch

original = launch.inputs


def inputs(no_cover=False):
    files = original(no_cover)
    marker = b"    private _cdU = _this select 0;\n    [_cdU,\"owner\""
    extra = b"""    if (CD_live && {time-CD_zero<62} && {_this select 1 == "cover"} && {_this select 2 == "released"}
            && {(_this select 0) in CD_blue}) then { [_this select 0] call CX_read };
"""
    observe = files["observe.sqf"]
    if observe.count(marker) != 1:
        raise ValueError("departure journal changed")
    files["observe.sqf"] = (HERE/"check.sqf").read_bytes() + observe.replace(marker, extra + marker)
    return files


if __name__ == "__main__":
    with patch.object(launch, "inputs", inputs):
        launch.main()
