// From cover to cover in RED (lib/places.sqf, dev feature Cover). A soldier crouches behind a high wall, 75 m from an enemy only
// his leader sees, who stands in the open beside him. Two walls stand straight ahead of him, 12 and 22 m nearer.
//   D1: nothing is offered with the feature off, in YELLOW, while nobody covers him, on a route, after a mission's stop, to a man
//       shot at or suppressed, or while half of those near him move.
//   D2: in RED he goes: the comparison picks the trip, he arrives behind a wall nearer to the enemy and holds there under the
//       name "closer cover". A pause follows, and the place he left is not offered.
//   D3: nobody goes nearer than 30 m to an enemy's place, and a leader goes 6 m at most.
//   D4: a waypoint given on the way ends the trip.
//   D5: what a search costs.
//   D6: the enemy he goes by dies on the way: the trip goes on.
//   D7: a way that any enemy his squad has had in view could look onto is barred.
(call compile preprocessFileLineNumbers "tests\blind_hold_helpers.sqf") params ["_make", "_begin"];
private _saved = [bcombat_dev_cover, bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_halt_cover, bcombat_allow_contact_cover, bcombat_allow_suppressive_fire];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_allow_contact_cover = false;
bcombat_allow_suppressive_fire = false;
bcombat_dev_cover = false;

// Every trip has a squad of its own: in RED Arma's attack orders and what is left of an earlier trip would mix with the next one.
private ["_u", "_mate", "_e", "_objects", "_grp", "_base", "_start"];
private _squad = {
	params ["_at", ["_walls", [[0, 12, 0], [0, 22, 0]]]];
	([_at, true, "Land_CncWall4_F", [0, 0, 0], [0, -1.2, 0]] call _make) params ["_a", "_b", "_c", "_d"];
	_u = _a; _mate = _b; _e = _c; _objects = _d;
	_grp = group _u;
	_base = getPosATL (_objects select 0);
	{
		private _wall = createVehicle ["Land_CncWall4_F", _base vectorAdd _x, [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		_objects pushBack _wall;
	} forEach _walls;
	sleep 0.2;
	[[{ ([_u, _e] call bcombat_fnc_squad_view_age) >= 0 && { ([_grp] call bcombat_fnc_group_halt_state) select 0 } }, 12] call BCT_waitUntil,
		"the squad stands and its leader sees the enemy"] call BCT_assertTrue;
	_start = getPosATL _u;
};
private _gone = {
	bcombat_dev_cover = false;
	bcombat_allow_initiative = false;
	[_u] call bcombat_fnc_task_clear;
	[[_u, _mate, _e] + _objects] call BCT_cleanup;
};
private _ready = {
	params [["_mode", "RED"]];
	_u enableAI "PATH";
	_u enableAI "AUTOCOMBAT";
	_u setUnitPos "AUTO";
	_grp setCombatMode _mode;
	{ _x setUnitCombatMode _mode; } forEach [_u];
	_mate setUnitCombatMode "BLUE";
	[_u, _mate, _e, 0, 60] call _begin;
	bcombat_allow_initiative = true;
	bcombat_allow_halt_cover = true;
	bcombat_dev_cover = true;
	_u setVariable ["bcombat_place", nil];
	bcombat_place_running = [];
	{ _grp setVariable [_x, nil]; } forEach ["bcombat_place_known", "bcombat_place_book"];
};
private _ask = {
	private _options = [];
	[createHashMapFromArray [["unit", _u], ["options", _options]]] call bcombat_fnc_place_offer;
	_options param [0, []]
};
// The trip he would be offered now, [] for none: one sweep begins the search, its frames are run here at once, and then he has it.
private _answered = bcombat_fnc_place_answered;
private _search = {
	bcombat_place_running = [];
	_u setVariable ["bcombat_place", nil];
	private _first = call _ask;
	private _steps = 0;
	while { bcombat_place_running isNotEqualTo [] && { _steps < 20 } } do { _steps = _steps + 1; [] call bcombat_fnc_place_run; };
	[_first, _steps]
};
private _offer = { call _search; call _ask };
private _why = {
	private _state = createHashMap;
	[_u, _state] call bcombat_fnc_place_wait
};

private _goes = {
	params ["_name"];
	isNil {
		[] call _ready;
		call _search;
	};
	[[_u] call bcombat_fnc_task_get_name, "bcombat_fnc_task_move_to_cover", _name + " he goes as soon as the search has an answer"] call BCT_assertEqual;
};

bcombat_fnc_place_answered = {};
[[8525, 6275, 0], [[-3, 12, 0], [3, 22, 0]]] call _squad;
isNil {
	[] call _ready;
	[call _offer, [], "D7 no trip over ground the enemy looks onto"] call BCT_assertEqual;
	private _hidden = bcombat_fnc_place_way_hidden;
	bcombat_fnc_place_way_hidden = { true };
	[call _offer isNotEqualTo [], "D7 which is all that keeps him"] call BCT_assertTrue;
	bcombat_fnc_place_way_hidden = _hidden;
	bcombat_dev_cover = false;
};
call _gone;

[[8525, 6325, 0]] call _squad;
isNil {
	[] call _ready;
	private _best = call _offer;
	diag_log format ["[closer] D1 why %1 block %2 offer %3", call _why, [_u] call bcombat_fnc_place_block, _best];
	[_best isNotEqualTo [], "D1 in RED with a squadmate's view he is offered a trip"] call BCT_assertTrue;
	private _to = ((_best select 2) select 0) select 1 select 0;
	private _watchers = [_u] call bcombat_fnc_place_known;
	[[_u, getPosASL _u, _to, _watchers] call bcombat_fnc_place_way_hidden, "D7 his way is out of view"] call BCT_assertTrue;
	private _beside = AGLToASL (_base vectorAdd [60, 15, 1.5]);
	[[_u, getPosASL _u, _to, _watchers + [[objNull, _beside, _beside, 20]]] call bcombat_fnc_place_way_hidden, false, "D7 but not from a second enemy to the side"] call BCT_assertEqual;
	private _case = {
		params ["_what", "_set", "_undo"];
		call _set;
		[call _offer, [], format ["D1 nothing: %1", _what]] call BCT_assertEqual;
		call _undo;
	};
	["feature off", { bcombat_dev_cover = false; }, { bcombat_dev_cover = true; }] call _case;
	["YELLOW", { _u setUnitCombatMode "YELLOW"; }, { _u setUnitCombatMode "RED"; }] call _case;
	private _given = bcombat_fnc_place_cover_given;
	["nobody covers him", { bcombat_fnc_place_cover_given = { 0 }; }, { bcombat_fnc_place_cover_given = _given; }] call _case;
	["shot at", { _u setVariable ["bcombat_suppression_time", time - 1]; }, { _u setVariable ["bcombat_suppression_time", time - 60]; }] call _case;
	["suppressed", { _u setVariable ["bcombat_suppression_level", 40]; }, { _u setVariable ["bcombat_suppression_level", 0]; }] call _case;
	["others moving", { bcombat_place_moving = -1; }, { bcombat_place_moving = 0.34; }] call _case;
	["AI lock", { _u disableAI "AUTOCOMBAT"; }, { _u enableAI "AUTOCOMBAT"; }] call _case;
	private _knew = _grp getVariable "bcombat_place_known";
	["a known enemy near every place", { bcombat_place_near = 74; }, { bcombat_place_near = 30; }] call _case;
	["a leader's reach", { bcombat_place_trip set [1, bcombat_place_trip_leader]; }, { bcombat_place_trip set [1, 25]; }] call _case;
	[call _offer isNotEqualTo [], "D1 and offered again once each is over"] call BCT_assertTrue;
	(call _search) params ["_first", "_steps"];
	[_first, [], "D5 the sweep that begins a search has no trip yet"] call BCT_assertEqual;
	[_steps >= 2, format ["D5 the search takes its frames: %1", _steps]] call BCT_assertTrue;
	_u setPosATL (getPosATL _u vectorAdd [2, 0, 0]);
	[call _ask, [], "D5 an answer found from another spot is not used"] call BCT_assertEqual;
	_u setPosATL (getPosATL _u vectorAdd [-2, 0, 0]);
	private _from = diag_tickTime;
	for "_i" from 1 to 20 do { { _grp setVariable [_x, nil]; } forEach ["bcombat_place_known", "bcombat_place_book"]; call _search; };
	diag_log format ["[closer] D5 a search %1 ms in %2 frames", ((diag_tickTime - _from) * 50) toFixed 2, _steps + 1];
	private _against = [_u] call bcombat_fnc_place_against;
	// No sweep of his own begins a trip before the next case is laid out.
	bcombat_dev_cover = false;
	_from = diag_tickTime;
	for "_i" from 1 to 50 do { [_u, getPosASL _u, _against] call bcombat_fnc_place_ask_step; };
	diag_log format ["[closer] a step beside his cover %1 ms", ((diag_tickTime - _from) * 20) toFixed 2];
};

bcombat_fnc_place_answered = _answered;
// The danger FSM lets him open fire at an enemy it can place well, which ends a trip as it should. Not what is asked here.
private _precision = bcombat_fnc_knprec;
bcombat_fnc_knprec = { 9 };
"D2" call _goes;
[[_u, "trigger", ""] call bcombat_fnc_cover_field, "closer cover", "D2 under its own name"] call BCT_assertEqual;
private _t = time;
[[{ !([_u] call bcombat_fnc_has_task) }, 15] call BCT_waitUntil, "D2 the trip ends"] call BCT_assertTrue;
private _log = _u getVariable ["bcombat_owner_log", []];
diag_log format ["[closer] D2 %1 s, from %2 to %3, log %4", time - _t, _start, getPosATL _u, _log select [(count _log - 6) max 0, 6]];
[(_u distance2D _e) < (_start distance2D _e) - bcombat_place_closer + 1, "D2 he is nearer to the enemy"] call BCT_assertTrue;
[[_u, "move"] call bcombat_fnc_owner_holds && { currentCommand _u == "STOP" }, "D2 and holds there"] call BCT_assertTrue;
[([getPosASL _u, 0.6, [_u, _e] call bcombat_fnc_place_of, _u, _e] call bcombat_fnc_close_cover_probe) select 0, "D2 behind cover"] call BCT_assertTrue;
isNil {
	private _state = _u getVariable "bcombat_place";
	[[_u, _state] call bcombat_fnc_place_wait, "pause", "D2 a pause follows"] call BCT_assertEqual;
	[_state get "fails", 0, "D2 it did not come to nothing"] call BCT_assertEqual;
	[((_state get "left") select 0 select 0) distance2D (ATLToASL _start) < 1, "D2 the place he left is remembered"] call BCT_assertTrue;
};

call _gone;

[[8525, 6275, 0]] call _squad;
"D4" call _goes;
sleep 0.6;
[[_u] call bcombat_fnc_has_task, "D4 he is on his way"] call BCT_assertTrue;
private _wp = _grp addWaypoint [_base vectorAdd [40, -30, 0], 0];
_grp setCurrentWaypoint _wp;
[[{ !([_u] call bcombat_fnc_has_task) }, 6] call BCT_waitUntil, "D4 the order ends the trip"] call BCT_assertTrue;
isNil {
	_u setVariable ["bcombat_place", nil];
	[[_u, createHashMap] call bcombat_fnc_place_wait, "on a route", "D4 and none is offered on a route"] call BCT_assertEqual;
};
call _gone;

[[8525, 6325, 0]] call _squad;
"D6" call _goes;
sleep 0.6;
_e allowDamage true;
_e setDamage 1;
[[{ !([_u] call bcombat_fnc_has_task) }, 15] call BCT_waitUntil, "D6 the trip ends"] call BCT_assertTrue;
_log = _u getVariable ["bcombat_owner_log", []];
diag_log format ["[closer] D6 %1", _log select [(count _log - 4) max 0, 4]];
[(_u distance2D _start) > 8 && { [_u, "move"] call bcombat_fnc_owner_holds }, "D6 he is there and holds, the enemy dead"] call BCT_assertTrue;
call _gone;

bcombat_fnc_knprec = _precision;
bcombat_dev_cover = _saved select 0;
bcombat_degradation_distance = _saved select 1;
bcombat_allow_initiative = _saved select 2;
bcombat_allow_halt_cover = _saved select 3;
bcombat_allow_contact_cover = _saved select 4;
bcombat_allow_suppressive_fire = _saved select 5;
