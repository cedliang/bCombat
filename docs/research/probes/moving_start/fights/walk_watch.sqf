// The last metres of a walk to cover (doMove or moveTo, no hop running) and ten seconds after them. It changes nothing.
// Goes in front of a scene of run.py (--extra), or into a scratch build whose XEH_postInit.sqf ends with it.
//
//   [WW] S  ten samples a second from 3 m before the spot: walk, time, metres from the spot, command, planning mode, whether
//           Arma calls the moveTo complete, speed, stance, his own cover test 0.6 m up against the threat the cover was
//           chosen for (left, middle and right, 1 screened), body heading off the way to the spot, how many enemies who
//           know him have a line to 0.6 m above his feet
//   [WW] X  the frame in which bCombat gives its STOP, before it does: walk, time, soldier, metres, command, planning mode,
//           moveTo complete, speed, heading off the way to the spot, the cover test, the same at the spot
//   [WW] L  what the owner log says about him from the start of the walk on: walk, time, activity, phase, outcome, reason
WW_n = 0;
WW_on = [];
WW_screen = {
	params ["_unit", "_at", "_threat"];
	private _dir = _at getDir _threat;
	([-0.2, 0, 0.2] apply { parseNumber (([_at vectorAdd [_x * cos _dir, -_x * sin _dir, 0], 0.6, _threat, _unit, objNull] call bcombat_fnc_close_cover_probe) select 0) }) joinString ""
};
WW_state = {
	params ["_unit", "_spot", "_threat"];
	private _at = getPosASL _unit;
	[(_at distance2D _spot) toFixed 2, currentCommand _unit, (expectedDestination _unit) param [1, ""], parseNumber moveToCompleted _unit, (vectorMagnitude velocity _unit) toFixed 1,
		round (((_unit getDir _spot) - getDir _unit + 540) mod 360 - 180), [_unit, _at, _threat] call WW_screen]
};
WW_said = bcombat_fnc_owner_log;
bcombat_fnc_owner_log = {
	params ["_unit", "_activity", "_phase", ["_outcome", ""], ["_reason", ""]];
	private _args = _this;
	isNil {
		if (_activity == "cover" && { _phase == "moving" }) then {
			private _target = [_unit] call bcombat_fnc_cover_target;
			// The threat stands in the cover itself, as the arrival test reads it: the task's arguments.
			private _threat = ((((_unit getVariable ["bcombat_task", []]) param [3, []]) param [0, []]) param [3, createHashMap]) getOrDefault ["threatASL", []];
			if (_outcome in ["doMove", "moveTo"] && { _target isNotEqualTo [] } && { _threat isNotEqualTo [] }) then {
				WW_n = WW_n + 1;
				_unit setVariable ["WW", [WW_n, AGLToASL _target, _threat, -1]];
				WW_on pushBackUnique _unit;
			} else {
				if (_outcome == "direct hop") then { _unit setVariable ["WW", nil]; };
			};
		};
		private _w = _unit getVariable "WW";
		if (!isNil "_w") then { diag_log text format ["[WW] L %1", [_w select 0, time toFixed 2, _activity, _phase, _outcome, _reason] joinString "|"]; };
	};
	_args call WW_said
};
WW_order = bcombat_fnc_owner_move_order;
bcombat_fnc_owner_move_order = {
	params ["_unit", "_point", ["_coverOrder", ""]];
	private _args = _this;
	if (_coverOrder == "STOP") then {
		isNil {
			private _w = _unit getVariable "WW";
			if (!isNil "_w" && { (_w select 3) < 0 }) then {
				_w params ["_n", "_spot", "_threat"];
				_w set [3, time];
				diag_log text format ["[WW] X %1", ([_n, time toFixed 2, netId _unit] + ([_unit, _spot, _threat] call WW_state) + [[_unit, _spot, _threat] call WW_screen]) joinString "|"];
			};
		};
	};
	_args call WW_order
};
WW_next = 0;
addMissionEventHandler ["EachFrame", {
	if (time < WW_next) exitWith {};
	WW_next = time + 0.0999;
	{
		private _unit = _x;
		private _w = _unit getVariable "WW";
		if (isNil "_w" || { !alive _unit }) then { continue };
		_w params ["_n", "_spot", "_threat", "_stop"];
		if (_stop >= 0 && { time > _stop + 10 }) then { _unit setVariable ["WW", nil]; continue };
		if (_stop < 0 && { _unit distance2D _spot > 3 }) then { continue };
		private _low = getPosASL _unit vectorAdd [0, 0, 0.6];
		private _sees = { [side group _x, side group _unit] call BIS_fnc_sideIsEnemy && { _x knowsAbout _unit > 0 } && { ([_x, "FIRE", _unit] checkVisibility [eyePos _x, _low]) > 0.5 } } count allUnits;
		diag_log text format ["[WW] S %1", ([_n, time toFixed 2] + ([_unit, _spot, _threat] call WW_state) + [stance _unit, _sees]) joinString "|"];
	} forEach WW_on;
}];
