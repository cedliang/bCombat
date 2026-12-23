// Observer for a research run: does a follower who has stopped have protected ground ahead of him? Logs [FBT] lines
// for read.py in docs/research/probes/follower_bound. It issues no command, takes no reservation and writes only
// FBT_* variables of its own. Every geometry and score function it calls is the mod's.
//   ep   one per moment when it ends: id, fight time it began, seconds, uid, kind, attacker, evaluations
//   ev   one per examination of a moment: the man, his leader, his waypoint, the enemy he perceives and staying's scores
//   ca   one per protected, free and clear candidate ahead of him
//   n    one per second: living followers with a live MOVE waypoint, and how many were in each moment
// Kinds: h quiet hold in cover, s standing free near the slot.
FBT_reach = 55;
FBT_quiet = 6;
FBT_every = 5;

FBT_xy = { format ["%1,%2", (_this select 0) toFixed 1, (_this select 1) toFixed 1] };
FBT_log = { diag_log text ("[FBT] " + _this); };

FBT_install = {
	params ["_units"];
	{
		_x setVariable ["FBT_shot", -1e6];
		_x addEventHandler ["FiredMan", { (_this select 0) setVariable ["FBT_shot", time]; }];
	} forEach _units;
};

// "" when he is in neither moment.
FBT_kind = {
	params ["_u", "_wp"];
	private _l = leader _u;
	private _goal = _wp select 0;
	if (_u distance2D _goal <= 15 || { _l distance2D _goal <= 10 }) exitWith { "" };
	if (time - (_u getVariable ["bcombat_suppression_time", -1e6]) < FBT_quiet
		|| { time - (_u getVariable ["bcombat_last_hit", -1e6]) < FBT_quiet }) exitWith { "" };
	if ([_u] call bcombat_fnc_in_engine_attack || { [_u] call bcombat_fnc_has_task }) exitWith { "" };
	if ([_u, "move"] call bcombat_fnc_owner_holds) exitWith {
		["", "h"] select ([_u] call bcombat_fnc_cover_at_hold && { currentCommand _u == "STOP" })
	};
	if (vectorMagnitude velocity _u >= 0.3 || { !(currentCommand _u in ["", "MOVE"]) }) exitWith { "" };
	if (time - (_u getVariable ["FBT_shot", -1e6]) < 3) exitWith { "" };
	(expectedDestination _u) params [["_to", []]];
	if (count _to >= 2 && { (_to select [0, 2]) isNotEqualTo [0, 0] } && { _u distance2D _to > 10 }) exitWith { "" };
	"s"
};

// Every object the mod would consider, without its limit of 16, and the set its own search would have kept.
FBT_objects = {
	params ["_p", "_from"];
	private _all = [];
	{ if (damage _x < 1) then { _all pushBackUnique _x; }; } forEach
		(nearestTerrainObjects [_p, ["ROCK", "ROCKS", "WALL", "FENCE", "TREE", "SMALL TREE", "HIDE"], FBT_reach, true]);
	{
		if (alive _x && { !(_x isKindOf "House") || { ((_x buildingPos 0) select 0) == 0 } }) then { _all pushBackUnique _x; };
	} forEach (_p nearObjects ["Static", FBT_reach]);
	{ if (!alive _x) then { _all pushBackUnique _x; }; } forEach (nearestObjects [_p, ["LandVehicle", "Air"], FBT_reach]);
	{
		if (!(_x isKindOf "WeaponHolder") && { !(_x isKindOf "WeaponHolderSimulated") }) then { _all pushBackUnique _x; };
	} forEach (_p nearObjects ["ThingX", FBT_reach]);
	private _near = (_all select { _p distance2D _x <= (bcombat_cover_radius select 0) }) apply { [_from distanceSqr (getPosASL _x), _x] };
	_near sort true;
	[_all, (_near select [0, 16]) apply { _x select 1 }]
};

FBT_examine = {
	params ["_u", "_id", "_kind", "_wp"];
	private _t0 = diag_tickTime;
	private _l = leader _u;
	private _goal = _wp select 0;
	private _p = getPosATL _u;
	private _from = getPosASL _u;
	private _enemy = getAttackTarget _u;
	if (isNull _enemy || { !alive _enemy }) then { _enemy = _u findNearestEnemy _u; };
	private _raw = if (isNull _enemy) then { [false, false, -1, -1, west, 1000, [0, 0, 0], false] } else { _u targetKnowledge _enemy };
	private _known = [_raw, time] call bcombat_fnc_knowledge_from_raw;
	private _seen = if (isNull _enemy) then { -1 } else { [_u, _raw] call bcombat_fnc_opening_age };
	([_u, _known] call bcombat_fnc_anchor_from_knowledge) params ["_valid", "_point"];
	private _slot = formationPosition _u;
	if (_slot isEqualTo []) then { _slot = _p; };
	private _hold = [_u] call bcombat_fnc_cover_hold;
	private _level = _u getVariable ["bcombat_suppression_level", 0];
	private _here = [false, false];
	private _others = [];
	private _hereOut = 0;
	private _view = 0;
	if (_valid && { !isNull _enemy }) then {
		_here = [0.60, 1.35] apply { ([_from, _x, _point, _u, _enemy] call bcombat_fnc_close_cover_probe) select 0 };
		_view = [_u, "VIEW", _enemy] checkVisibility [eyePos _u, _point];
		// Other enemies he knows of, at the places he believes they are.
		{
			if (count _others >= 6) exitWith {};
			private _e = _x select 1;
			if (_e != _enemy && { alive _e } && { [_u, _e] call bcombat_fnc_is_enemy }) then {
				private _k = [_u, _e] call bcombat_fnc_get_threat_anchor;
				if (_k select 0) then { _others pushBack [_e, _k select 1]; };
			};
		} forEach (_u targetsQuery [objNull, sideUnknown, "", [], 60]);
		{ if !([_x select 1, _from vectorAdd [0, 0, 0.60], _u, _x select 0] call bcombat_fnc_is_hard_occluded) then { _hereOut = _hereOut + 1; }; } forEach _others;
	};
	format ["ev id=%1 t=%2 u=%3 atk=%4 k=%5 p=%6 l=%7 g=%8 slot=%9 lv=%10 beh=%11 cmd=%12 cm=%13 lvl=%14 val=%15 thr=%16 age=%17 seen=%18 lo=%19 hi=%20 view=%21 oth=%22 out=%23 hold=%24",
		_id, (time - BTF_t0) toFixed 1, _u getVariable ["BTF_uid", -1], parseNumber (_u getVariable ["BTF_isAtk", false]), _kind,
		_p call FBT_xy, (getPosATL _l) call FBT_xy, _goal call FBT_xy, _slot call FBT_xy, (vectorMagnitude velocity _l) toFixed 1,
		behaviour _u, currentCommand _u, combatMode _u, _level toFixed 0, parseNumber _valid,
		(if (_valid) then { _point } else { [0, 0] }) call FBT_xy, (_known select 1) toFixed 1, _seen toFixed 1,
		parseNumber (_here select 0), parseNumber (_here select 1), _view toFixed 2, count _others, _hereOut,
		(if (_hold isEqualTo []) then { [-1, -1, -1] } else { [time - (_hold param [3, time]), time - (_hold param [4, time]), _hold param [7, -1]] }) apply { _x toFixed 1 } joinString ","
	] call FBT_log;
	if (!_valid || { isNull _enemy }) exitWith {};

	([_p, _from] call FBT_objects) params ["_objects", "_modObjects"];
	private _slots = [];
	private _area = [_p, FBT_reach, FBT_reach, 0, false];
	{
		[_x, true, _u, _enemy, _from, _point, true, _area, group _u, [], FBT_reach, [], _slots] call bcombat_fnc_cover_eval_outdoor;
	} forEach _objects;
	{
		private _house = _x;
		private _positions = _house buildingPos -1;
		private _step = (count _positions / 6) max 1;
		for "_i" from 0 to ((count _positions - 1) min 5) do {
			_slots pushBack [AGLToASL (_positions select floor (_i * _step)), _house, 1];
		};
	} forEach ((nearestObjects [_p, ["House"], FBT_reach]) select { alive _x && { ((_x buildingPos 0) select 0) != 0 } });

	private _goalASL = AGLToASL _goal;
	private _toGoal = _from distance2D _goal;
	private _ahead = [];
	{
		private _d = _from distance2D (_x select 0);
		private _gain = _toGoal - ((_x select 0) distance2D _goal);
		if (_d <= FBT_reach && { _gain >= 4 } && { _gain >= 0.5 * _d } && { (_l distance2D (_x select 0)) <= 60 }) then {
			_ahead pushBack [_d, _forEachIndex, _gain];
		};
	} forEach _slots;
	_ahead sort true;
	private _reserved = ((group _u) getVariable ["bcombat_cover_blacklist", []]) select { (_x param [1, 0]) >= time && { (_x param [2, objNull]) != _u } };
	private _stances = [_u] call bcombat_fnc_cover_peek_stances;
	private _open = 0;
	private _taken = 0;
	private _found = 0;
	private _checked = 0;
	{
		if (_found >= 14) exitWith {};
		_x params ["_d", "_i", "_gain"];
		(_slots select _i) params ["_to", "_obj", "_type"];
		_checked = _checked + 1;
		if !(([_to, 0.60, _point, _u, _enemy] call bcombat_fnc_close_cover_probe) select 0) then { _open = _open + 1; continue };
		if ([group _u, _to, _reserved] call bcombat_fnc_cover_is_reserved || { [_to, _u] call bcombat_fnc_cover_is_occupied }
			|| { _type == 2 && { !([_to, _u] call bcombat_fnc_cover_pos_clear) } }) then { _taken = _taken + 1; continue };
		_found = _found + 1;
		private _full = ([_to, 1.35, _point, _u, _enemy] call bcombat_fnc_close_cover_probe) select 0;
		private _height = ["low", "full"] select _full;
		private _pose = [_u, _to, _point, _enemy, _stances, -1] call bcombat_fnc_cover_spot_engage_stance;
		private _path = [_from, _to, _point, _u, _enemy] call bcombat_fnc_cover_path_term;
		private _screen = [_u, _to, _point, _enemy, _pose] call bcombat_fnc_position_screen;
		private _out = 0;
		{ if !([_x select 1, _to vectorAdd [0, 0, 0.60], _u, _x select 0] call bcombat_fnc_is_hard_occluded) then { _out = _out + 1; }; } forEach _others;
		private _parts = [];
		// Cover score with no heading, as a held man is compared today, under the quiet rules (no incoming fire).
		private _quiet = [_from, _to, _point, true, "hard", _height, _type == 1, 0, false, [_slot, 0, []], _parts] call bcombat_fnc_cover_score;
		private _move = [_from, _to, _point, true, "hard", _height, _type == 1, 0, false, [_slot, bcombat_cover_drive_move, _goalASL]] call bcombat_fnc_cover_score;
		private _push = [_from, _to, _point, true, "hard", _height, _type == 1, 0, false, [_slot, bcombat_cover_drive_attack, _goalASL]] call bcombat_fnc_cover_score;
		private _delay = 0.6 * abs ((_to select 2) - (_from select 2)) + ([0, 2] select (_type == 1));
		private _terms = [];
		private _pos = [(_known select 1) max 0, _d, _path select 1, _pose, true, false, _screen, _level, _delay, 0.3 * _gain, _terms] call bcombat_fnc_position_value;
		format ["ca id=%1 e=%2 d=%3 g=%4 dl=%5 ds=%6 ty=%7 mod=%8 hi=%9 eng=%10 exp=%11 ref=%12 out=%13 cl=%14 cq=%15 cm=%16 ca=%17 pv=%18 pt=%19 q=%20",
			_id, (time - BTF_t0) toFixed 1, _d toFixed 1, _gain toFixed 1, (_l distance2D _to) toFixed 1, (_to distance2D _slot) toFixed 1,
			_type, parseNumber ((_type == 2 && { _obj in _modObjects }) || { _type == 1 && { _d <= (bcombat_cover_radius select 1) } }),
			parseNumber _full, ["-", _pose] select (_pose != ""), (_path select 1) toFixed 1, (_path select 0) toFixed 1, _out,
			((_from distance2D _point) - (_to distance2D _point)) toFixed 1, _quiet toFixed 1, _move toFixed 1, _push toFixed 1,
			_pos toFixed 1, _terms apply { _x toFixed 1 } joinString ",", _to call FBT_xy
		] call FBT_log;
	} forEach _ahead;
	format ["se id=%1 e=%2 obj=%3 slots=%4 ahead=%5 checked=%6 open=%7 taken=%8 found=%9 ms=%10",
		_id, (time - BTF_t0) toFixed 1, count _objects, count _slots, count _ahead, _checked, _open, _taken, _found, ((diag_tickTime - _t0) * 1000) toFixed 0] call FBT_log;
};

// Runs beside the fight's own observer until FBT_run is false.
FBT_watch = {
	params ["_units"];
	[_units] call FBT_install;
	waitUntil { sleep 0.05; !isNil "BTF_t0" && { time - BTF_t0 < 5 } };
	private _live = createHashMap;
	private _id = 0;
	private _close = {
		params ["_uid"];
		(_live deleteAt _uid) params ["_n", "_kind", "_begun", "_last", "", "_evals", "_atk"];
		format ["ep id=%1 b=%2 len=%3 u=%4 k=%5 atk=%6 n=%7", _n, (_begun - BTF_t0) toFixed 1, (_last - _begun) toFixed 1, _uid, _kind, _atk, _evals] call FBT_log;
	};
	while { FBT_run } do {
		private _count = [0, 0, 0, 0];
		{
			if (!alive _x || { _x == leader _x } || { [_x] call bcombat_fnc_is_player_led }) then { continue };
			private _atk = _x getVariable ["BTF_isAtk", false];
			if (_atk) then { _count set [3, (_count select 3) + 1]; };
			private _wp = (group _x) call bcombat_fnc_group_get_waypoint;
			if (_wp select 3 || { (_wp select 2) != "MOVE" }) then { continue };
			private _uid = _x getVariable ["BTF_uid", -1];
			private _kind = [_x, _wp] call FBT_kind;
			private _toGo = (leader _x) distance2D (_wp select 0);
			if (_atk) then {
				_count set [0, (_count select 0) + 1];
				if (_kind != "") then { private _i = ["h", "s"] find _kind; _count set [1 + _i, (_count select (1 + _i)) + 1]; };
			};
			private _e = _live getOrDefault [_uid, []];
			// The leader has come on, or another waypoint is current: this moment is over.
			if (_e isNotEqualTo [] && { (_e select 4) - _toGo >= 5 || { (_e select 8) isNotEqualTo (_wp select 0) } || { _kind != "" && { _kind != (_e select 1) } } }) then {
				[_uid] call _close;
				_e = [];
			};
			if (_kind == "") then { continue };
			if (_e isEqualTo []) then {
				_id = _id + 1;
				_e = [_id, _kind, time, time, _toGo, 0, parseNumber _atk, time + 2, _wp select 0];
				_live set [_uid, _e];
			};
			_e set [3, time];
			if (time >= (_e select 7)) then {
				_e set [7, time + FBT_every];
				_e set [5, (_e select 5) + 1];
				[_x, _e select 0, _kind, _wp] call FBT_examine;
			};
		} forEach _units;
		{ if (time - ((_live get _x) select 3) > 1.5) then { [_x] call _close; }; } forEach (keys _live);
		format ["n t=%1 live=%2 h=%3 s=%4 all=%5", (time - BTF_t0) toFixed 1, _count select 0, _count select 1, _count select 2, _count select 3] call FBT_log;
		sleep 1;
	};
	{ [_x] call _close; } forEach (keys _live);
	FBT_done = true;
};
