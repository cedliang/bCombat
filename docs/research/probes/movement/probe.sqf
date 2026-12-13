// Each lane receives one request. Collect every sample after dispatch, including
// the frames after a switch, owner release or a reported completion.
private _trace = _case == "inline";
private _mirror = _case in ["west", "crossWest", "changeWest", "ownedWest", "bendWest", "ordersWest", "knownWest", "heldWest"];
private _sign = [1, -1] select _mirror;
private _known = _case in ["known", "knownWest"];
private _cross = _known || _case in ["cross", "crossWest"];
private _owned = _case in ["owned", "ownedWest"];
private _held = _case in ["held", "heldWest"];
private _change = _held || _case in ["change", "changeWest"];
private _bend = _case in ["bend", "bendWest"];
private _prior = _case in ["orders", "ordersWest"];
private _paired = _bend || _cross;
if (!_prior && !_paired && !_owned && !_change && !(_case in ["straight", "west", "inline", "dense"])) exitWith { false };
if (_owned && { _native || { _mode == "excluded" } }) exitWith { false };
private _catalog = [];
if (_owned) then {
	{ _catalog pushBack ["task", _x, "open", "none", false] } forEach [2, 6, 14];
	{ _catalog pushBack ["task", 14, "open", _x, false] } forEach ["stop", "replace", "clear"];
	_catalog pushBack ["task", 6, "bend", "none", false];
	_catalog pushBack ["task", 14, "near", "none", false];
} else {
	{
		private _command = _x;
		switch (true) do {
			case _prior: {
				{
					private _grouped = _x;
					{ _catalog pushBack [_command, 14, "open", _x, false, _grouped] } forEach ["priorEmpty", "priorStop", "priorMove"];
				} forEach [false, true];
			};
			case _change: {
				{ _catalog pushBack [_command, 14, "open", _x, false] } forEach ["none", "delay", "stop", "replace"];
			};
			case _paired: {
				{
					private _attack = _x;
					{ _catalog pushBack [_command, 6, _x, "none", _attack] } forEach ["open", "bend"];
				} forEach ([[false], [false, true]] select _cross);
			};
			default {
				{
					private _geometry = _x;
					{ _catalog pushBack [_command, _x, _geometry, "none", false] } forEach [2, 6, 14];
				} forEach ["open", "near"];
			};
		};
	} forEach ["doMove", "moveTo"];
};
private _all = [];
private _lanes = [];
private _traceRows = [];
private _haveAttack = { currentCommand _this in ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"] };
BCR_shots = 0;
private _prepare = {
	_this disableAI "FIREWEAPON";
	_this setUnitPos "UP";
	_this addEventHandler ["FiredMan", { BCR_shots = BCR_shots + 1 }];
	_all pushBack _this;
};
{
	_x params ["_method", "_distance", "_geometry", "_changeKind", "_attack", ["_grouped", _cross]];
	private _i = _forEachIndex;
	private _spacing = [150, 3000] select _cross;
	private _start = [1100 + (_i mod 3) * _spacing, 1100 + (floor (_i / 3)) * _spacing, 0];
	private _goal = _start vectorAdd [_sign * _distance, 0, 0];
	private _other = _start vectorAdd [0, 14, 0];
	if (_geometry == "near") then {
		private _wall = createVehicle ["Land_CncWall4_F", _goal vectorAdd [0, 1.6, 0], [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		_all pushBack _wall;
	};
	if (_geometry == "bend") then {
		{
			private _wall = createVehicle ["Land_CncWall4_F", _start vectorAdd [3 * _sign, _x, 0], [], 0, "CAN_COLLIDE"];
			_wall setDir 90;
			_all pushBack _wall;
		} forEach [-12, -8, -4, 0, 4, 8, 12];
	};
	private _g = createGroup [west, true];
	if (_grouped) then {
		private _leader = _g createUnit ["B_Soldier_F", _start vectorAdd [-7 * _sign, 0, 0], [], 0, "NONE"];
		_leader disableAI "PATH";
		_leader call _prepare;
	};
	private _u = _g createUnit ["B_Soldier_F", _start, [], 0, "NONE"];
	_u setPosATL _start;
	_u setDir (90 * _sign);
	_u call _prepare;
	_g setCombatMode (["BLUE", "RED"] select _cross);
	_g setBehaviour (["AWARE", "COMBAT"] select _cross);
	if (_cross || _prior) then { _u forceSpeed 0 };
	if (_held || _changeKind == "priorStop") then { doStop _u };
	if (_changeKind == "priorMove") then { _u doMove _other };
	private _e = objNull;
	if (_known && !_attack) then {
		_u disableAI "TARGET";
		_u disableAI "AUTOTARGET";
	};
	if (_attack || _known) then {
		_e = [east, _start vectorAdd [0, 90, 0]] call BCT_spawnUnit;
		_e disableAI "ALL";
		_e call _prepare;
	};
	_lanes pushBack [_i, _u, _start, _goal, _other, _method, _changeKind, _e, _attack, _geometry];
} forEach _catalog;
sleep 2;
if (_cross) then {
	{
		_x params ["", "_u", "", "", "", "", "", "_e"];
		if (!isNull _e) then { { if (local _x && { alive _x }) then { _x reveal [_e, 4] } } forEach units group _u };
	} forEach _lanes;
	[{ _lanes findIf { (_x select 8) && { !((_x select 1) call _haveAttack) } } < 0 }, 19, 0.1] call BCT_waitUntil;
};
private _switched = [];
private _bad = 0;
private _reads = 0;
private _sample = {
	params ["_phase", "_lane"];
	_lane params ["_i", "_u", "_start", "_goal", "_other"];
	private _ep = expectedDestination _u;
	private _pos = _ep param [0, []];
	private _plan = if (count _pos >= 2) then { _pos vectorDiff _start } else { [] };
	private _owner = if (_loaded) then {
		[[_u, "move"] call bcombat_fnc_owner_holds, [_u] call bcombat_fnc_cover_moving,
			([_u] call bcombat_fnc_cover_hold) isNotEqualTo [], [_u, "via", ""] call bcombat_fnc_cover_field]
	} else { [] };
	private _row = ["move", _i, _phase, time, diag_frameNo, (getPosATL _u) vectorDiff _start, velocity _u,
		currentCommand _u, _plan, _ep param [1, ""], unitReady _u, moveToCompleted _u, moveToFailed _u,
		getForcedSpeed _u, _owner, formationLeader _u == _u, animationState _u];
	if (_trace) then { _row call BCR_log } else { _traceRows pushBack _row };
	_reads = _reads + 1;
};
private _issued = time;
isNil {
	{
		_x params ["_i", "_u", "_start", "_goal", "_other", "_method", "_changeKind", "_e", "_attack", "_geometry"];
		if (!alive _u || { !local _u }) then { _bad = _bad + 1; continue };
		private _view = [_u, "VIEW", objNull] checkVisibility [
			AGLToASL (_start vectorAdd [0, 0, 1.4]), AGLToASL (_goal vectorAdd [0, 0, 1.4])];
		["lane", _i, _method, _changeKind, _geometry, _attack, _u call _haveAttack, _start,
			_goal vectorDiff _start, _other vectorDiff _start, _view, owner _u, time, _u == leader group _u, getDir _u,
			if (isNull _e) then { -1 } else { _u knowsAbout _e },
			{ _u knowsAbout _x > 0 && { _x != _e } } count (_all select { _x isKindOf "CAManBase" && { side group _x == east } })] call BCR_log;
		["before", _x] call _sample;
		if (_cross) then {
			_u disableAI "TARGET";
			_u disableAI "AUTOTARGET";
			_u doWatch (_goal vectorAdd [0, 0, 1.5]);
			_u forceSpeed -1;
		};
		if (_prior) then { _u forceSpeed -1 };
		if (_changeKind == "delay") then { _u forceSpeed 0 };
		switch (_method) do {
			case "doMove": { _u doMove _goal };
			case "moveTo": { _u moveTo _goal };
			case "task": {
				_u setVariable ["bcombat_owner_log", []];
				private _ok = [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover,
					[[_goal, objNull, 2, createHashMap], objNull, "request"]] call bcombat_fnc_task_set;
				[_ok, format ["owner refused lane %1", _i]] call BCT_assertTrue;
			};
		};
		["issued", _x] call _sample;
	} forEach _lanes;
	_issued = time;
};
while { time - _issued < _window } do {
	sleep ([0.05, 0.001] select (_case == "dense"));
	isNil {
		{
			_x params ["_i", "_u", "_start", "_goal", "_other", "", "_changeKind"];
			if (!alive _u || { !local _u }) then { _bad = _bad + 1; continue };
			["tick", _x] call _sample;
			if (_prior || _changeKind == "none" || { _i in _switched }) then { continue };
			private _readyToChange = if (_changeKind == "delay") then {
				time - _issued >= 3
			} else {
				_u distance2D _goal < 11 && { _u distance2D _goal > 7 }
			};
			if (_readyToChange) then {
				switch (_changeKind) do {
					case "delay": { _u forceSpeed -1 };
					case "stop": { doStop _u };
					case "replace": { _u doMove _other };
					case "clear": { [_u] call bcombat_fnc_task_clear };
				};
				_switched pushBack _i;
				["changed", _x] call _sample;
			};
		} forEach _lanes;
	};
};
{
	_x params ["_i", "_u"];
	if (_loaded) then {
		{ ["claim", _i, _x] call BCR_log } forEach ([_u] call BCT_ownerEntries);
	};
} forEach _lanes;
{ _x call BCR_log } forEach _traceRows;
["moveChecks", _reads, _bad, _switched, BCR_shots] call BCR_log;
[_bad, 0, "invalid movement unit"] call BCT_assertEqual;
[BCR_shots, 0, "unintended shot"] call BCT_assertEqual;
[_all] call BCT_cleanup;
BCR_shots = nil;
true
