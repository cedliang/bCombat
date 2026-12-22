// Shared squad setup and a read-only recorder. It issues no orders. TF_noteOrders only adds counters.
TF_loaded = isClass (configFile >> "CfgPatches" >> "bcombat");
TF_squads = [];
TF_shots = createHashMap;
TF_hits = createHashMap;
// Orders can come before the recorder starts. They get a large negative time.
TF_zero = 1e6;

TF_order = {
	params ["_unit", "_kind", "_to"];
	private _at = if (_to isEqualType objNull) then { getPosATL _to } else { _to };
	diag_log text format ["[TF] order %1", [_unit getVariable ["TF_id", -1], round (100 * (time - TF_zero)), _kind,
		_at select [0, 2] apply { round _x }, currentCommand _unit]];
};

// Add a note after each command the two recovery helpers issue. The rest of the function text stays as shipped.
TF_noteOrders = {
	params ["_name", "_pairs"];
	private _code = missionNamespace getVariable [_name, {}];
	private _text = toString _code;
	private _count = 0;
	{
		_x params ["_command", "_note"];
		private _out = "";
		private _rest = _text;
		while { true } do {
			private _i = _rest find _command;
			if (_i < 0) exitWith {};
			private _end = _i + count _command;
			_out = _out + (_rest select [0, _end]) + _note;
			_rest = _rest select [_end];
			_count = _count + 1;
		};
		_text = _out + _rest;
	} forEach _pairs;
	if (_count > 0) then { missionNamespace setVariable [_name, compile _text] };
	diag_log text format ["[TF] noted %1", [_name, _count]];
	_count
};

TF_spawnSquad = {
	params ["_index", "_route", "_behaviour", "_flip"];
	_route params ["_name", "", "_start", "_goal", "_edit", "_way"];
	private _dir = _start getDir (_way select 2);
	private _group = createGroup [west, true];
	private _team = [];
	{
		_x params ["_class", "_back", "_side"];
		private _p = (_start getPos [_back, _dir + 180]) getPos [_side * _flip, _dir + 90];
		_p set [2, 0];
		private _u = _group createUnit [_class, _p, [], 0, "NONE"];
		_u setPosATL _p;
		_u setDir _dir;
		_u allowDamage false;
		_u allowFleeing 0;
		_u setVariable ["TF_id", _index * 6 + _forEachIndex];
		_u addEventHandler ["FiredMan", { params ["_who"]; private _k = _who getVariable "TF_id"; TF_shots set [_k, 1 + (TF_shots getOrDefault [_k, 0])] }];
		_team pushBack _u;
	} forEach [["B_Soldier_TL_F", 0, 0], ["B_Soldier_AR_F", 4, 1.6], ["B_Soldier_F", 4, -1.6], ["B_Soldier_F", 8, 1.6], ["B_Soldier_F", 8, -1.6], ["B_Soldier_F", 12, 0]];
	_group setFormation "WEDGE";
	_group setBehaviour _behaviour;
	_group setCombatMode "YELLOW";
	_group setSpeedMode "NORMAL";
	TF_squads pushBack [_index, _route, _group, _team, [], []];
	diag_log text format ["[TF] squad %1", [_index, _name, _start apply { round _x }, _goal apply { round _x }, _edit apply { round _x }, _behaviour]];
};

// The opponent's half-metre of torso that decides exposure for our side, by stance. FIRE rays, never bCombat's own checks.
TF_isExposed = {
	params ["_unit", "_shooter"];
	private _height = [1.0, 0.35] select (stance _unit == "PRONE");
	(lineIntersectsSurfaces [eyePos _shooter, (getPosASL _unit) vectorAdd [0, 0, _height], _unit, _shooter, true, 1, "FIRE", "GEOM"]) isEqualTo []
};

TF_plans = ["", "FORMATION PLANNED", "LEADER PLANNED", "DoNotPlan", "LEADER DIRECT", "DoNotPlanFormation", "VEHICLE PLANNED"];
TF_commands = ["", "MOVE", "STOP", "WAIT", "ATTACK", "ATTACKFIRE", "FIRE", "ATTACK AND FIRE", "FIRE AT POSITION"];
TF_code = { params ["_list", "_v"]; private _i = _list find _v; if (_i < 0) then { _v } else { _i } };

// Solid things other than people between two points.
TF_between = {
	params ["_man", "_from", "_to"];
	((lineIntersectsSurfaces [_from, _to, _man, objNull, true, 4, "GEOM", "NONE"]) apply { _x select 2 }) select { !isNull _x && { !(_x isKindOf "CAManBase") } }
};

// Fast row, four times a second: decimetre offsets from the start of the route for each original member.
TF_fast = {
	params ["_t"];
	{
		_x params ["_index", "_route", "", "_team"];
		private _base = _route select 2;
		private _row = [];
		{
			private _man = _x;
			// Did he pass through something solid since the last sample? Clipping a corner or stepping over a low wall leaves
			// one of these nine lines clear. A wall or a closed door blocks them all.
			private _now = (getPosASL _x) vectorAdd [0, 0, 1];
			private _last = _x getVariable ["TF_last", _now];
			_x setVariable ["TF_last", _now];
			private _solid = [_x, _last, _now] call TF_between;
			if (_now distance2D _last > 0.3 && { _solid isNotEqualTo [] }) then {
				private _across = (vectorNormalized (_now vectorDiff _last)) vectorCrossProduct [0, 0, 0.5];
				private _all = true;
				{
					private _side = _across vectorMultiply _x;
					{
						private _off = _side vectorAdd [0, 0, _x];
						if (_all && { ([_man, _last vectorAdd _off, _now vectorAdd _off] call TF_between) isEqualTo [] }) then { _all = false };
					} forEach [-0.5, 0, 0.6];
				} forEach [-1, 0, 1];
				diag_log text format ["[TF] cross %1", [_man getVariable "TF_id", _t, (_now select [0, 2]) apply { round _x }, parseNumber _all, (getModelInfo (_solid select 0)) select 0,
					// Named parts. A door says so.
					(([_solid select 0, "GEOM"] intersect [ASLToAGL _last, ASLToAGL _now]) apply { _x select 0 }) select [0, 3]]];
			};
			private _p = (getPosATL _x) vectorDiff _base;
			_row append [round ((_p select 0) * 10), round ((_p select 1) * 10)];
		} forEach _team;
		diag_log text format ["[TF] p %1", [_index, _t, _row]];
	} forEach TF_squads;
};

// Slow row, once a second: what each man was told, where he thinks he is going and what he can do from there.
TF_slow = {
	params ["_t"];
	{
		_x params ["_index", "_route", "_group", "_team", "_foes"];
		private _base = _route select 2;
		private _alive = _foes select { !isNull _x && { alive _x } };
		private _row = [];
		{
			private _u = _x;
			(expectedDestination _u) params [["_plan", [0, 0, 0]], ["_mode", ""]];
			private _task = "";
			private _hold = 0;
			private _moving = 0;
			if (TF_loaded) then {
				_task = ([_u] call bcombat_fnc_task_get_name) select [TF_prefix];
				_hold = parseNumber (([_u] call bcombat_fnc_cover_hold) isNotEqualTo []);
				_moving = parseNumber ([_u] call bcombat_fnc_cover_moving);
			};
			private _sight = 0;
			private _exposed = 0;
			private _near = 999;
			{
				_sight = _sight max ([_u, "VIEW", _x] checkVisibility [eyePos _u, _x modelToWorldVisualWorld (_x selectionPosition "spine3")]);
				if (_exposed == 0 && { [_u, _x] call TF_isExposed }) then { _exposed = 1 };
				_near = _near min (_u distance _x);
			} forEach _alive;
			private _far = (_plan select 0) > 1e6 || { (_plan select 0) < -1e6 };
			_row pushBack [
				[TF_commands, currentCommand _u] call TF_code,
				[TF_plans, _mode] call TF_code,
				if (_far) then { 99999 } else { round ((_plan select 0) - (_base select 0)) },
				if (_far) then { 99999 } else { round ((_plan select 1) - (_base select 1)) },
				_team find (formLeader _u),
				["STAND", "CROUCH", "PRONE"] find (stance _u),
				_task, _hold, _moving,
				round (_u getVariable ["bcombat_suppression_level", 0]),
				TF_shots getOrDefault [_u getVariable "TF_id", 0],
				TF_hits getOrDefault [_u getVariable "TF_id", 0],
				round (_sight * 100), _exposed, round _near,
				parseNumber (!isNull assignedTarget _u),
				parseNumber (_u getVariable ["bcombat_fire_stopped", false]),
				["CARELESS", "SAFE", "AWARE", "COMBAT", "STEALTH"] find (behaviour _u)
			];
		} forEach _team;
		{ diag_log text format ["[TF] s %1", [_index, _t, _forEachIndex * 3, _x]] } forEach [_row select [0, 3], _row select [3, 3]];
	} forEach TF_squads;
};

// Drive both rows from one frame handler, so every build is sampled on the same clock.
TF_startRecorder = {
	TF_prefix = count "bcombat_fnc_task_";
	TF_zero = time;
	TF_wall = diag_tickTime;
	TF_next = 0;
	TF_tick = 0;
	TF_frames = 0;
	TF_worst = 0;
	TF_lastFrame = diag_tickTime;
	TF_cost = 0;
	TF_handler = addMissionEventHandler ["EachFrame", {
		TF_frames = TF_frames + 1;
		private _now = diag_tickTime;
		TF_worst = TF_worst max (_now - TF_lastFrame);
		TF_lastFrame = _now;
		private _t = time - TF_zero;
		if (_t < TF_next) exitWith {};
		private _stamp = round (_t * 100);
		[_stamp] call TF_fast;
		if (TF_tick mod 4 == 0) then { [_stamp] call TF_slow };
		if (TF_tick mod 40 == 0) then {
			diag_log text format ["[TF] clock %1", [_stamp, round ((_now - TF_wall) * 100), TF_frames, round (TF_worst * 1000), round (TF_cost * 1000)]];
			TF_worst = 0;
		};
		TF_tick = TF_tick + 1;
		TF_next = TF_tick * 0.25;
		TF_cost = TF_cost + diag_tickTime - _now;
	}];
};

TF_stopRecorder = { removeMissionEventHandler ["EachFrame", TF_handler] };

// Move the live waypoint. If the squad already finished its first one, give it the edited goal as the next.
TF_edit = {
	params ["_stamp"];
	{
		_x params ["_index", "_route", "_group", "_team"];
		private _to = _route select 4;
		private _live = currentWaypoint _group < count waypoints _group;
		if (_live) then {
			[_group, currentWaypoint _group] setWaypointPosition [_to, 0];
		} else {
			private _wp = _group addWaypoint [_to, 0];
			_wp setWaypointType "MOVE";
			_group setCurrentWaypoint _wp;
		};
		private _now = waypointPosition [_group, currentWaypoint _group];
		diag_log text format ["[TF] edit %1", [_index, _stamp, parseNumber _live, _now apply { round _x }, round (_now distance2D _to)]];
	} forEach TF_squads;
};
