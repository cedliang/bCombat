// Each lane receives a primary request. Collect every sample after dispatch, including
// the frames after a switch, owner release or a reported completion.
private _short = _case in ["short", "shortInline"];
private _trace = _case in ["inline", "shortInline"];
private _mirror = _case == "west" || { _case find "West" >= 0 };
private _site = _case in ["sites", "sitesWest", "sitesLate", "sitesBlank"];
private _sign = [1, -1] select _mirror;
private _clean = _case in ["knownClean", "knownCleanWest"];
if (_clean && { !(call BCR_clearStock) }) exitWith { false };
private _known = _clean || _case in ["known", "knownWest"];
private _cross = _known || _case in ["cross", "crossWest"];
private _raw = _case in ["raw", "rawWest"];
private _owned = _case in ["owned", "ownedWest"];
private _held = _case in ["held", "heldWest"];
private _retry = _case in ["retry", "retryWest"];
private _ring = _site || _retry || _case in ["ring", "ringWest"];
private _change = _held || _case in ["change", "changeWest"];
private _bend = _case in ["bend", "bendWest"];
private _prior = _case in ["orders", "ordersWest"];
private _paired = _bend || _cross;
if (!_ring && !_raw && !_short && !_prior && !_paired && !_owned && !_change && !(_case in ["straight", "west", "inline", "dense"])) exitWith { false };
if (_owned && { _native || { _mode == "excluded" } }) exitWith { false };
private _catalog = [];
if (_owned || _raw) then {
	{ _catalog pushBack ["task", _x, "open", "none", false] } forEach [2, 6, 14];
	{ _catalog pushBack ["task", 14, "open", _x, false] } forEach ["stop", "replace", "clear"];
	_catalog pushBack ["task", 6, "bend", "none", false];
	_catalog pushBack ["task", 14, "near", "none", false];
	if (_raw) then {
		{ _x set [0, "doMove"] } forEach _catalog;
		(_catalog select 5) set [3, "none"];
	};
} else {
	{
		private _command = _x;
		switch (true) do {
			case _site: {
				if (_command == "doMove") then {
					private _variants = ["open", "gap", "ring", "gapCold", "gapUsed", "gapNew", "clearCold", "clearUsed", "clearNew"];
					if (_mirror) then { reverse _variants };
					if (_case == "sitesBlank") then { _variants = _variants apply { "open" } };
					{ _catalog pushBack [_command, 14, _x, "none", false] } forEach _variants;
				};
			};
			case _ring: {
				_catalog pushBack [_command, 14, "open", "none", false];
				{ _catalog pushBack [_command, 14, "ring", _x, false] } forEach ["none", "early", "late"];
				if (_retry) then {
					_catalog pushBack [_command, 14, "gap", "none", false];
					_catalog pushBack [_command, 14, "ring", "reopen", false];
				};
			};
			case _short: {
				if (_command == "doMove") then {
					{
						private _geometry = _x;
						{ _catalog pushBack [_command, _x, _geometry, "none", false] } forEach [1.4, 1.6, 1.8, 2, 2.2, 2.4];
					} forEach ["open", "near"];
				};
			};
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
private _gates = [];
private _walls = [];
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
	private _sections = [];
	if (_ring && _geometry != "open") then {
		private _front = [];
		{
			private _edge = _x;
			{
				if (_geometry == "gap" && { _edge * _sign < 0 }) then { continue };
				private _vertical = createVehicle ["Land_CncWall4_F", _goal vectorAdd [_edge, _x, 0], [], 0, "CAN_COLLIDE"];
				_vertical setDir 90;
				if (_edge * _sign < 0) then { _front pushBack _vertical };
				_all pushBack _vertical;
				_sections pushBack _vertical;
			} forEach [-4, 0, 4];
			{
				private _side = createVehicle ["Land_CncWall4_F", _goal vectorAdd [_x, _edge, 0], [], 0, "CAN_COLLIDE"];
				_side setDir 0;
				_all pushBack _side;
				_sections pushBack _side;
			} forEach [-2, 2];
		} forEach [-4, 4];
		_gates set [_i, _front];
	};
	_walls pushBack _sections;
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
	if (_held || _ring || _changeKind == "priorStop") then { doStop _u };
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
if (_site) then { call compile preprocessFileLineNumbers "sites.sqf" };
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
		getForcedSpeed _u, _owner, formationLeader _u == _u, animationState _u,
		_u checkAIFeature "TARGET", _u checkAIFeature "AUTOTARGET"];
	if (_trace) then { _row call BCR_log } else { _traceRows pushBack _row };
	_reads = _reads + 1;
};
private _second = [];
private _monitor = -1;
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
	if (_ring) then {
		BCR_frameUnits = _lanes apply { [_x select 0, _x select 1, 0, -1] };
		BCR_frames = [diag_frameNo, diag_frameNo, 0, 0];
		_monitor = addMissionEventHandler ["EachFrame", {
			BCR_frames set [3, (BCR_frames select 3) max (diag_frameNo - (BCR_frames select 1))];
			BCR_frames set [1, diag_frameNo];
			BCR_frames set [2, (BCR_frames select 2) + 1];
			{
				if (moveToFailed (_x select 1)) then {
					if ((_x select 2) == 0) then { _x set [3, time] };
					_x set [2, (_x select 2) + 1];
				};
			} forEach BCR_frameUnits;
		}];
	};
};
while { time - _issued < _window } do {
	sleep ([0.05, 0.001] select (_case == "dense"));
	isNil {
		{
			_x params ["_i", "_u", "_start", "_goal", "_other", "", "_changeKind"];
			if (!alive _u || { !local _u }) then { _bad = _bad + 1; continue };
			["tick", _x] call _sample;
			if (_changeKind == "reopen" && { time - _issued >= 16 } && { !(_i in _second) }) then {
				_u doMove _goal;
				_second pushBack _i;
				["again", _x] call _sample;
			};
			if (_prior || _changeKind == "none" || { _i in _switched }) then { continue };
			private _readyToChange = switch (_changeKind) do {
				case "early": { time - _issued >= 1 };
				case "reopen";
				case "late": { time - _issued >= 8 };
				case "delay": { time - _issued >= 3 };
				default { _u distance2D _goal < 11 && { _u distance2D _goal > 7 } };
			};
			if (_readyToChange) then {
				switch (_changeKind) do {
					case "early";
					case "reopen";
					case "late": { { deleteVehicle _x } forEach (_gates select _i) };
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
if (_ring) then {
	removeMissionEventHandler ["EachFrame", _monitor];
	["frames", BCR_frames, diag_frameNo, BCR_frameUnits apply { [_x select 0, _x select 2, _x select 3] }] call BCR_log;
	[(BCR_frames select 2) > 0, "frame observer inactive"] call BCT_assertTrue;
	BCR_frameUnits = nil;
	BCR_frames = nil;
};
{
	_x params ["_i", "_u"];
	if (_ring) then {
		private _start = _x select 2;
		private _goal = _x select 3;
		private _blocked = (_x select 9) == "ring" && { !(_i in _switched) };
		private _v = [_u, "VIEW", objNull] checkVisibility [
			AGLToASL (_start vectorAdd [0, 0, 1.4]), AGLToASL (_goal vectorAdd [0, 0, 1.4])];
		["screen", _i, _v, _blocked] call BCR_log;
		[if (_blocked) then { _v <= 0.01 } else { _v >= 0.9 }, "unexpected final screen"] call BCT_assertTrue;
	};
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
