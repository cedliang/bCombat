// Natural-occurrence contact-opportunity scenes on e98f9f6.
// Scenes:
//   "team_open" : adapted bench_contact.sqf open_200m (4v4, 200 m, damage on)
//   "duel_open" : adapted bench_contact.sqf duel_120m (1v1, 120 m, damage on)
//   "overlap"   : 1 West rifleman vs 2 walking East contacts (38-43 m) with overlapping openings
//   "staggered" : identical geometry/speeds to overlap, with staggered non-overlapping openings
//   "cqb_team"  : 4v4 armed close-quarters skirmish (48 m) with partial cover walls and real casualties
//
// Observation modes (params[1]):
//   "full"    : raw batch & stage observer + 10 Hz independent visibility observer + passive shot/hit/kill EHs
//   "minimal" : bare danger_handle_queue raw batch logger (zero extra raycasts/reads) + passive shot/hit/kill EHs
//   "quiet"   : zero wrappers on bCombat functions + zero 10 Hz observer; passive shot/hit/kill EHs only

call compile preprocessFileLineNumbers "common.sqf";
call compile preprocessFileLineNumbers "observe.sqf";

params ["_scene", "_obs", "_cycle", "_windowOverride", "_hc"];

CO_activeCase = _scene;
CO_idByNet = createHashMap;
CO_unitById = createHashMap;

if (_obs != "quiet") then {
	call CO_installFallbackCheck;
};
call CO_logSettings;

// Confirm baseline defaults (with degradation_distance = -1 for full-detail on empty server).
[bcombat_enable && { bcombat_degradation_distance == -1 } && { bcombat_danger_fsm_timeout == 0.1 },
	"natural scene requires bcombat_enable, detail=-1, and stock danger FSM timeout 0.1"] call BCT_assertTrue;
[!bcombat_allow_lof_safety && { !bcombat_allow_lof_sidestep },
	"natural scene runs on default gameplay settings (LOF safety off)"] call BCT_assertTrue;

private _window = _windowOverride;
if (_window <= 0) then {
	_window = switch (_scene) do {
		case "team_open": { 45 };
		case "duel_open": { 40 };
		case "overlap": { 36 };
		case "staggered": { 36 };
		case "sudden_pair": { 26 };
		case "cqb_team": { 40 };
		default { 36 };
	};
};

private _origin = [3000, 3000, 0];
private _westUnits = [];
private _eastUnits = [];
private _walls = [];
private _sx = if (_cycle mod 2 == 0) then { -1 } else { 1 };

private _placeWall = {
	params ["_dx", "_dy", ["_dir", 0]];
	private _p = _origin vectorAdd [_dx, _dy, 0];
	private _w = createVehicle ["Land_CncWall4_F", _p, [], 0, "CAN_COLLIDE"];
	_w setDir _dir;
	_w setPosATL _p;
	_walls pushBack _w;
	_w
};

// Build walls BEFORE creating units so initial line-of-sight and navigation start clean.
if (_scene in ["overlap", "staggered"]) then {
	// Left/brief lane screens: hidden behind [-22.4, -9.2], gap [-9.2, -3.6] (~5.6 m, ~1.5-2.0 s at NORMAL walk),
	// center screen [-3.6, +5.8].
	// Right/usable lane: open [+5.8, +14.6] (~8.8 m), hidden behind [+14.6, +24.2].
	// Mirrored on even cycles (_sx = -1) to balance left/right scanner direction.
	{ [_x * _sx, 40, 0] call _placeWall; } forEach [-21.2, -16.4, -11.6, -1.2, 3.4, 17.0, 21.8];
	sleep 0.2;
};

private _shutters = [];
if (_scene == "sudden_pair") then {
	// Two removable initial shutters blocking E0 (-7, 38) and E1 (+7, 38), plus permanent flanking cover walls
	// at (-13.5, 35) and (+13.5, 35) so E0 and E1 can naturally step in and out of cover after simultaneous reveal.
	private _shA = createVehicle ["Land_CncWall4_F", _origin vectorAdd [-2.5 * _sx, 12, 0], [], 0, "CAN_COLLIDE"];
	private _dirA = _origin getDir (_origin vectorAdd [-7 * _sx, 38, 0]);
	_shA setDir _dirA; _shA setPosATL (_origin vectorAdd [(sin _dirA) * 12, (cos _dirA) * 12, 0]);
	private _shB = createVehicle ["Land_CncWall4_F", _origin vectorAdd [2.5 * _sx, 12, 0], [], 0, "CAN_COLLIDE"];
	private _dirB = _origin getDir (_origin vectorAdd [7 * _sx, 38, 0]);
	_shB setDir _dirB; _shB setPosATL (_origin vectorAdd [(sin _dirB) * 12, (cos _dirB) * 12, 0]);
	_shutters = [_shA, _shB];
	_walls append _shutters;
	{ [_x * _sx, 35, 0] call _placeWall; } forEach [-13.5, -18.3, 13.5, 18.3];
	sleep 0.2;
};

if (_scene == "cqb_team") then {
	// Partial staggered cover walls creating moving-behind-cover drops while leaving open firing lanes.
	{ [_x * _sx, 16, 0] call _placeWall; } forEach [-7, 7];
	{ [_x * _sx, 32, 0] call _placeWall; } forEach [-10, 0, 10];
	sleep 0.2;
};

// For overlap/staggered, restrict bCombat to West so East walking targets follow their scripted path cleanly
// while West runs 100% default full-detail bCombat.
private _savedAllowedSides = +bcombat_allowed_sides;
if (_scene in ["overlap", "staggered", "sudden_pair"]) then {
	bcombat_allowed_sides = [west];
};

// Install observer BEFORE spawning units so no early danger batch is missed.
[_obs] call CO_startObserve;

// Spawn scene units.
switch (_scene) do {
	case "team_open";
	case "duel_open": {
		private _size = [1, 4] select (_scene == "team_open");
		private _sep = [120, 200] select (_scene == "team_open");
		{
			_x params ["_side", "_cls", "_dy", "_dir", "_prefix", "_arr"];
			private _grp = createGroup [_side, true];
			for "_i" from 0 to (_size - 1) do {
				private _u = _grp createUnit [_cls, _origin vectorAdd [-2 * (_size - 1) + _i * 4, _dy, 0], [], 0, "NONE"];
				_u setDir _dir;
				_u allowFleeing 0;
				[format ["%1%2", _prefix, _i], _u] call CO_register;
				_arr pushBack _u;
			};
			_grp setBehaviour "AWARE";
			_grp setCombatMode "YELLOW";
		} forEach [[west, "B_Soldier_F", 0, 0, "W", _westUnits], [east, "O_Soldier_F", _sep, 180, "E", _eastUnits]];
	};

	case "cqb_team": {
		{
			_x params ["_side", "_cls", "_dy", "_dir", "_prefix", "_offsets", "_arr"];
			private _grp = createGroup [_side, true];
			{
				private _u = _grp createUnit [_cls, _origin vectorAdd [_x * _sx, _dy, 0], [], 0, "NONE"];
				_u setDir _dir;
				_u allowFleeing 0;
				[format ["%1%2", _prefix, _forEachIndex], _u] call CO_register;
				_arr pushBack _u;
			} forEach _offsets;
			_grp setBehaviour "AWARE";
			_grp setCombatMode "YELLOW";
		} forEach [
			[west, "B_Soldier_F", 0, 0, "W", [-6, -2, 2, 6], _westUnits],
			[east, "O_Soldier_F", 48, 180, "E", [-8, -2.5, 2.5, 8], _eastUnits]
		];
	};

	case "overlap";
	case "staggered": {
		private _grpW = createGroup [west, true];
		private _w0 = _grpW createUnit ["B_Soldier_F", _origin, [], 0, "NONE"];
		_w0 setDir 0;
		_w0 allowFleeing 0;
		_grpW setBehaviour "AWARE";
		_grpW setCombatMode "YELLOW";
		["W0", _w0] call CO_register;
		_westUnits pushBack _w0;

		private _grpE0 = createGroup [east, true];
		private _e0 = _grpE0 createUnit ["O_Soldier_F", _origin vectorAdd [-13 * _sx, 43, 0], [], 0, "NONE"];
		_e0 setPosATL (_origin vectorAdd [-13 * _sx, 43, 0]);
		_e0 setDir (90 * _sx);
		_e0 allowDamage false;
		_e0 allowFleeing 0;
		_e0 setUnitPos "UP";
		{ _e0 disableAI _x; } forEach ["AUTOCOMBAT", "COVER", "SUPPRESSION", "TARGET", "AUTOTARGET", "FSM"];
		_grpE0 setBehaviour "CARELESS";
		_grpE0 setCombatMode "BLUE";
		_grpE0 setSpeedMode "NORMAL";
		["E0", _e0] call CO_register;
		_eastUnits pushBack _e0;

		private _grpE1 = createGroup [east, true];
		private _e1 = _grpE1 createUnit ["O_Soldier_F", _origin vectorAdd [19 * _sx, 43, 0], [], 0, "NONE"];
		_e1 setPosATL (_origin vectorAdd [19 * _sx, 43, 0]);
		_e1 setDir (-90 * _sx);
		_e1 allowDamage false;
		_e1 allowFleeing 0;
		_e1 setUnitPos "UP";
		{ _e1 disableAI _x; } forEach ["AUTOCOMBAT", "COVER", "SUPPRESSION", "TARGET", "AUTOTARGET", "FSM"];
		_grpE1 setBehaviour "CARELESS";
		_grpE1 setCombatMode "BLUE";
		_grpE1 setSpeedMode "NORMAL";
		["E1", _e1] call CO_register;
		_eastUnits pushBack _e1;
	};

	case "sudden_pair": {
		private _grpW = createGroup [west, true];
		private _w0 = _grpW createUnit ["B_Soldier_F", _origin, [], 0, "NONE"];
		_w0 setDir 0;
		_w0 allowFleeing 0;
		_grpW setBehaviour "AWARE";
		_grpW setCombatMode "YELLOW";
		["W0", _w0] call CO_register;
		_westUnits pushBack _w0;

		private _grpE0 = createGroup [east, true];
		private _e0 = _grpE0 createUnit ["O_Soldier_F", _origin vectorAdd [-7 * _sx, 38, 0], [], 0, "NONE"];
		_e0 setPosATL (_origin vectorAdd [-7 * _sx, 38, 0]);
		_e0 setDir 180;
		_e0 allowDamage false; _e0 allowFleeing 0; _e0 setUnitPos "UP";
		{ _e0 disableAI _x; } forEach ["AUTOCOMBAT", "COVER", "SUPPRESSION", "TARGET", "AUTOTARGET", "FSM"];
		_grpE0 setBehaviour "CARELESS"; _grpE0 setCombatMode "BLUE"; _grpE0 setSpeedMode "NORMAL";
		["E0", _e0] call CO_register;
		_eastUnits pushBack _e0;

		private _grpE1 = createGroup [east, true];
		private _e1 = _grpE1 createUnit ["O_Soldier_F", _origin vectorAdd [7 * _sx, 38, 0], [], 0, "NONE"];
		_e1 setPosATL (_origin vectorAdd [7 * _sx, 38, 0]);
		_e1 setDir 180;
		_e1 allowDamage false; _e1 allowFleeing 0; _e1 setUnitPos "UP";
		{ _e1 disableAI _x; } forEach ["AUTOCOMBAT", "COVER", "SUPPRESSION", "TARGET", "AUTOTARGET", "FSM"];
		_grpE1 setBehaviour "CARELESS"; _grpE1 setCombatMode "BLUE"; _grpE1 setSpeedMode "NORMAL";
		["E1", _e1] call CO_register;
		_eastUnits pushBack _e1;
	};
};

private _allUnits = _westUnits + _eastUnits;
private _initOk = true;
{
	if (_x in _westUnits || { bcombat_allowed_sides isEqualTo [] }) then {
		if !([_x, 8] call BCT_waitUnitInit) then { _initOk = false; };
	};
} forEach _allUnits;
[_initOk, format ["%1: all fixture units must initialize", _scene]] call BCT_assertTrue;

// Verify full-detail active on all bCombat-managed units on the AI owner.
private _managedUnits = if (_scene in ["overlap", "staggered", "sudden_pair"]) then { _westUnits } else { _allUnits };
private _detailOk = (_managedUnits findIf { !local _x || { !([_x] call bcombat_fnc_is_in_detail_range) } }) < 0;
[_detailOk, format ["%1: all managed units must be local and in detail range", _scene]] call BCT_assertTrue;

// For overlap/staggered/sudden_pair, verify both East contacts start fully screened and unknown.
if (_scene in ["overlap", "staggered", "sudden_pair"]) then {
	private _w0 = _westUnits select 0;
	private _e0 = _eastUnits select 0;
	private _e1 = _eastUnits select 1;
	private _preVis0 = [_w0, _e0] call bcombat_fnc_visibility;
	private _preVis1 = [_w0, _e1] call bcombat_fnc_visibility;
	private _preSeen0 = ((_w0 targetKnowledge _e0) select 2) >= 0;
	private _preSeen1 = ((_w0 targetKnowledge _e1) select 2) >= 0;
	["preScreen", _scene, _sx, round (_preVis0 * 1000) / 1000, round (_preVis1 * 1000) / 1000, _preSeen0, _preSeen1] call BCR_log;
	[_preVis0 <= 0.05 && { _preVis1 <= 0.05 } && { !_preSeen0 } && { !_preSeen1 },
		format ["%1: East contacts must start screened and unknown (v0=%2 v1=%3 s0=%4 s1=%5)", _scene, _preVis0, _preVis1, _preSeen0, _preSeen1]] call BCT_assertTrue;
};

// Passive shot / hit / kill event handlers (identical across full, minimal, and quiet arms).
CO_shotCount = createHashMap;
CO_firstShot = createHashMap;
CO_hitCount = createHashMap;
CO_firstHit = createHashMap;
CO_t0 = time;

{
	private _u = _x;
	_u addEventHandler ["FiredMan", {
		params ["_who", "_weapon"];
		if (_weapon in ["Throw", "Put"]) exitWith {};
		private _id = [_who] call CO_nameOf;
		CO_shotCount set [_id, (CO_shotCount getOrDefault [_id, 0]) + 1];
		if !(_id in CO_firstShot) then { CO_firstShot set [_id, round ((time - CO_t0) * 1000) / 1000]; };
		private _asg = [assignedTarget _who] call CO_nameOf;
		private _atk = [getAttackTarget _who] call CO_nameOf;
		["shot", round (time * 1000) / 1000, diag_frameNo, _id, _asg, _atk, round (getDir _who)] call BCR_log;
	}];
	_u addEventHandler ["Hit", {
		params ["_victim", "_source", "", "_instigator"];
		private _shooter = [_source, _instigator] select (!isNull _instigator);
		if (isNull _shooter || { side group _shooter == side group _victim }) exitWith {};
		private _sId = [_shooter] call CO_nameOf;
		private _vId = [_victim] call CO_nameOf;
		CO_hitCount set [_sId, (CO_hitCount getOrDefault [_sId, 0]) + 1];
		private _key = format ["%1>%2", _sId, _vId];
		CO_hitCount set [_key, (CO_hitCount getOrDefault [_key, 0]) + 1];
		if !(_sId in CO_firstHit) then { CO_firstHit set [_sId, round ((time - CO_t0) * 1000) / 1000]; };
		["hit", round (time * 1000) / 1000, diag_frameNo, _sId, _vId] call BCR_log;
	}];
	_u addEventHandler ["Killed", {
		params ["_victim", "_killer", "_instigator"];
		private _who = [_killer, _instigator] select (!isNull _instigator);
		["kill", round (time * 1000) / 1000, diag_frameNo, [_victim] call CO_nameOf, [_who] call CO_nameOf] call BCR_log;
	}];
} forEach _allUnits;

// Schedule natural walking legs for overlap / staggered (identical across all observation modes).
private _movePlan = [];
if (_scene == "overlap") then {
	private _e0 = _eastUnits select 0;
	private _e1 = _eastUnits select 1;
	_movePlan = [
		[1.0, _e0, _origin vectorAdd [1 * _sx, 43, 0], "E0_wave1_cross"],
		[1.0, _e1, _origin vectorAdd [9 * _sx, 43, 0], "E1_wave1_open"],
		[7.5, _e1, _origin vectorAdd [20 * _sx, 43, 0], "E1_wave1_hide"],
		[15.0, _e0, _origin vectorAdd [-14 * _sx, 43, 0], "E0_wave2_cross"],
		[15.0, _e1, _origin vectorAdd [9 * _sx, 43, 0], "E1_wave2_open"],
		[21.5, _e1, _origin vectorAdd [20 * _sx, 43, 0], "E1_wave2_hide"],
		[27.5, _e0, _origin vectorAdd [1 * _sx, 43, 0], "E0_wave3_cross"],
		[28.0, _e1, _origin vectorAdd [9 * _sx, 43, 0], "E1_wave3_open"]
	];
};
if (_scene == "staggered") then {
	private _e0 = _eastUnits select 0;
	private _e1 = _eastUnits select 1;
	_movePlan = [
		[1.0, _e0, _origin vectorAdd [1 * _sx, 43, 0], "E0_wave1_cross"],
		[8.0, _e1, _origin vectorAdd [9 * _sx, 43, 0], "E1_wave1_open"],
		[14.5, _e1, _origin vectorAdd [20 * _sx, 43, 0], "E1_wave1_hide"],
		[20.5, _e0, _origin vectorAdd [-14 * _sx, 43, 0], "E0_wave2_cross"],
		[27.5, _e1, _origin vectorAdd [9 * _sx, 43, 0], "E1_wave2_open"]
	];
};
if (_scene == "sudden_pair") then {
	private _e0 = _eastUnits select 0;
	private _e1 = _eastUnits select 1;
	// Action tuple: [elapsed, unit_or_null, dest_or_shutter_flag, tag]
	_movePlan = [
		[1.0, objNull, [], "drop_shutters_simultaneous"],
		[3.2, _e0, _origin vectorAdd [-16 * _sx, 38, 0], "E0_wave1_duck"],
		[9.5, _e1, _origin vectorAdd [16 * _sx, 38, 0], "E1_wave1_duck"],
		[14.5, _e0, _origin vectorAdd [-7 * _sx, 38, 0], "E0_wave2_peek"],
		[14.5, _e1, _origin vectorAdd [7 * _sx, 38, 0], "E1_wave2_peek"],
		[19.5, _e0, _origin vectorAdd [-16 * _sx, 38, 0], "E0_wave2_duck"]
	];
};
private _nextMove = 0;

["start", _scene, _obs, _cycle, _window, _sx, round (CO_t0 * 1000) / 1000, count _westUnits, count _eastUnits] call BCR_log;

// Main observation window.
private _step = if (_obs == "full") then { 0.1 } else { 0.25 };
private _observers = if (_scene in ["overlap", "staggered", "sudden_pair"]) then { _westUnits } else { _allUnits };

while { time - CO_t0 < _window } do {
	private _elapsed = time - CO_t0;
	while { _nextMove < count _movePlan && { _elapsed >= ((_movePlan select _nextMove) select 0) } } do {
		(_movePlan select _nextMove) params ["_at", "_u", "_dest", "_tag"];
		if (isNull _u && { _tag == "drop_shutters_simultaneous" }) then {
			isNil { { if (!isNull _x) then { deleteVehicle _x; }; } forEach _shutters; };
			["move", round (time * 1000) / 1000, diag_frameNo, "SHUTTERS", _tag] call BCR_log;
		} else {
			_u doMove _dest;
			["move", round (time * 1000) / 1000, diag_frameNo, [_u] call CO_nameOf, _tag] call BCR_log;
		};
		_nextMove = _nextMove + 1;
	};

	if (_obs == "full") then {
		private _obsT = round (time * 1000) / 1000;
		private _obsF = diag_frameNo;
		{
			private _u = _x;
			if (!alive _u) then { continue };
			private _uId = [_u] call CO_nameOf;
			private _pos = getPosATL _u;
			private _tName = [_u] call bcombat_fnc_task_get_name;
			private _t = _u getVariable ["bcombat_task", []];
			private _tPrio = if (_tName != "" && { count _t >= 3 }) then { _t select 2 } else { -1 };
			private _tEnemy = "";
			if (_tName == "bcombat_fnc_task_fire") then {
				private _st = _u getVariable "bcombat_fire_state";
				if (!isNil "_st") then { _tEnemy = [_st getOrDefault ["enemy", objNull]] call CO_nameOf; };
			};
			private _uRow = [
				_uId,
				[round ((_pos select 0) * 10) / 10, round ((_pos select 1) * 10) / 10],
				round ((vectorMagnitude (velocity _u)) * 10) / 10,
				round (getDir _u),
				currentCommand _u,
				_tName,
				_tPrio,
				_tEnemy,
				[assignedTarget _u] call CO_nameOf,
				[getAttackTarget _u] call CO_nameOf,
				_u getVariable ["bcombat_suppression_level", 0],
				behaviour _u
			];

			private _pRows = [];
			private _opponents = if (_u in _westUnits) then { _eastUnits } else { _westUnits };
			{
				private _e = _x;
				if (!alive _e) then { continue };
				private _vis = [_u, _e] call bcombat_fnc_visibility;
				private _h = [1.0, 0.35] select (stance _e == "PRONE");
				private _fireLos = (lineIntersectsSurfaces [eyePos _u, (getPosASL _e) vectorAdd [0, 0, _h], _u, _e, true, 1, "FIRE", "GEOM"]) isEqualTo [];
				private _k = _u targetKnowledge _e;
				private _kErr = if ((_k select 0) || { _k select 1 }) then {
					if ((_k select 5) > 999) then { 1000 } else { round ((_k select 5) * 100) / 100 }
				} else { 1000 };
				_pRows pushBack [
					[_e] call CO_nameOf,
					round (_vis * 1000) / 1000,
					_fireLos,
					round ((_u distance _e) * 10) / 10,
					round (([_u, _e] call bcombat_fnc_relativeDirTo) * 10) / 10,
					round ((_u knowsAbout _e) * 100) / 100,
					(_k select 2) > 0,
					_kErr
				];
			} forEach _opponents;
			["obsU", _obsT, _obsF, _uRow, _pRows] call BCR_log;
		} forEach _observers;
	};

	sleep _step;
};

// Emit final mission summary (identical across full, minimal, and quiet arms).
private _wShots = 0;
private _eShots = 0;
private _wHits = 0;
private _eHits = 0;
private _wFirst = -1;
private _eFirst = -1;
private _wFirstHit = -1;
private _eFirstHit = -1;
{
	private _id = [_x] call CO_nameOf;
	_wShots = _wShots + (CO_shotCount getOrDefault [_id, 0]);
	_wHits = _wHits + (CO_hitCount getOrDefault [_id, 0]);
	private _fs = CO_firstShot getOrDefault [_id, -1];
	if (_fs >= 0 && { _wFirst < 0 || { _fs < _wFirst } }) then { _wFirst = _fs; };
	private _fh = CO_firstHit getOrDefault [_id, -1];
	if (_fh >= 0 && { _wFirstHit < 0 || { _fh < _wFirstHit } }) then { _wFirstHit = _fh; };
} forEach _westUnits;
{
	private _id = [_x] call CO_nameOf;
	_eShots = _eShots + (CO_shotCount getOrDefault [_id, 0]);
	_eHits = _eHits + (CO_hitCount getOrDefault [_id, 0]);
	private _fs = CO_firstShot getOrDefault [_id, -1];
	if (_fs >= 0 && { _eFirst < 0 || { _fs < _eFirst } }) then { _eFirst = _fs; };
	private _fh = CO_firstHit getOrDefault [_id, -1];
	if (_fh >= 0 && { _eFirstHit < 0 || { _fh < _eFirstHit } }) then { _eFirstHit = _fh; };
} forEach _eastUnits;

private _hitsByPair = [];
{
	if (_x find ">" >= 0) then { _hitsByPair pushBack [_x, CO_hitCount get _x]; };
} forEach (keys CO_hitCount);
_hitsByPair sort true;

private _wAlive = { alive _x } count _westUnits;
private _eAlive = { alive _x } count _eastUnits;

[
	"summary",
	_scene,
	_obs,
	_cycle,
	round ((time - CO_t0) * 1000) / 1000,
	[_wShots, _wHits, _wFirst, _wFirstHit, _wAlive],
	[_eShots, _eHits, _eFirst, _eFirstHit, _eAlive],
	_hitsByPair
] call BCR_log;

call CO_stopObserve;
if (_obs != "quiet") then {
	call CO_removeFallbackCheck;
	["fallback", CO_fallbackSignal, CO_fallbackStop] call BCR_log;
};
bcombat_allowed_sides = _savedAllowedSides;

{ if (!isNull _x) then { deleteVehicle _x; }; } forEach _walls;
[_allUnits] call BCT_cleanup;
sleep 0.2;
true
