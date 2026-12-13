// Engine-only observations, shared with the unloaded control mission.
// Front, peripheral, missed danger FSM and prior sound. The second opening swaps sides.
private _cases = [];
private _all = [];
for "_i" from 0 to (_trials-1) do {
	private _base = [1100 + 3500*(_i mod 2), 1110 + 3500*floor (_i/2), 0];
	private _wall = createVehicle ["Land_Cargo20_blue_F", _base vectorAdd [0,18,0], [], 0, "CAN_COLLIDE"];
	private _u = [west,_base] call BCT_spawnUnit;
	private _e = [east,_base vectorAdd [0,34,0]] call BCT_spawnUnit;
	_e disableAI "ALL";
	_e setPosATL (_base vectorAdd [0,34,0]);
	_u setPosATL _base;
	_u setDir ([0,315] select (_i == 1));
	_u setSkill 1;
	if (!_mobile) then { _u disableAI "MOVE" };
	if (_i == 2) then { _u disableAI "FSM" };
	(group _u) setBehaviour "COMBAT";
	(group _u) setCombatMode (["YELLOW","RED"] select (_i mod 2));
	{ _x allowDamage false; _x allowFleeing 0; _x setUnitPos "UP"; [_x,_i] call BCB_watchTrialUnit } forEach [_u,_e];
	_u setVariable ["subject",_e];
	_u addEventHandler ["FiredMan",{
		params ["_u"];
		private _e = _u getVariable "subject";
		private _key = _u getVariable ["phase","hidden"];
		if (([_u,"VIEW",_e] checkVisibility [eyePos _u,eyePos _e]) <= 0.5) then { _key = "hidden" };
		if (isNil { _u getVariable _key }) then { _u setVariable [_key,time] };
	}];
	_cases pushBack [_u,_e,_base,[]];
	_all append [_u,_e,_wall];
};
sleep 2;
{
	_x params ["_u","_e","_base","_pairs"];
	[([_u,"VIEW",_e] checkVisibility [eyePos _u,eyePos _e]) < 0.01,"screen closed"] call BCT_assertTrue;
	if (_forEachIndex == 3 && { !isNil "bcombat_fnc_soundalert" }) then {
		[_e,objNull,_base vectorAdd [0,34,0],150,1,"gunshot"] call bcombat_fnc_soundalert;
	};
	_pairs pushBack ["before",_u knowsAbout _e];
} forEach _cases;
sleep 1;
{
	_x params ["_phase","_dx","_duration"];
	private _start = time;
	private _frame = diag_frameNo;
	{
		_x params ["_u","_e","_base"];
		_u setVariable ["phase",_phase];
		_e setPosATL (_base vectorAdd [_dx,34,0]);
	} forEach _cases;
	while { time - _start < _duration } do {
		sleep 0.05;
		{
			_x params ["_u","_e"];
			[_u,_e] call BCB_sampleTrialTargets;
			if (_dx == 0 || { ([_u,"VIEW",_e] checkVisibility [eyePos _u,eyePos _e]) <= 0.5 }) then { continue };
			private _raw = _u targetKnowledge _e;
			{
				private _key = _phase + (["Open","Sight","Know","Aim","Assign","Task"] select _forEachIndex);
				if (_x && { isNil { _u getVariable _key } }) then { _u setVariable [_key,time] };
			} forEach [true,(_raw select 2) >= _start,(_raw select 0) || (_raw select 1),
				((_u weaponDirection (currentWeapon _u)) vectorCos ((aimPos _e) vectorDiff (eyePos _u))) > 0.985,assignedTarget _u == _e,(_u getVariable ["bcombat_task",[]]) isNotEqualTo []];
		} forEach _cases;
	};
	if (_dx != 0) then {
		{
			_x params ["_u","","","_pairs"];
			_pairs pushBack [_phase+"Frames",diag_frameNo-_frame];
			{
				private _key = _phase + _x;
				private _when = _u getVariable [_key,-1];
				_pairs pushBack [_key,["na",(_when-_start) toFixed 2] select (_when >= _start)];
			} forEach ["Open","Sight","Know","Aim","Assign","Task",""];
		} forEach _cases;
	};
} forEach [["first",14,[5,1] select _brief],["hidden",0,3],["again",-14,[2.5,0.75] select _brief]];
{
	_x params ["_u","_e","","_pairs"];
	_pairs append [["chase",parseNumber (((_u getVariable ["bcombat_debug_last_move",[]]) param [0,""]) == "chase")],
		["displacement",_u distance2D (_x select 2)],["move",parseNumber (!isNil {_u getVariable "bcombat_debug_last_move"})],["early",parseNumber (!isNil {_u getVariable "hidden"})],["scans",_u getVariable ["scans",0]],
		["candidates",_u getVariable ["candidates",0]],["scanMS",(_u getVariable ["scanMS",0]) toFixed 3],
		["boost",parseNumber (_boost && _haveBoost)],["radar",parseNumber (_scan && _haveScan)]];
	[_name,_forEachIndex,_pairs] call BCB_emit;
} forEach _cases;
[_all] call BCT_cleanup;
