"""Insert observations at unique sites in the hash-checked task copy."""
from pathlib import Path
from experiment import edit

HERE = Path(__file__).resolve().parent


def snaps(study, body):
    preamble = (HERE / "snap.sqf").read_text()
    marker = "private _snapTries = 0;"
    body = edit(body, marker, marker + '''
        private _cpLane = _unit getVariable ["FP_lane",[-1]];
        private _cpWatch = (_cpLane#0) >= 6;''')
    # The ordinary movement guards have already run. Only observe their result.
    marker = "if (\n\t\t\t\t\t!_done && { !_snapUsed }"
    body = edit(body, marker, '''
                if (_cpWatch) then { ["poll",[_done]] call CP_snap };
                ''' + marker)
    marker = "private _slow = vectorMagnitude (velocity _unit) < 2.2;"
    body = edit(body, marker, marker + '''
                        if (_cpWatch) then { ["gate",[_stalled,_underFire,_slow]] call CP_snap };''')
    marker = 'private _plan = [_unit, _pos, "", -1, _slowOrStalled] call bcombat_fnc_hop_probe;'
    body = edit(body, marker, '''
                    private _cpDiff = -1;
                    if (_cpWatch) then { ["try",[_slowOrStalled]] call CP_snap };
                    ''' + marker)
    marker = "if (_slowOrStalled || { _legDiff <= 35 }) then {"
    body = edit(body, marker, "_cpDiff = _legDiff;\n                        " + marker)
    marker = "\n\t\t\t\t};\n\t\t\t\t_done\n\t\t\t};"
    body = edit(body, marker, '''
                    if (_cpWatch) then {
                        ["result",[_plan get "why",count (_plan getOrDefault ["path",[]]),
                            _cpDiff,count _snapPlan > 0]] call CP_snap;
                    };''' + marker)
    marker = '([_plan, [_plan] call _hopArriveArgs, " snap", _pos] call _runHop) params ["_ended", "_notStarted"];'
    body = edit(body, marker, marker + '''
                if (_cpWatch) then { ["finish",[_ended,_notStarted,_hopHandoff#0]] call CP_snap };''')
    if study == "dry":
        preamble += (HERE / "dry.sqf").read_text()
        marker = 'private _cpWatch = (_cpLane#0) >= 6;'
        body = edit(body, marker, marker + " private _cpSpent = false;")
        marker = '["result",[_plan get "why",'
        body = edit(body, marker, '_cpSpent = _snapTries == 4 && { count _snapPlan == 0 };\n                        ' + marker)
        marker = 'if (_cpWatch) then { ["poll",[_done]] call CP_snap };'
        body = edit(body, marker, marker + '''
                if (_cpWatch && { !_done } && { _snapUsed } && { _cpSpent }
                    && { time >= _snapNext } && { time - _progT >= 1.5 }
                    && { _unit distance2D _pos <= bcombat_hop_snap_dist }
                    && { currentCommand _unit == "MOVE" } && { vectorMagnitude velocity _unit <= 0.5 }
                    && { isNil { _unit getVariable "CP_checked" } }) then {
                    _unit setVariable ["CP_checked",true];
                    [_unit,_pos,_cpLane,_thisScript,_progT,_travelUntil] spawn CP_dry;
                };''')
    return preamble, body
