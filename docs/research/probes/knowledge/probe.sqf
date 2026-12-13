// Four separate fields on VR. A role is the designated recipient of the cue,
// not an assertion about what that observer actually perceived.
private _places = [[2200, 2200], [6200, 2200], [2200, 6200], [6200, 6200]];
if (_case in ["walk", "mirror"]) exitWith { call compile preprocessFileLineNumbers "walk.sqf" };
private _plans = switch (_case) do {
	case "pilot": { [[0, 0, 0]] };
	case "late";
	case "edge";
	case "sight";
	case "sparse": { [[0, 0, 0], [0, 0, 18], [1, 0, 0], [1, 0, -18]] };
	case "lateSwap";
	case "edgeSwap";
	case "reverse": { [[1, 0, 18], [1, 0, 0], [0, 0, -18], [0, 0, 0]] };
	case "expiry": { [[0, 0, 18], [1, 0, 0], [0, 4, 0], [1, 1, -18]] };
	case "scripts": { [[0, 4, 18], [1, 4, 0], [0, 1, 0], [1, 0.5, -18]] };
	case "swap": { [[1, 1, 0], [0, 0.5, 18], [1, 4, -18], [0, 4, 0]] };
	default { [] };
};
if (_plans isEqualTo []) exitWith { false };
private _sparse = _case == "sparse";
private _wallAt = {
	params ["_pos"];
	private _wall = createVehicle ["Land_CncWall4_F", _pos, [], 0, "CAN_COLLIDE"];
	_wall setDir 0;
	_wall
};
for "_trial" from 1 to _cycles do {
	private _fields = [];
	private _units = [];
	private _screens = [];
	private _subjects = [];
	BCR_shots = 0;
	private _lock = {
		_this disableAI "MOVE";
		_this disableAI "FIREWEAPON";
		_this setUnitPos "UP";
		(group _this) setCombatMode "BLUE";
		_this addEventHandler ["FiredMan", { BCR_shots = BCR_shots + 1 }];
		_units pushBack _this;
	};
	{
		_x params ["_role", "_boost", "_shift"];
		private _field = _forEachIndex;
		(_places select _field) params ["_cx", "_cy"];
		private _observers = [];
		private _walls = [];
		private _targetPos = [_cx, _cy + 34, 0];
		{
			private _pos = [_cx + _x * 0.9412, _cy + 2, 0];
			private _wall = [_pos] call _wallAt;
			_walls pushBack [_pos, _wall];
			_screens pushBack _wall;
			private _at = [_cx + _x, _cy, 0];
			private _u = if (_forEachIndex == 1) then {
				(group (_observers select 0)) createUnit ["B_Soldier_F", _at, [], 0, "NONE"]
			} else {
				[west, _at] call BCT_spawnUnit
			};
			_u setPosATL _at;
			_u setDir (_u getDir _targetPos);
			_u doWatch [_cx, _cy + 34, 1.5];
			_observers pushBack _u;
		} forEach [-9, 9, 27];
		{ _x call _lock } forEach _observers;
		private _order = [_observers select _role, _observers select (1 - _role), _observers select 2];
		_fields pushBack [_field, _order, objNull, _walls select _role, _boost, _targetPos, _shift];
	} forEach _plans;
	// A screened control occasionally had a positive sight time before the cue.
	// Let all geometry settle before creating any subject.
	sleep 1;
	isNil {
		{
			private _pos = _x select 5;
			private _target = [east, _pos] call BCT_spawnUnit;
			_target disableAI "ALL";
			_target setPosATL _pos;
			_target call _lock;
			_subjects pushBack _target;
			_x set [2, _target];
		} forEach _fields;
	};
	sleep 1.5;
	private _acquired = [];
	private _badViews = 0;
	private _badUnits = 0;
	private _contamination = 0;
	private _reads = 0;
	private _sample = {
		params ["_phase"];
		isNil {
			private _t = time;
			_reads = _reads + 1;
			{
				_x params ["_i", "_order", "_target", "", "_boost"];
				["truth", _trial, _i, _phase, _t, getPosASL _target, aimPos _target, eyePos _target] call BCR_log;
				{
					private _u = _x;
					private _who = _forEachIndex;
					private _v = [_u, "VIEW", _target];
					private _view = [_v checkVisibility [eyePos _u, eyePos _target],
						_v checkVisibility [eyePos _u, aimPos _target], _v checkVisibility [aimPos _u, aimPos _target]];
					private _open = _phase == "cue" && { _who == 0 } && { _boost == 0 };
					if (if (_open) then { selectMin _view < 0.9 } else { selectMax _view > 0.01 }) then {
						_badViews = _badViews + 1;
					};
					private _raw = _u targetKnowledge _target;
					_raw set [4, str (_raw select 4)];
					private _about = _u knowsAbout _target;
					if (_phase == "cue" && { _who == 0 } && { _about > 0 }) then { _acquired pushBackUnique _i };
					if ((_phase == "pre" || { _who == 2 }) && { _about > 0 || { _raw select 0 } || { _raw select 1 } || { _raw select 2 >= 0 } }) then {
						_contamination = _contamination + 1;
					};
					private _hide = _u getHideFrom _target;
					private _wrapped = if (_loaded) then { [_u, _target] call bcombat_fnc_get_target_knowledge } else { [] };
					private _listed = _target in (_u targets [true, 500]);
					private _foreign = _subjects findIf { _x != _target && { _u knowsAbout _x > 0 } };
					if (_foreign >= 0 || { !local _u } || { !local _target } || { !alive _u } || { !alive _target }
						|| { (leader _u == _u) != (_who == 2 || { _who == ((_plans select _i) select 0) }) }) then {
						_badUnits = _badUnits + 1;
					};
					["sample", _trial, _i, _phase, _t, _who, _view, _raw, _about, _hide, _wrapped, _listed, eyeDirection _u, behaviour _u] call BCR_log;
				} forEach _order;
			} forEach _fields;
		};
	};
	{
		_x params ["_i", "_order", "_target", "", "_boost", "", "_shift"];
		["roles", _trial, _i, _boost, _shift, _order apply {
			[owner _x, groupId group _x, leader _x == _x, getPosASL _x, _x getVariable ["bcombat_init_done", false],
				_loaded && { [_x] call bcombat_fnc_in_scope }, _loaded && { [_x] call bcombat_fnc_is_in_detail_range }]
		}, owner _target] call BCR_log;
	} forEach _fields;
	["pre"] call _sample;
	sleep 0.5;
	["pre"] call _sample;
	if (_contamination + _badUnits + _badViews + BCR_shots > 0) exitWith {
		["invalid pre-cue control"] call BCT_fail;
		[_units + _screens] call BCT_cleanup;
	};
	isNil {
		{
			_x params ["_i", "_order", "_target", "_screen", "_boost"];
			if (_boost == 0) then {
				deleteVehicle (_screen select 1);
			} else {
				(_order select 0) reveal [_target, _boost];
			};
			["cue", _trial, _i, time] call BCR_log;
		} forEach _fields;
	};
	private _observe = {
		params ["_phase", "_duration"];
		private _end = time + _duration;
		private _begin = time;
		while { time < _end } do {
			[_phase] call _sample;
			private _delay = if (_sparse) then { 1 } else {
				switch (true) do {
					case (_phase == "cue" || { time - _begin < 5 }): { 0.05 };
					case (time - _begin < 16): { 0.25 };
					default { 1 };
				}
			};
			sleep (_delay min ((_end - time) max 0.001));
		};
	};
	// Destruction of a screen can be deferred until the end of the frame.
	sleep 0.01;
	["cue", 10] call _observe;
	isNil {
		{
			_x params ["_i", "", "", "_screen", "_boost"];
			if (_boost == 0) then { _screens pushBack ([_screen select 0] call _wallAt) };
			["close", _trial, _i, time] call BCR_log;
		} forEach _fields;
	};
	private _delay = switch (_case) do {
		case "edge";
		case "edgeSwap": { 0.05 };
		case "expiry";
		case "late";
		case "lateSwap": { 10 };
		default { 2 };
	};
	["closed", _delay] call _observe;
	isNil {
		{
			_x params ["_i", "", "_target", "", "", "_pos", "_shift"];
			if (_shift != 0 && { local _target } && { alive _target }) then {
				_target setPosATL (_pos vectorAdd [_shift, 0, 0]);
			};
			["step", _trial, _i, time] call BCR_log;
		} forEach _fields;
	};
	["hidden", _window] call _observe;
	["end"] call _sample;
	["checks", _trial, _reads, _badViews, _badUnits, BCR_shots, _acquired, _contamination] call BCR_log;
	[count _acquired, count _plans, "all cue recipients should acquire"] call BCT_assertEqual;
	[_contamination, 0, "pre or separate control already knows subject"] call BCT_assertEqual;
	[_badViews, 0, "unexpected VIEW samples"] call BCT_assertEqual;
	[_badUnits, 0, "foreign knowledge, group or locality drift"] call BCT_assertEqual;
	[BCR_shots, 0, "subject and observers must be quiet"] call BCT_assertEqual;
	[_units + _screens] call BCT_cleanup;
};
BCR_shots = nil;
true
