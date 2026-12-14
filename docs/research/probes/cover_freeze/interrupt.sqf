// Interrupt the stimulus only after detecting a live upright halt.
// The deadline comparison independently brings the task timeout forward in selected lanes.
params ["_u","_s","_goal","_name","_burst","_start","_arm"];
// The longer interruption comparison ignores initial waits. No change to the soldier or order.
private _mid = _case in ["suddenStop","contactStop"];
private _pause = if (_mid) then { _arm mod 3 != 0 } else { !_console && { !_extraSnap } && { _arm mod 2 == 0 } };
private _mark = _u getVariable ["BCR_mark",-1];
if (_mark >= 0) exitWith { _pause && { _tick < _mark + 30 || { _mid && { _arm mod 3 == 2 } } } };
if (_tick > ([70,60] select _mid)) exitWith { false };
private _destination = [_u] call bcombat_fnc_cover_target;
if (_destination isEqualTo [] || { currentCommand _u != "MOVE" } || { stance _u != "STAND" }
    || { !([_u] call bcombat_fnc_cover_moving) } || { [_u] call bcombat_fnc_hop_active }
    || { _mid && { _u distance2D _start < 0.8 } }
    || { _u distance2D _destination <= 2.2 } || { vectorMagnitude velocity _u > 0.5 }
    || { !([_u,_s] call BCB_isExposed) }) exitWith {
    _u setVariable ["BCR_hold",nil];
    false
};
private _heading = getDir _u;
private _shots = count (_u getVariable "BCR_rounds");
private _ref = _u getVariable ["BCR_hold",[]];
if (_ref isEqualTo [] || { _u distance2D (_ref select 1) > 0.4 } || { _shots != _ref select 3 }
    || { _destination isNotEqualTo (_ref select 4) }
    || { abs (((_heading - (_ref select 2) + 540) mod 360) - 180) > 20 }) exitWith {
    _u setVariable ["BCR_hold",[_tick,getPosATL _u,_heading,_shots,_destination,time]];
    false
};
if (time - (_ref select 5) < 1) exitWith { false };
private _events = (_u getVariable "BCR_pass") apply { _x select 0 };
_events append (_u getVariable "BCR_impact");
private _recent = (_events arrayIntersect _events) select { time - _x <= 0.6 };
if (count _recent < 3) exitWith { false };
_u setVariable ["BCR_mark",_tick];
if (_deadline && { _arm mod 4 >= 2 }) then { _u setVariable ["BCR_expire",_destination] };
_rows pushBack ["mark",_arm,_tick,_t,_ref select 0,_pause,_destination,
    count _recent,getUnitState _u,_u distance2D _start,_u getVariable ["bcombat_suppression_level",0]];
_pause
