"""Generate the observer from the pinned departures source, plus issue witnesses."""

from pathlib import Path
import re

HERE = Path(__file__).resolve().parent


def observed():
    source = (HERE.parent / "cover_departures" / "observe.sqf").read_text()
    key = "then {waypointPosition [_group,_index]} else {[]}]"
    assert source.count(key) == 1
    source = source.replace(
        key,
        key[:-1]
        + """,
        unitCombatMode _u,combatMode group _u,attackEnabled group _u,
        ["TARGET","AUTOTARGET","PATH","MOVE","AUTOCOMBAT"] apply {_u checkAIFeature _x},
        _u getVariable ["bcombat_peek_stance",""],stopped _u,getSuppression _u,
        [_u,"via",""] call bcombat_fnc_cover_field,CD_red apply {alive _x},
        _u getVariable ["bcombat_fire_stopped",false],_u getVariable ["AA_brake",false]]""",
    )
    source = source.replace("if (CD_gone)", "if (CD_gone || {!alive _u})", 1)
    source = source.replace(
        "if (_observe) then", 'if (_observe && {_name in ["poll","shot","claim","owner"]}) then'
    )
    source = source.replace(
        '    _u addEventHandler ["FiredMan"',
        '''
    if (_u in CD_red) then {
        _u addEventHandler ["Suppressed",{
            if (!CD_live) exitWith {};
            params ["_who","_d","_shooter","_instigator","_proj"];
            CD_rows pushBack ["pass",time-CD_zero,CD_red find _who,
                [_d,CD_blue find _shooter,CD_blue find _instigator,_proj getVariable ["CD_id",-1]]];
        }];
    };
    _u addEventHandler ["FiredMan"''',
    )
    # Log issued commands in copies of the original functions only, in all loaded arms.
    additions = []
    for module in ("task", "suppression", "initiative", "owner", "geometry"):
        data = (HERE.parents[3] / "addons" / "main" / "lib" / (module + ".sqf")).read_text()
        for func in re.findall(r"^bcombat_fnc_\w+ = \{.*?^\};", data, re.M | re.S):
            marks = 0
            lines = []
            for line in func.splitlines():
                code = line.split("//")[0]
                for cmd in (
                    "doTarget",
                    "doFire",
                    "doWatch",
                    "suppressFor",
                    "moveTo",
                    "doFollow",
                    "doMove",
                    "reveal",
                ):
                    pattern = r"_unit " + cmd + r" [^;]+;"
                    match = re.search(pattern, code)
                    if match:
                        statement = match[0]
                        tag = cmd + ("Null" if "objNull" in statement else "")
                        before = f'[_unit,"issue",["{module}","{tag}"]] call CD_event; '
                        if cmd in ("doFire", "doTarget") and tag == cmd:
                            line = line.replace(
                                statement,
                                'if (AA_arm in ["strip","bare"]) then {[_unit,"omit",["'
                                + module
                                + '","'
                                + tag
                                + '"]] call CD_event} else {'
                                + before
                                + statement
                                + "};",
                            )
                        else:
                            line = line.replace(statement, before + statement)
                        marks += 1
                lines.append(line)
            if marks:
                additions.append("\n".join(lines))
    assert len(additions) >= 8
    return {"observe.sqf": source.encode(), "issues.sqf": "\n".join(additions).encode()}
