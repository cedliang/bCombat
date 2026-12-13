// One new VR world per invocation. No scripts or declarations added to the stock suite.
if (_mode != "detail" || _hc || !(call BCR_clearStock)) exitWith { false };
private _tokens = _case splitString "_";
if (count _tokens != 4) exitWith { false };
_tokens params ["_scene", "_size", "_meter", "_pace"];
private _width = parseNumber _size;
private _clocks = _pace in ["periodic","irregular","even"];
if (_clocks && { _scene != "m16" || !(_width in [4,8]) || !(_meter in ["plain","idle"]) }) exitWith { false };
private _dense = _scene == "dense";
private _solve = _scene in ["m0", "m1", "m4", "m8", "m16", "m24"];
if (
	!(_solve || _dense || _scene in ["shelter", "fight", "open", "runner"]) || !(_width in [1,2,4,8,12,16])
	|| !(_meter in ["idle", "bare", "plain", "counts", "split", "deep"])
	|| !(_clocks || _pace in ["sync", "spread"]) || { _pace == "spread" && { _width mod 4 != 0 } }
	|| { _width > 4 && { _dense || _scene in ["m8","m16","m24"] } && {
		!(_width == 8 && { _dense || _scene == "m16" } && { _meter in ["plain","split"] })
	} }
) exitWith { false };
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "meters.sqf";
call compile preprocessFileLineNumbers "driver.sqf";
// A background halt request can move the actor during an otherwise pure comparison.
private _allowHalt = bcombat_allow_halt_cover;
if (_solve) then {
	bcombat_allow_halt_cover = false;
	["comparison",_allowHalt,bcombat_allow_halt_cover] call BCR_log;
};
BCP_meter = _meter;
BCP_groups = [[], [], [], []];
BCP_irregular = _pace == "irregular";
BCP_pattern = [0,3,2,2,1,3,0,1,0,0,3,1,2];
BCP_edges = [];
BCP_run = [bcombat_fnc_evasive_cover, BCP_solve] select _solve;
if (_meter == "idle") then { BCP_run = { "idle" } };
BCP_recording = false;
BCP_shots = 0;
private _fight = _scene == "fight";
private _pass = [1,4] select _fight;
private _walls = [];
private _sites = [];
private _actors = [];
private _offsets = [
	[-6,1.2], [6.1,1.2], [-6,-7.5], [6.1,-7.5],
	[-6,10], [6.1,10], [-15.5,1.2], [15.6,1.2],
	[-15.5,-7.5], [15.6,-7.5], [-15.5,10], [15.6,10],
	[-6,-18], [6.1,-18], [-6,19], [6.1,19],
	[-25,1.2], [25.1,1.2], [-25,-7.5], [25.1,-7.5],
	[-25,10], [25.1,10], [-6,-28], [6.1,-28]
];
if (_solve || _dense) then {
	_offsets resize (if (_dense) then { 16 } else { parseNumber (_scene select [1]) });
} else {
	_offsets = switch (_scene) do {
		case "shelter": { [[1,1.2]] };
		case "fight": { [[0,1.2]] };
		case "runner": { [[-6,1.2]] };
		default { [] };
	};
};
private _other = switch (_scene) do {
	case "shelter": { [1,20.2,0] };
	case "fight": { [0,40.2,0] };
	case "runner": { [-6,20.2,0] };
	default { [0,27,0] };
};
private _class = ["Land_Stone_8m_F","Land_CncWall4_F"] select _fight;
for "_i" from 0 to (_width - 1) do {
	private _base = [2600 + 250 * (_i mod 4), 3200 + 250 * floor (_i / 4), 0];
	{
		private _wall = createVehicle [_class, _base vectorAdd [_x select 0, _x select 1, 0], [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		_walls pushBack _wall;
	} forEach _offsets;
	private _a = [west, _base] call BCT_spawnUnit;
	private _b = [east, _base vectorAdd _other] call BCT_spawnUnit;
	[_a] call BCB_prepPassive;
	[_b] call BCB_prepUnarmed;
	_b disableAI "ALL";
	_b setDir 180;
	if (_fight) then {
		(group _a) setCombatMode "YELLOW";
		_a setUnitCombatMode "YELLOW";
		_a setUnitPos "UP";
	};
	{ _x addEventHandler ["FiredMan", { BCP_shots = BCP_shots + 1 }] } forEach [_a,_b];
	_sites pushBack [_a,_b,_base];
	_actors append [_a,_b];
	private _job = if (_solve) then {
		[_a,_b,true,"incoming fire",_pass,bcombat_task_prio_cover]
	} else {
		[_a,_b,true,true,-1,"incoming fire",_pass]
	};
	(BCP_groups select ([0, _i mod 4] select (_pace in ["spread","even"]))) pushBack _job;
};
if (_actors findIf { !([_x,8] call BCT_waitUnitInit) } >= 0) exitWith { false };
sleep 0.6;
{ (_x select 0) reveal [_x select 1,4] } forEach _sites;
// Allow the initial pose transition, then register every root at its lane origin.
sleep 1.55;
{ (_x select 0) setPosATL (_x select 2) } forEach _sites;
sleep 0.25;
private _audit = {
	params ["_label"];
	{
		_x params ["_a","_b","_base"];
		private _s = [_a,_b,true,"incoming fire",_pass,bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
		private _p = getPosATL _a;
		[_label, _forEachIndex, [_a,_b] apply { [netId _x, owner _x, local _x, alive _x,
			_x getVariable ["bcombat_init_done",false]] }, _p distance2D _base, _a distance2D _b, _a knowsAbout _b,
			[_a,_b] call BCB_isExposed, stance _a, currentCommand _a, _s get "intent", _s get "search", _s get "source",
			count (_p nearObjects ["Static",40]), _s get "canMove", _s get "explicit",
			[_a] call bcombat_fnc_task_get_name, combatMode group _a, unitPos _a, _a checkAIFeature "COVER",
			_b distance2D (_base vectorAdd _other)
		] call BCR_log;
	} forEach _sites;
};
["before"] call _audit;
["config", count allUnits, count _actors, _class, count _offsets, count _walls,
	count (_walls select { !isNull _x && { alive _x } }), bcombat_degradation_distance, bcombat_features_clock,
	bcombat_cover_radius, bcombat_cover_path_finalists, bcombat_cover_fight_finalists,
	bcombat_cover_path_min, bcombat_cover_path_step, bcombat_cover_path_samples,
	bcombat_debug_enable, bcombat_suppressive_fire_duration_infantry, bcombat_allow_cover, bcombat_cover_mode
] call BCR_log;

private _clock = [];
isNil {
	private _begin = diag_tickTime;
	private _f = diag_frameNo;
	private _prev = _begin;
	private _count = 0;
	private _lo = 1e6;
	private _hi = 0;
	for "_i" from 1 to 3000 do {
		private _now = diag_tickTime;
		if (_now > _prev) then {
			private _ms = (_now - _prev) * 1000;
			_count = _count + 1;
			_lo = _lo min _ms;
			_hi = _hi max _ms;
		};
		_prev = _now;
	};
	_clock = [_count, _lo, _hi, 1000 * (_prev - _begin), diag_frameNo - _f];
};
["clock", _clock] call BCR_log;
BCP_index = 0;
BCP_frames = 4 * _cycles;
BCP_done = false;
BCP_total = [];
BCP_rows = [];
BCP_bare = [];
BCP_slow = 0;
call BCP_install;
["meters", BCP_saved apply { _x select 0 }] call BCR_log;
private _deadline = diag_tickTime + _window;
BCP_runner = _scene == "runner";
private _handler = if (_clocks) then {
	addMissionEventHandler ["EachFrame", { call BCP_boundaries }]
} else {
	addMissionEventHandler ["EachFrame", { call BCP_each }]
};
waitUntil { sleep 0.01; BCP_done || { diag_tickTime >= _deadline } };
removeMissionEventHandler ["EachFrame",_handler];
call BCP_remove;
["run", BCP_first, BCP_start, BCP_index, BCP_total, BCP_slow, BCP_shots, count allUnits, BCP_scheduled] call BCR_log;
["after"] call _audit;
if (_dense) then {
	{
		private _a = _x select 0;
		["dispatch",_forEachIndex,bcombat_allow_halt_cover,_a getVariable ["bcombat_halt_next",-1],
			_a getVariable ["bcombat_owner_log",[]],[_a,"move"] call bcombat_fnc_owner_holds,
			[_a] call bcombat_fnc_cover_moving] call BCR_log;
	} forEach _sites;
};
if (_solve) then {
	["control",bcombat_allow_halt_cover,_sites apply {
		private _a = _x select 0;
		[_a getVariable ["bcombat_halt_next",-1],_a getVariable ["bcombat_owner_log",[]]]
	}] call BCR_log;
	bcombat_allow_halt_cover = _allowHalt;
};
{ (["frame"] + _x) call BCR_log } forEach BCP_rows;
{ (["edge"] + _x) call BCR_log } forEach BCP_edges;
{ if (_x isNotEqualTo []) then { ["bare",_forEachIndex,_x] call BCR_log } } forEach BCP_bare;
[_actors] call BCT_cleanup;
{ deleteVehicle _x } forEach _walls;
BCP_done && BCP_index == BCP_frames && BCP_total isNotEqualTo [] && BCP_slow < 3
