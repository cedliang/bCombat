// Voluntary positioning: one rifleman per lane, 3 km apart, in a waypointless squad of his own. He sees the enemy
// in the open, then a run of tall walls appears between them; a low barrier at the run's far end, about 27 m along,
// opens the view again. Nothing is revealed or installed, except the incoming-fire cover move of the held lane.
// Roles:
//   far       free soldier behind the run, opening at its end
//   held      the same for a squad member, from a cover hold the incoming-fire move gives him at the first wall;
//             his leader stands passive 20 m behind
//   blind     the run without an opening: any trip is futile
//   shortcut  a second, nearer opening reached only across open ground, against the sheltered far one
//   working   a low barrier he can already see over: he should stay
//   closing   once he lands, a wall closes that angle and a new barrier opens one a few metres on
//   edit      his squad gets a new waypoint at 4.5 s, during a trip if one started: he should follow it
//   lost      the enemy dies 1 s after the walls appear: no trip should follow
//   duel      the far lane with damage on and an armed enemy behind his own barrier
// Scenarios: vp_yellow and vp_red on the build's defaults; vp_conservative with the shorter value horizons where
// the build has them; vp_disabled with no voluntary trips at all. The bench asserts only fixture sanity.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _saved = [bcombat_degradation_distance, bcombat_owner_log_size];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_owner_log_size = 128;
if (!isNil "bcombat_fnc_position_moves") then {
	BCB_originalVpMoves = bcombat_fnc_position_moves;
	bcombat_fnc_position_moves = {
		private _start = diag_tickTime;
		_this call BCB_originalVpMoves;
		private _ms = 1000 * (diag_tickTime - _start);
		private _data = (_this select 0) getVariable ["BCB_vp", []];
		if (_data isNotEqualTo []) then {
			private _stats = _data select 0;
			_stats set ["searches", 1 + (_stats getOrDefault ["searches", 0])];
			_stats set ["searchMs", _ms + (_stats getOrDefault ["searchMs", 0])];
			_stats set ["maxMs", _ms max (_stats getOrDefault ["maxMs", 0])];
		};
	};
};
private _scenarios = [
	["vp_yellow", 50, 9, "YELLOW"],
	["vp_red", 50, 9, "RED"],
	["vp_conservative", 50, 9, "YELLOW"],
	["vp_disabled", 50, 9, "YELLOW"]
];
private _roles = ["far", "held", "blind", "shortcut", "working", "closing", "edit", "lost", "duel"];
// Globals the conservative control changes, where the build defines them: [name, conservative value].
private _conservative = [
	["bcombat_position_window", 30], ["bcombat_position_relevance", 30], ["bcombat_position_recovery", false],
	["bcombat_position_crossing", 0.32], ["bcombat_position_limit", 2], ["bcombat_position_route_drift", 8]
];
private _body = {
	params ["_u", "_e"];
	{
		private _at = _u modelToWorldWorld (_u selectionPosition [_x, "HitPoints"]);
		(lineIntersectsSurfaces [eyePos _e, _at, _u, _e, true, 1, "FIRE", "GEOM"]) isNotEqualTo []
	} count ["pelvis", "spine2", "spine3"]
};
{
	_x params ["_name", "_window", "_trials", "_mode"];
	if !([_name] call BCB_runScenario) then { continue };
	private _restore = [];
	private _apply = {
		params ["_var", "_value"];
		private _old = missionNamespace getVariable _var;
		if (isNil "_old") exitWith {};
		_restore pushBack [_var, _old];
		missionNamespace setVariable [_var, _value];
	};
	if (_name == "vp_conservative") then { { _x call _apply; } forEach _conservative; };
	if (_name == "vp_disabled") then { ["bcombat_position_limit", 0] call _apply; };
	call BCB_beginIsolationCheck;
	private _lanes = [];
	private _men = [];
	private _objects = [];
	private _put = {
		params ["_type", "_pos"];
		private _object = createVehicle [_type, _pos, [], 0, "CAN_COLLIDE"];
		_object setDir 0;
		_object setPosATL _pos;
		_objects pushBack _object;
		_object
	};
	{
		private _id = _forEachIndex;
		private _base = [1100 + 3050 * (_id mod 3), 1100 + 3050 * floor (_id / 3), 0];
		private _start = _base vectorAdd ([[0, -1.45, 0], [0, -5.5, 0]] select (_x == "held"));
		private _u = [west, _start] call BCT_spawnUnit;
		private _e = [east, _base vectorAdd [12, 80, 0]] call BCT_spawnUnit;
		{
			[_x] call BCB_prepPassive;
			_x disableAI "PATH";
			[_x, _id] call BCB_watchTrialUnit;
			_men pushBack _x;
		} forEach [_u, _e];
		if (_x == "held") then {
			private _l = (group _u) createUnit ["B_Soldier_F", _base vectorAdd [0, -20, 0], [], 0, "NONE"];
			[_l] call BCB_prepPassive;
			_l disableAI "PATH";
			[_l, _id] call BCB_watchTrialUnit;
			(group _u) selectLeader _l;
			_men pushBack _l;
		};
		_u setDir 0;
		_u setPosATL _start;
		_e setDir 180;
		_e setUnitPos "UP";
		_e setPosATL (_base vectorAdd [12, 80, 0]);
		// The held soldier's trip starts from the hold, not from the open.
		_u setVariable ["bcombat_position_next", 1e9];
		_lanes pushBack [_u, _e, _base, _x, createHashMap, _start];
	} forEach _roles;
	{ [[_x, 8] call BCT_waitUnitInit, "vp unit initialised"] call BCT_assertTrue } forEach _men;
	sleep 7;
	isNil {
		{
			_x params ["_u", "_e", "_base", "_role", "_s"];
			_s set ["saw", parseNumber (([_u, _u targetKnowledge _e, time] call bcombat_fnc_sight_fix) isNotEqualTo [])];
			if (_role == "working") then {
				["Land_HBarrier_3_F", _base vectorAdd [0, 0, -0.54]] call _put;
			} else {
				for "_i" from 0 to 6 do {
					private _w = ["Land_CncWall4_F", _base vectorAdd [3.9 * _i, 0, 0]] call _put;
					if (_i == 0) then { _s set ["wall", _w]; };
				};
				if (_role != "blind") then { ["Land_HBarrier_3_F", _base vectorAdd [27.3, 0, -0.23]] call _put; };
				if (_role == "shortcut") then { ["Land_HBarrier_3_F", _base vectorAdd [-9, 4, -0.23]] call _put; };
				if (_role == "duel") then { ["Land_HBarrier_3_F", _base vectorAdd [12, 78.4, -0.23]] call _put; };
			};
			_u enableAI "AUTOCOMBAT";
			_u enableAI "PATH";
			if (_role == "duel") then {
				{
					_x allowDamage true;
					_x enableAI "AUTOCOMBAT";
				} forEach [_u, _e];
			};
			if (_role != "held") then { _u setVariable ["bcombat_position_next", nil]; };
		} forEach _lanes;
	};
	private _zero = time;
	{
		_x params ["_u", "_e", "_base", "_role", "_s"];
		_s set ["zero", _zero];
		_s set ["label", [_name, _role]];
		_u setVariable ["BCB_vp", [_s, _e, _body]];
		_u addEventHandler ["FiredMan", {
			params ["_u", "_weapon"];
			if (_weapon != primaryWeapon _u) exitWith {};
			private _s = (_u getVariable "BCB_vp") select 0;
			_s set ["shots", 1 + (_s getOrDefault ["shots", 0])];
			if !("firstShot" in _s) then { _s set ["firstShot", time - (_s get "zero")]; };
		}];
		_e addEventHandler ["HitPart", {
			(_this select 0) params ["_target", "_from"];
			private _data = _from getVariable ["BCB_vp", []];
			if (_data isEqualTo [] || { (_data select 1) != _target }) exitWith {};
			private _s = _data select 0;
			_s set ["hits", 1 + (_s getOrDefault ["hits", 0])];
		}];
		if (_role == "held") then {
			private _meta = createHashMapFromArray [["threatASL", ([_u, _e] call bcombat_fnc_get_threat_anchor) select 1]];
			private _cover = [_base vectorAdd [0, -1.45, 0], _s get "wall", 2, _meta];
			[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_cover, _e, "incoming fire"]] call bcombat_fnc_task_set;
		};
		(group _u) setCombatMode _mode;
		_u setUnitCombatMode _mode;
		if (_role == "duel") then {
			(group _e) setCombatMode _mode;
			_e setUnitCombatMode _mode;
		};
	} forEach _lanes;
	while { time - _zero < _window } do {
		private _t = time - _zero;
		_men call BCB_sampleTrialTargets;
		{
			_x params ["_u", "_e", "_base", "_role", "_s", "_start"];
			if (!alive _u) then {
				if !("ownDead" in _s) then { _s set ["ownDead", _t]; };
				continue;
			};
			if (!alive _e && { !("enemyDead" in _s) }) then { _s set ["enemyDead", _t]; };
			private _hold = [_u] call bcombat_fnc_cover_hold;
			private _held = count _hold >= 9;
			private _episode = [_u, "episode", createHashMap] call bcombat_fnc_cover_field;
			private _trigger = [_u, "trigger", ""] call bcombat_fnc_cover_field;
			private _moving = [_u] call bcombat_fnc_cover_target;
			// Decisions: the held record on both builds, the free one where the build has it.
			private _last = _episode getOrDefault ["last", []];
			if (_last isNotEqualTo [] && { _s getOrDefault ["heldAt", -1] != (_last select 0) }) then {
				_s set ["heldAt", _last select 0];
				_s set ["heldReviews", 1 + (_s getOrDefault ["heldReviews", 0])];
				if ((_last select 5) == "position") then { _s set ["choices", 1 + (_s getOrDefault ["choices", 0])]; };
				diag_log format ["[vp decision] %1", [_name, _role, _t, "held", _last]];
			};
			private _free = _u getVariable ["bcombat_position_review", []];
			if (_free isNotEqualTo [] && { _s getOrDefault ["freeAt", -1] != (_free select 0) }) then {
				_s set ["freeAt", _free select 0];
				_s set ["freeReviews", 1 + (_s getOrDefault ["freeReviews", 0])];
				if ((_free select 5) == "position") then { _s set ["choices", 1 + (_s getOrDefault ["choices", 0])]; };
				diag_log format ["[vp decision] %1", [_name, _role, _t, "free", _free]];
			};
			if (_moving isNotEqualTo [] && { _trigger == "position" } && { (_s getOrDefault ["trip", []]) isNotEqualTo _moving }) then {
				_s set ["trip", _moving];
				_s set ["issued", 1 + (_s getOrDefault ["issued", 0])];
				if !("firstIssue" in _s) then { _s set ["firstIssue", _t]; };
				if (!alive _e) then { _s set ["deadIssued", 1 + (_s getOrDefault ["deadIssued", 0])]; };
				diag_log format ["[vp trip] %1", [_name, _role, _t, _moving vectorDiff _base, (getPosATL _u) vectorDiff _base]];
			};
			if (_held && { _trigger == "position" } && { (_hold select 1) isNotEqualTo (_s getOrDefault ["landing", []]) }) then {
				private _spot = _hold select 1;
				private _landings = _s getOrDefault ["landings", []];
				if (_landings findIf { _x distance2D _spot < 2.5 } >= 0) then { _s set ["returns", 1 + (_s getOrDefault ["returns", 0])]; };
				_landings pushBack _spot;
				_s set ["landings", _landings];
				_s set ["landing", _spot];
				_s set ["landed", 1 + (_s getOrDefault ["landed", 0])];
				if !("firstLand" in _s) then { _s set ["firstLand", _t]; };
				diag_log format ["[vp landing] %1", [_name, _role, _t, _spot vectorDiff _base, _u distance2D _spot]];
				if (_role == "closing" && { !("closed" in _s) }) then {
					_s set ["closed", _t];
					["Land_CncWall4_F", _base vectorAdd [27.3, 0.9, 0]] call _put;
					["Land_HBarrier_3_F", _base vectorAdd [31.2, 0, -0.23]] call _put;
				};
			};
			// The look a landing committed to, or its refusal ("").
			private _commit = _episode getOrDefault ["committed", []];
			if (_commit isNotEqualTo [] && { (_s getOrDefault ["commitAt", -1]) != (_commit select 0) }) then {
				_s set ["commitAt", _commit select 0];
				private _key = ["blindLooks", "looks"] select ((_commit select 1) != "");
				_s set [_key, 1 + (_s getOrDefault [_key, 0])];
				diag_log format ["[vp look] %1", [_name, _role, _t, _commit select 1]];
			};
			_s set ["legs", (_s getOrDefault ["legs", 0]) max (_episode getOrDefault ["legs", 0])];
			if (_role == "lost" && { _t >= 1 } && { alive _e }) then { _e setDamage 1; };
			private _goal = _base vectorAdd [-80, -10, 0];
			if (_role == "edit" && { !("editAt" in _s) } && { _t >= 4.5 }) then {
				_s set ["editAt", _t];
				_s set ["editMoving", parseNumber (_moving isNotEqualTo [])];
				private _wp = (group _u) addWaypoint [_goal, 0];
				_wp setWaypointType "MOVE";
				(group _u) setCurrentWaypoint _wp;
			};
			if (_role == "edit" && { "editAt" in _s }) then {
				if (((expectedDestination _u) select 0) distance2D _goal < 3 && { !("planned" in _s) }) then { _s set ["planned", _t - (_s get "editAt")]; };
				_s set ["gain", (_start distance2D _goal) - (_u distance2D _goal)];
			};
			private _raw = _u targetKnowledge _e;
			private _age = if ((_raw select 2) <= 0) then { 99 } else { time - (_raw select 2) };
			private _seeing = alive _e && { _age <= 1 && { _raw select 1 } }
				&& { ([_u, "VIEW", _e] checkVisibility [eyePos _u, aimPos _e]) > 0.5 };
			private _exposed = alive _e && { [_u, _e] call BCB_isExposed };
			private _screen = [_u, _e] call _body;
			private _still = vectorMagnitude velocity _u < 0.5;
			private _evidence = alive _e && { _raw select 1 } && { _age < 20 };
			private _permitted = false;
			if (_held && { count _episode > 0 }) then {
				_permitted = [_u, _e, _episode] call bcombat_fnc_position_permitted;
			} else {
				if (!isNil "bcombat_fnc_position_free_permitted") then { _permitted = [_u] call bcombat_fnc_position_free_permitted; };
			};
			private _moved = _u distance2D _start;
			_s set ["moved", (_s getOrDefault ["moved", 0]) max _moved];
			{
				if (_x select 1) then { _s set [_x select 0, 1 + (_s getOrDefault [_x select 0, 0])]; };
			} forEach [["samples", true], ["blindIdle", !_seeing && _still && { _moving isEqualTo [] } && { alive _e }],
				["sight", _seeing], ["screenSight", _seeing && { _screen >= 2 }], ["exposed", _exposed],
				["crossExposed", _exposed && { _moving isNotEqualTo [] }], ["heldSight", _seeing && _held],
				["evidenceBlind", _evidence && !_seeing], ["permittedBlind", _evidence && !_seeing && _permitted],
				["usefulLanded", _seeing && _held && { "firstLand" in _s }]];
			if (_seeing && { "firstLand" in _s } && { !("viewAfterLand" in _s) }) then { _s set ["viewAfterLand", _t - (_s get "firstLand")]; };
			if (_seeing && { _t > 1 } && { !("firstView" in _s) }) then { _s set ["firstView", _t]; };
			if ((round (_t * 4)) mod 2 == 0) then {
				// Where the engine itself is taking him, beside where bCombat sent him.
				private _engineTo = (expectedDestination _u) param [0, []];
				if (count _engineTo >= 3) then { _engineTo = (_engineTo vectorDiff _base) apply { round (_x * 10) / 10 }; };
				diag_log format ["[vp frame] %1", [_name, _role, round (_t * 100) / 100, ((getPosATL _u) vectorDiff _base) apply { round (_x * 10) / 10 },
					[_moving, _moving vectorDiff _base] select (_moving isNotEqualTo []), _trigger, currentCommand _u, _held, _seeing, _exposed, stance _u,
					_s getOrDefault ["shots", 0], _s getOrDefault ["hits", 0], alive _e, _episode getOrDefault ["legs", 0], round (_u getVariable ["bcombat_suppression_level", 0]), _permitted, _evidence,
					_engineTo]];
			};
		} forEach _lanes;
		sleep 0.25;
	};
	{
		_x params ["_u", "_e", "", "_role", "_s"];
		private _pairs = [["role", _role], ["endStop", parseNumber (alive _u && { currentCommand _u == "STOP" })],
			["ownDeadFlag", parseNumber !alive _u], ["enemyDeadFlag", parseNumber !alive _e]];
		{ _pairs pushBack [_x, _s getOrDefault [_x, 0]]; } forEach ["saw", "heldReviews", "freeReviews", "choices", "issued", "landed", "legs",
			"returns", "deadIssued", "shots", "hits", "searches", "searchMs", "maxMs", "moved", "gain", "editMoving"];
		{ _pairs pushBack [_x, _s getOrDefault [_x, "na"]]; } forEach ["firstIssue", "firstLand", "firstView", "viewAfterLand", "firstShot",
			"enemyDead", "ownDead", "planned", "editAt"];
		{ _pairs pushBack [_x, (_s getOrDefault [_x, 0]) / (1 max (_s getOrDefault ["samples", 0]))]; } forEach ["blindIdle", "sight",
			"screenSight", "exposed", "crossExposed", "heldSight", "evidenceBlind", "permittedBlind", "usefulLanded"];
		// How trips ended, from the soldier's own decision log.
		private _log = [_u] call BCT_ownerEntries;
		{
			_x params ["_key", "_why"];
			_pairs pushBack [_key, { (_x select 2) == "abandoned" && { (_x select 3) == "position" } && { (_x select 5) == _why } } count _log];
		} forEach [["diverted", "route diverted"], ["timedOut", "timed out"]];
		private _landLost = 0;
		{
			if ((_x select 2) == "released" && { (_x select 5) == "threat lost" } && { (_x select 3) == "position" } && { _forEachIndex > 0 }
				&& { ((_log select (_forEachIndex - 1)) select 2) == "holding" } && { (_x select 0) - ((_log select (_forEachIndex - 1)) select 0) < 1 }) then {
				_landLost = _landLost + 1;
			};
		} forEach _log;
		_pairs pushBack ["landLost", _landLost];
		{ _pairs pushBack [_x, _s getOrDefault [_x, 0]]; } forEach ["looks", "blindLooks"];
		[_name, _forEachIndex, _pairs] call BCB_emit;
		diag_log format ["[vp journal] %1", [_name, _role, [_u] call BCT_ownerEntries]];
	} forEach _lanes;
	{ missionNamespace setVariable [_x select 0, _x select 1]; } forEach _restore;
	[_name] call BCB_endIsolationCheck;
	[_men + _objects] call BCT_cleanup;
} forEach _scenarios;
if (!isNil "BCB_originalVpMoves") then {
	bcombat_fnc_position_moves = BCB_originalVpMoves;
	BCB_originalVpMoves = nil;
};
bcombat_degradation_distance = _saved select 0;
bcombat_owner_log_size = _saved select 1;
bcombat_player_positions_until = -1;
