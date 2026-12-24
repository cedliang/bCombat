// Assertion and fixture helpers for the bCombat headless test suite.

BCT_currentTest = "";
BCT_currentFailures = [];
BCT_currentSkipped = "";

BCT_fail = {
	params [["_msg", "assertion failed"]];
	BCT_currentFailures pushBack _msg;
};

BCT_skip = {
	params [["_reason", "skipped"]];
	BCT_currentSkipped = _reason;
};

BCT_assertTrue = {
	params ["_cond", ["_msg", "expected true"]];
	if (isNil "_cond" || { !(_cond isEqualTo true) }) then {
		[format ["%1 (got %2)", _msg, if (isNil "_cond") then { "<nil>" } else { _cond }]] call BCT_fail;
	};
};

BCT_assertFalse = {
	params ["_cond", ["_msg", "expected false"]];
	if (isNil "_cond" || { !(_cond isEqualTo false) }) then {
		[format ["%1 (got %2)", _msg, if (isNil "_cond") then { "<nil>" } else { _cond }]] call BCT_fail;
	};
};

BCT_assertEqual = {
	params ["_actual", "_expected", ["_msg", "values not equal"]];
	if !(_actual isEqualTo _expected) then {
		[format ["%1 (actual=%2 expected=%3)", _msg, _actual, _expected]] call BCT_fail;
	};
};

BCT_assertNear = {
	params ["_actual", "_expected", ["_tolerance", 0.001], ["_msg", "value outside tolerance"]];
	if (isNil "_actual" || { isNil "_expected" } || { abs (_actual - _expected) > _tolerance }) then {
		[format ["%1 (actual=%2 expected=%3 tol=%4)", _msg, _actual, _expected, _tolerance]] call BCT_fail;
	};
};

BCT_waitUntil = {
	params ["_condCode", ["_timeout", 10], ["_interval", 0.1]];
	private _deadline = diag_tickTime + _timeout;
	private _matched = false;
	while { diag_tickTime < _deadline } do {
		if (call _condCode) exitWith {
			_matched = true;
		};
		sleep _interval;
	};
	if (!_matched) then {
		_matched = call _condCode;
	};
	_matched
};

// Holds this frame for _len seconds and returns how far mission time then lags behind real time, once the next frames
// have run. Mission time gains at most 0.1 s in a frame. A while loop stops after 10,000 rounds in unscheduled code, a
// for loop does not.
BCT_longFrame = {
	params ["_len"];
	private _before = [];
	isNil {
		_before = [time, diag_tickTime];
		for "_i" from 0 to 1e7 do { if (diag_tickTime - (_before select 1) >= _len) exitWith {}; };
	};
	sleep 0.05;
	private _lag = 0;
	isNil { _lag = (diag_tickTime - (_before select 1)) - (time - (_before select 0)); };
	_lag
};

BCT_spawnUnit = {
	params [["_side", west], ["_pos", [2000, 2000, 0]], ["_class", ""]];
	if (_class == "") then {
		_class = switch (_side) do {
			case east: { "O_Soldier_F" };
			case independent: { "I_soldier_F" };
			default { "B_Soldier_F" };
		};
	};
	private _grp = createGroup [_side, true];
	private _unit = _grp createUnit [_class, _pos, [], 0, "NONE"];
	_unit
};

BCT_waitUnitInit = {
	params ["_unit", ["_timeout", 8]];
	[{ !isNull _unit && { _unit getVariable ["bcombat_init_done", false] } }, _timeout, 0.1] call BCT_waitUntil
};

// Records a cover hold through the owner API, as task_move_to_cover leaves one on arrival. It does not stop the
// unit; tests that need the hold's STOP issue doStop themselves.
BCT_fakeCoverHold = {
	params ["_unit", "_anchor", "_destination", "_priorMove", "_holdUntil", "_maxHold"];
	[_unit, _anchor, _destination, _priorMove] call bcombat_fnc_cover_claim_move;
	[_unit, _holdUntil, _maxHold] call bcombat_fnc_cover_hold_begin;
};

// The soldier's decision-log entries (lib/owner.sqf), oldest first; only those of _phase when given.
BCT_ownerEntries = {
	params ["_unit", ["_phase", ""]];
	(_unit getVariable ["bcombat_owner_log", []]) select { _phase == "" || { (_x select 2) == _phase } }
};

// The newest decision-log entry, of _phase when given, else [].
BCT_ownerLastEntry = {
	params ["_unit", ["_phase", ""]];
	private _entries = [_unit, _phase] call BCT_ownerEntries;
	if (_entries isEqualTo []) exitWith { [] };
	_entries select -1
};

BCT_cleanup = {
	params [["_items", []]];
	if !(_items isEqualType []) then {
		_items = [_items];
	};

	private _groups = [];
	{
		if (_x isEqualType objNull) then {
			if (!isNull _x) then {
				private _grp = group _x;
				if (!isNull _grp) then {
					_groups pushBackUnique _grp;
				};
				deleteVehicle _x;
			};
		} else {
			if (_x isEqualType grpNull && { !isNull _x }) then {
				_groups pushBackUnique _x;
			};
		};
	} forEach _items;

	{
		if (!isNull _x && { count units _x == 0 }) then {
			deleteGroup _x;
		};
	} forEach _groups;
};

// Animation-only controls use an inert dummy. Supply a fixed point on both builds,
// replacing only the hostile sight and envelope check until the case ends.
BCT_beginThrowControl = {
	BCT_originalExposure = missionNamespace getVariable ["bcombat_fnc_smoke_exposure", {}];
	bcombat_fnc_smoke_exposure = { 1 };
	BCT_throwSettings = [bcombat_allow_smoke_grenades, bcombat_degradation_distance];
	bcombat_allow_smoke_grenades = true;
	bcombat_degradation_distance = -1;
};

BCT_throwArgs = {
	params ["_unit","_dummy","_type"];
	if (_type != "smoke" || { isNil "bcombat_fnc_order_snapshot" }) exitWith { [_dummy,_type] };
	private _pair = [_unit,"smoke"] call bcombat_fnc_find_throwable;
	private _fix = [eyePos _dummy, _unit distance _dummy, time];
	[_dummy, _type, _pair param [1,""], [_fix,_pair,[_unit] call bcombat_fnc_order_snapshot,time,1,true]]
};

BCT_endThrowControl = {
	bcombat_fnc_smoke_exposure = BCT_originalExposure;
	if (isNil "bcombat_fnc_order_snapshot") then { bcombat_fnc_smoke_exposure = nil; };
	bcombat_allow_smoke_grenades = BCT_throwSettings select 0;
	bcombat_degradation_distance = BCT_throwSettings select 1;
	BCT_throwSettings = nil;
	BCT_originalExposure = nil;
};
