// Fixture and sampling shared by bench_advance_contact and bench_cover_ahead. The caller declares _scenarios
// ([id, window (s), trials, damage, edit time (s) or -1, optional dense] per row) and _trace (log every cover decision
// with bench\cover_trace.sqf), and documents the metrics. A dense row adds a copy of the first three belts 11 m east and
// 21 m north, so that a belt lies about every 20 m instead of every 40 m.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "bench\recovery.sqf";

private _savedDetail = bcombat_degradation_distance;
private _savedDanger = bcombat_danger_max_distance;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
if (_trace) then {
	call compile preprocessFileLineNumbers "bench\cover_trace.sqf";
	call BCB_traceInstall;
};

private _westClasses = ["B_Soldier_TL_F", "B_Soldier_AR_F", "B_Soldier_GL_F", "B_Soldier_F", "B_Soldier_F", "B_Soldier_F"];
private _eastClasses = ["O_Soldier_TL_F", "O_Soldier_AR_F", "O_Soldier_F", "O_Soldier_F", "O_Soldier_F", "O_Soldier_F"];
// [class, dx, dy, dir] relative to the trial's origin. Low barriers that screen a crouching man, tall walls that hide
// him and give no shot, a few stones. The defenders' own line is the last belt.
private _layout = [
	["Land_BagFence_Long_F", -52, 38, 0], ["Land_HBarrier_3_F", -30, 44, 5], ["Land_CncWall4_F", -10, 40, 0],
	["Land_Stone_4m_F", 12, 46, -8], ["Land_HBarrier_3_F", 32, 42, 0], ["Land_BagFence_Long_F", 54, 40, 10],
	["Land_CncWall4_F", -46, 82, 0], ["Land_BagFence_Long_F", -26, 88, -5], ["Land_HBarrier_3_F", -4, 84, 0],
	["Land_CncBarrier_F", 18, 90, 0], ["Land_CncWall4_F", 36, 86, 5], ["Land_HBarrier_3_F", 56, 82, 0],
	["Land_HBarrier_3_F", -54, 126, 0], ["Land_Stone_4m_F", -32, 130, 6], ["Land_BagFence_Long_F", -12, 124, 0],
	["Land_CncWall4_F", 8, 128, 0], ["Land_HBarrier_3_F", 28, 132, -6], ["Land_BagFence_Long_F", 50, 126, 0],
	["Land_BagFence_Long_F", -40, 162, 0], ["Land_CncWall4_F", -18, 166, 4], ["Land_HBarrier_3_F", 2, 160, 0],
	["Land_BagFence_Long_F", 22, 166, -4], ["Land_HBarrier_3_F", 42, 162, 0],
	["Land_HBarrier_3_F", -36, 196, 0], ["Land_BagFence_Long_F", -14, 196, 0], ["Land_HBarrier_3_F", 8, 196, 0],
	["Land_BagFence_Long_F", 30, 196, 0]
];

{
	_x params ["_name", "_window", "_trials", "_damage", "_editAt", ["_dense", false]];
	if !([_name] call BCB_runScenario) then { continue; };
	private _row = _forEachIndex;
	private _rowLayout = +_layout;
	if (_dense) then {
		{
			_x params ["_cls", "_dx", "_dy", "_dir"];
			if (_dy < 150) then { _rowLayout pushBack [_cls, _dx + 11, _dy + 21, -_dir]; };
		} forEach _layout;
	};

	call BCB_beginIsolationCheck;
	private _cases = [];
	for "_t" from 0 to (_trials - 1) do {
		private _base = [1500 + _t * 3000, 2000 + _row * 2500, 0];
		private _objs = [];
		{
			_x params ["_cls", "_dx", "_dy", "_dir"];
			private _o = createVehicle [_cls, _base vectorAdd [_dx, _dy, 0], [], 0, "CAN_COLLIDE"];
			_o setDir _dir;
			_objs pushBack _o;
			if (_trace) then {
				diag_log format ["[BCA] obj sc=%1 tr=%2 cls=%3 pos=%4 dir=%5 bbox=%6", _name, _t, _cls, [getPosASL _o] call BCB_tracePos,
					_dir, ((boundingBoxReal _o) select [0, 2]) apply { _x apply { _x toFixed 2 } }];
			};
		} forEach _rowLayout;
		if (_trace) then { diag_log format ["[BCA] trial sc=%1 tr=%2 base=%3", _name, _t, [_base] call BCB_tracePos]; };

		private _squads = [];
		{
			_x params ["_dx", "_mode"];
			private _g = createGroup [west, true];
			private _start = _base vectorAdd [_dx, 0, 0];
			{
				private _pos = _start vectorAdd [(_forEachIndex mod 3) * 4 - 4, -4 * floor (_forEachIndex / 3), 0];
				private _u = _g createUnit [_x, _pos, [], 0, "NONE"];
				[_u, _t] call BCB_watchTrialUnit;
				_u setPosATL _pos;
				_u setDir 0;
				_u allowFleeing 0;
				if (!_damage) then { _u allowDamage false; };
			} forEach _westClasses;
			_g setBehaviour "AWARE";
			_g setCombatMode _mode;
			_g setFormation "WEDGE";
			_g setSpeedMode "NORMAL";
			_squads pushBack [_g, _start];
		} forEach [[-28, "YELLOW"], [28, "RED"]];

		private _eGrp = createGroup [east, true];
		private _e = [];
		{
			private _pos = _base vectorAdd [_forEachIndex * 12 - 30, 200 + 3 * (_forEachIndex mod 2), 0];
			private _u = _eGrp createUnit [_x, _pos, [], 0, "NONE"];
			[_u, _t] call BCB_watchTrialUnit;
			_u setPosATL _pos;
			_u setDir 180;
			_u allowFleeing 0;
			if (!_damage) then { _u allowDamage false; };
			_e pushBack _u;
		} forEach _eastClasses;
		_eGrp setBehaviour "COMBAT";
		_eGrp setCombatMode "YELLOW";
		_eGrp setFormation "LINE";

		private _w = [];
		{ _w append units (_x select 0); } forEach _squads;
		_cases pushBack [_w, _e, _objs, _base, _squads];
	};

	private _ready = true;
	{
		_x params ["_w", "_e"];
		{ if !([_x, 8] call BCT_waitUnitInit) then { _ready = false; }; } forEach (_w + _e);
	} forEach _cases;
	[_ready, format ["%1: fixture units should initialize", _name]] call BCT_assertTrue;

	BCB_shots = createHashMap;
	BCB_lastShot = createHashMap;
	// Per west soldier: [living samples, still, stand on MOVE, stopped 4 s, exposed, held, late samples, late stand,
	// stop episodes of 10 s, cover requests, bound requests, cover moves forward, sideways, back, their summed gain
	// toward the waypoint, their summed length]
	private _stats = createHashMap;
	private _startPos = createHashMap;
	{
		_x params ["_w", "_e", "", "", "_squads"];
		{ [_x] call BCB_trackShots; } forEach (_w + _e);
		{
			_x params ["_g", "_start"];
			private _wp = _g addWaypoint [_start vectorAdd [0, 190, 0], 0];
			_wp setWaypointType "MOVE";
			_wp setWaypointCompletionRadius 10;
		} forEach _squads;
		(leader ((_squads select 0) select 0)) reveal [leader (_e select 0), 1.5];
		(leader ((_squads select 1) select 0)) reveal [leader (_e select 0), 1.5];
		(leader (_e select 0)) reveal [leader ((_squads select 0) select 0), 1.5];
		{
			_stats set [netId _x, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]];
			_x setVariable ["BCB_prevPos", getPosATL _x];
			_startPos set [netId _x, getPosATL _x];
			_x setVariable ["BCB_stillSince", -1];
			_x setVariable ["BCB_logSeen", time];
		} forEach _w;
		// [samples, sum moving, samples with four advancing, leader samples, leader stand, previous north, gain at
		// the edit (per soldier), east at the edit, leader samples after the edit, those planning the new point, new points,
		// leader samples in a cover move, leader samples holding]
		_x append [[0, 0, 0, 0, 0, _w apply { (getPosATL _x) select 1 }, [], [], 0, 0, [], 0, 0]];
	} forEach _cases;
	private _leaders = createHashMap;
	{ { _leaders set [netId leader (_x select 0), true]; } forEach (_x select 4); } forEach _cases;

	private _t0 = time;
	while { time - _t0 < _window } do {
		sleep 0.5;
		private _now = time - _t0;
		{
			_x params ["_w", "_e", "", "_base", "_squads", "_agg"];
			(_w + _e) call BCB_sampleTrialTargets;
			private _liveEast = _e select { alive _x };
			private _edited = _editAt >= 0 && { _now >= _editAt };
			if (_edited && { (_agg select 10) isEqualTo [] }) then {
				private _points = [];
				{
					_x params ["_g", "_start"];
					private _point = _start vectorAdd [70, 190, 0];
					[_g, currentWaypoint _g] setWaypointPosition [_point, 0];
					_points pushBack [_g, _point];
				} forEach _squads;
				_agg set [10, _points];
				_agg set [6, _w apply { ((getPosATL _x) select 1) - ((_startPos get (netId _x)) select 1) }];
				_agg set [7, _w apply { (getPosATL _x) select 0 }];
			};
			private _north = _w apply { (getPosATL _x) select 1 };
			private _moving = 0;
			private _advancing = 0;
			{
				private _u = _x;
				private _i = _forEachIndex;
				if (alive _u) then {
					private _st = _stats get (netId _u);
					private _speed = vectorMagnitude velocity _u;
					private _still = _speed < 0.3;
					private _held = [_u, "move"] call bcombat_fnc_owner_holds;
					private _stand = _still && { currentCommand _u == "MOVE" } && { ([_u] call bcombat_fnc_task_get_name) == "" } && { !_held };
					private _exposed = (_liveEast findIf { [_u, _x] call BCB_isExposed }) >= 0;
					[_u, _held, _liveEast isNotEqualTo [], _exposed, time] call BCB_sampleAdvance;
					if (_still) then {
						if ((_u getVariable "BCB_stillSince") < 0) then { _u setVariable ["BCB_stillSince", _now]; };
					} else {
						private _began = _u getVariable "BCB_stillSince";
						if (_began >= 0 && { _now - _began >= 10 }) then { _st set [8, (_st select 8) + 1]; };
						_u setVariable ["BCB_stillSince", -1];
					};
					private _since = _u getVariable "BCB_stillSince";
					if (!_edited) then {
						_st set [0, (_st select 0) + 1];
						if (_still) then { _st set [1, (_st select 1) + 1]; };
						if (_stand) then { _st set [2, (_st select 2) + 1]; };
						if (_since >= 0 && { _now - _since >= 4 }) then { _st set [3, (_st select 3) + 1]; };
						if (_exposed) then { _st set [4, (_st select 4) + 1]; };
						if (_held) then { _st set [5, (_st select 5) + 1]; };
						if (_now >= 90) then {
							_st set [6, (_st select 6) + 1];
							if (_stand) then { _st set [7, (_st select 7) + 1]; };
						};
						if (_speed >= 0.8) then { _moving = _moving + 1; };
						if ((_north select _i) - ((_agg select 5) select _i) >= 0.25) then { _advancing = _advancing + 1; };
						if (_u == leader _u) then {
							_agg set [3, (_agg select 3) + 1];
							if (_stand) then { _agg set [4, (_agg select 4) + 1]; };
							if (([_u] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover") then { _agg set [11, (_agg select 11) + 1]; };
							if (_held) then { _agg set [12, (_agg select 12) + 1]; };
						};
					} else {
						if (_u == leader _u && { _now >= _editAt + 10 }) then {
							_agg set [8, (_agg select 8) + 1];
							private _point = ((_agg select 10) select { (_x select 0) == group _u }) param [0, []];
							(expectedDestination _u) params [["_plan", []]];
							if (_point isNotEqualTo [] && { count _plan >= 2 } && { _plan distance2D (_point select 1) < 25 }) then {
								_agg set [9, (_agg select 9) + 1];
							};
						};
					};
					// Cover requests since the last sample: [time, activity, phase, trigger, outcome, reason]. A request's
					// direction is read against the waypoint from where the soldier stood at the previous sample.
					private _seen = _u getVariable "BCB_logSeen";
					private _grp = group _u;
					private _wpLive = currentWaypoint _grp < count waypoints _grp && { waypointType [_grp, currentWaypoint _grp] == "MOVE" };
					private _prev = _u getVariable "BCB_prevPos";
					private _to = [_u] call bcombat_fnc_cover_target;
					{
						if ((_x select 0) > _seen && { (_x select 1) == "cover" } && { (_x select 2) == "requested" }) then {
							_st set [9, (_st select 9) + 1];
							if ((_x select 3) == "advance") then { _st set [10, (_st select 10) + 1]; };
							if (!_edited && { _wpLive } && { count _to >= 2 }) then {
								private _route = (waypointPosition [_grp, currentWaypoint _grp]) vectorDiff _prev;
								_route set [2, 0];
								private _step = _to vectorDiff _prev;
								_step set [2, 0];
								if (vectorMagnitude _route > 1 && { vectorMagnitude _step > 0.5 }) then {
									private _cos = (vectorNormalized _route) vectorDotProduct (vectorNormalized _step);
									private _slot = [13, [12, 11] select (_cos >= 0.7071)] select (_cos > -0.7071);
									_st set [_slot, (_st select _slot) + 1];
									_st set [14, (_st select 14) + (_step vectorDotProduct (vectorNormalized _route))];
									_st set [15, (_st select 15) + vectorMagnitude _step];
								};
							};
						};
						if (_trace && { (_x select 0) > _seen }) then {
							diag_log format ["[BCA] log sc=%1 tr=%2 t=%3 at=%4 u=%5 lead=%6 act=%7 ph=%8 trig=%9 out=%10 why=%11 pos=%12 cmd=%13 to=%14",
								_name, _u getVariable ["BCB_trial", -1], (_x select 0) toFixed 2, time toFixed 2, netId _u, [0, 1] select (_u == leader _u),
								_x select 1, _x select 2, _x select 3, _x select 4, _x select 5, [getPosATL _u] call BCB_tracePos, currentCommand _u,
								[_to] call BCB_tracePos];
						};
					} forEach (_u getVariable ["bcombat_owner_log", []]);
					_u setVariable ["BCB_logSeen", time];
					_u setVariable ["BCB_prevPos", getPosATL _u];
				};
			} forEach _w;
			if (!_edited) then {
				_agg set [0, (_agg select 0) + 1];
				_agg set [1, (_agg select 1) + _moving];
				if (_advancing >= 4) then { _agg set [2, (_agg select 2) + 1]; };
			};
			_agg set [5, _north];
		} forEach _cases;
	};

	{
		_x params ["_w", "_e", "_objs", "_base", "_squads", "_agg"];
		private _case = _x;
		private _sum = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
		private _gains = [];
		private _live = [];
		private _opposed = 0;
		private _screened = 0;
		private _wShots = 0;
		private _east = 0;
		private _leadGain = [];
		private _leadEast = [];
		{
			private _u = _x;
			private _id = netId _u;
			private _st = _stats get _id;
			// An episode still running at the end counts too.
			private _since = _u getVariable "BCB_stillSince";
			if (alive _u && { _since >= 0 } && { (time - _t0) - _since >= 10 }) then { _st set [8, (_st select 8) + 1]; };
			{ _sum set [_forEachIndex, (_sum select _forEachIndex) + _x]; } forEach _st;
			private _gain = if (_editAt >= 0) then { (_agg select 6) select _forEachIndex } else {
				((getPosATL _u) select 1) - ((_startPos get _id) select 1)
			};
			_gains pushBack _gain;
			if (alive _u) then { _live pushBack _gain; };
			if (_leaders getOrDefault [_id, false]) then {
				_leadGain pushBack _gain;
				if (_editAt >= 0) then { _leadEast pushBack (((getPosATL _u) select 0) - ((_agg select 7) select _forEachIndex)); };
			};
			if (_editAt >= 0) then { _east = _east + ((getPosATL _u) select 0) - ((_agg select 7) select _forEachIndex); };
			_opposed = _opposed + (_u getVariable ["BCB_opposed", 0]);
			_screened = _screened + (_u getVariable ["BCB_screened", 0]);
			_wShots = _wShots + (BCB_shots getOrDefault [_id, 0]);
		} forEach _w;
		private _eShots = 0;
		{ _eShots = _eShots + (BCB_shots getOrDefault [netId _x, 0]); } forEach _e;
		private _n = (_sum select 0) max 1;
		private _mean = { if (_this isEqualTo []) exitWith { "na" }; private _s = 0; { _s = _s + _x } forEach _this; (_s / count _this) toFixed 1 };
		private _count = count _w;
		private _moves = (_sum select 11) + (_sum select 12) + (_sum select 13);
		private _pairs = [
			["gain", _gains call _mean], ["gainLive", _live call _mean],
			["slowGain", if (_live isEqualTo []) then { "na" } else { (selectMin _live) toFixed 1 }],
			["leadGain", _leadGain call _mean],
			["still", ((_sum select 1) / _n) toFixed 3],
			["standMove", ((_sum select 2) / _n) toFixed 3],
			["standMoveLead", if ((_agg select 3) == 0) then { "na" } else { ((_agg select 4) / (_agg select 3)) toFixed 3 }],
			["standMoveLate", if ((_sum select 6) == 0) then { "na" } else { ((_sum select 7) / (_sum select 6)) toFixed 3 }],
			["stop4", ((_sum select 3) / _n) toFixed 3],
			["stops10", ((_sum select 8) / _count) toFixed 2],
			["moving", ((_agg select 1) / ((_agg select 0) max 1)) toFixed 2],
			["four", ((_agg select 2) / ((_agg select 0) max 1)) toFixed 3],
			["exposed", ((_sum select 4) / _n) toFixed 3],
			["screened", if (_opposed == 0) then { "na" } else { (_screened / _opposed) toFixed 3 }],
			["held", ((_sum select 5) / _n) toFixed 3],
			["covers", ((_sum select 9) / _count) toFixed 2],
			["bounds", ((_sum select 10) / _count) toFixed 2],
			["leadTask", if ((_agg select 3) == 0) then { "na" } else { ((_agg select 11) / (_agg select 3)) toFixed 3 }],
			["leadHeld", if ((_agg select 3) == 0) then { "na" } else { ((_agg select 12) / (_agg select 3)) toFixed 3 }],
			["coverFwd", if (_moves == 0) then { "na" } else { ((_sum select 11) / _moves) toFixed 3 }],
			["coverSide", if (_moves == 0) then { "na" } else { ((_sum select 12) / _moves) toFixed 3 }],
			["coverBack", if (_moves == 0) then { "na" } else { ((_sum select 13) / _moves) toFixed 3 }],
			["coverGain", if (_moves == 0) then { "na" } else { ((_sum select 14) / _moves) toFixed 2 }],
			["coverLen", if (_moves == 0) then { "na" } else { ((_sum select 15) / _moves) toFixed 2 }],
			["wShots", (_wShots / _count) toFixed 1],
			["eShots", (_eShots / count _e) toFixed 1]
		];
		if (_damage) then {
			_pairs pushBack ["wAlive", { alive _x } count _w];
			_pairs pushBack ["eAlive", { alive _x } count _e];
		};
		if (_editAt >= 0) then {
			_pairs pushBack ["eastGain", (_east / _count) toFixed 1];
			_pairs pushBack ["leadPlan", if ((_agg select 8) == 0) then { "na" } else { ((_agg select 9) / (_agg select 8)) toFixed 3 }];
			_pairs pushBack ["leadEast", _leadEast call _mean];
		};
		_case pushBack _pairs;
	} forEach _cases;
	{
		_x params ["_w", "_e", "_objs", "", "", "", "_pairs"];
		[_name, _forEachIndex, _pairs] call BCB_emit;
		[_w + _e] call BCT_cleanup;
		{ deleteVehicle _x; } forEach _objs;
	} forEach _cases;
	[_name] call BCB_endIsolationCheck;
	sleep 0.5;
} forEach _scenarios;

if (_trace) then { call BCB_traceRemove; };
BCB_shots = nil;
BCB_lastShot = nil;
bcombat_degradation_distance = _savedDetail;
bcombat_danger_max_distance = _savedDanger;
bcombat_player_positions_until = -1;
