// Looks at where an enemy was seen a while ago, and more than one look at a sighting (lib/blind_hold.sqf, behind bcombat_dev_body).
// Two holders crouch blind behind low barriers side by side, their leader stands in the open. The times of sightings are set by the test.
//   M1: an enemy seen a minute ago by a squad that has seen nobody since is worth a look at the place where he was.
//   M2: a squadmate who looked or saw an enemy ten seconds ago, pressure, an assigned enemy in view and a young or lapsed memory mean no look.
//   M3: hold fire, another target of a player, a stance set by a mission, a COVER lock and a hold at its cap mean no look.
//   M4: with a part's variable or the dev feature off there is none, and what the holder weighs is what it was.
//   M5: a look on a report keeps its worth whoever has looked.
//   M6: looks that showed nobody: the next waits twice as long, the fourth never comes. A sighting by the squad starts the count afresh.
//       With bcombat_look_again off it is one look a sighting.
//   M7: the place is that of the memory, whatever Arma thinks of the enemy now. When a rise shows only the ground beside it he looks there.
//   M8: of two holders who could look in the same second one does.
//   M9: he comes up, sees the man who stands there and fires.
//   M10: a man who died unseen is looked for like any other: the look runs its time, nothing is fired, and it counts as one that showed nobody.
//   M11: seeing another man than the one he looked for makes it a look at that man.
//   M12: going back does not win a moment before the look, and does once the squad has moved on.
//   M13: the order that ends a hold ends the look.
//   M14: what the question costs.
(call compile preprocessFileLineNumbers "tests\blind_hold_helpers.sqf") params ["_make", "_begin"];
private _names = ["bcombat_dev_body", "bcombat_look_memory", "bcombat_look_again", "bcombat_blind_compare", "bcombat_blind_look", "bcombat_degradation_distance", "bcombat_allow_initiative",
	"bcombat_allow_halt_cover", "bcombat_allow_contact_cover", "bcombat_corner_routine", "bcombat_fnc_blind_sight_age", "bcombat_fnc_is_player_led", "bcombat_fnc_player_target_free"];
private _saved = _names apply { missionNamespace getVariable _x };
bcombat_dev_body = true;
bcombat_blind_compare = true;
bcombat_blind_look = true;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_allow_contact_cover = false;
bcombat_corner_routine = false;

([[7575, 3212, 0]] call _make) params ["_u", "_mate", "_e", "_objects"];
([[7563, 3212, 0], true, "Land_HBarrier_3_F", [0, 0, -0.23], [0, -2.84, 0]] call _make) params ["_v", "_other", "_second", "_more"];
_objects append _more;
[_v] joinSilent group _u;
{ deleteVehicle _x; } forEach [_other, _second];
private _squad = group _u;
_squad selectLeader _mate;
private _place = getPosASL _e;
private _behind = [7575, 3480, 0];

// His squad's knowledge of an enemy is what the test says: [soldier, age]. Nobody has a sight of anyone else.
BCT_lookReport = [objNull, -1];
bcombat_fnc_blind_sight_age = { params ["_who"]; [-1, BCT_lookReport select 1] select (_who == (BCT_lookReport select 0)) };
private _forget = {
	{ _x setVariable ["bcombat_memory", nil]; } forEach [_u, _v, _mate, _squad];
	_squad setVariable ["bcombat_squad_eyes", nil];
};
// An enemy seen by the leader _age seconds ago, and the seconds since the squad had a view and began a look.
private _seen = {
	params ["_age", ["_view", -1], ["_looked", 1e6], ["_who", _e], ["_at", _place]];
	call _forget;
	[_mate, _who, _at, time - _age, east] call bcombat_fnc_memory_note;
	_squad setVariable ["bcombat_squad_eyes", [time - ([_view, _age] select (_view < 0)), time - _looked]];
};
private _options = [];
private _weigh = {
	private _blind = [_u] call bcombat_fnc_blind_situation;
	if (count _blind == 0) exitWith { "no blind hold" };
	_options = [["continue", 0]];
	private _s = createHashMapFromArray [["unit", _u], ["level", _u getVariable ["bcombat_suppression_level", 0]], ["bold", 0.5],
		["stance", [_u] call bcombat_fnc_stance_get], ["options", _options]];
	[_s, _blind] call bcombat_fnc_blind_offer;
	([_options] call bcombat_fnc_utility_best) select 0
};
private _look = { call _weigh; (_options select { _x select 0 == "look" }) param [0, []] };
private _ready = {
	params ["_who", ["_minimum", 60], ["_cap", 120]];
	[_who, _mate, _e, _minimum, _cap] call _begin;
	_who setUnitPos "AUTO";
	_who enableAI "PATH";
	_squad setCombatMode "YELLOW";
	_who setUnitCombatMode "YELLOW";
};
private _still = {
	params ["_who"];
	bcombat_allow_initiative = false;
	[_who] call bcombat_fnc_task_clear;
	_squad setCombatMode "BLUE";
	_who setUnitCombatMode "BLUE";
	_who disableAI "PATH";
	doStop _who;
	_who setUnitPos "MIDDLE";
};
private _try = { [_this, objNull, true, false, true] call bcombat_fnc_initiative_try };

// A look is dated by its sighting, and a date before the mission is none.
[[{ time > 75 }, 90] call BCT_waitUntil, "the mission is old enough for the memories"] call BCT_assertTrue;
_e setPosATL _behind;
sleep 1;
isNil {
	bcombat_allow_initiative = true;
	[_u] call _ready;
	[60] call _seen;
	private _found = call _look;
	diag_log format ["[look memory] M1 %1", _options];
	[call _weigh, "look", format ["M1 a minute after the last sighting he looks: %1", _options]] call BCT_assertEqual;
	if (_found isNotEqualTo []) then {
		(_found select 2) params ["_who", "_at", "_pose", "_sighting", "_share"];
		[_who == _e && { _at distance2D _place < 1 }, format ["M7 at the place of the memory, though he is elsewhere: %1", _found]] call BCT_assertTrue;
		[_pose, "Up", "M1 by standing up"] call BCT_assertEqual;
		[abs (time - _sighting - 60) < 0.5 && { abs (_share - 0.87) < 0.02 }, format ["M1 dated and priced by its age: %1", _found]] call BCT_assertTrue;
	};
	[120] call _seen;
	private _late = call _look;
	[_late isNotEqualTo [] && { _late select 1 < (_found select 1) }, "M1 an older one is worth less"] call BCT_assertTrue;

	{
		_x params ["_name", "_do", "_undo", ["_winner", false]];
		[60] call _seen;
		call _do;
		private _offer = call _look;
		call _undo;
		[_offer isNotEqualTo [], _winner, format ["%1: %2", _name, _options]] call BCT_assertEqual;
	} forEach [
		["M2 a squadmate looked ten seconds ago", { [60, 60, 10] call _seen; }, {}],
		["M2 the squad saw another enemy ten seconds ago", { [60, 10] call _seen; }, {}],
		["M2 pressure", { _u setVariable ["bcombat_suppression_level", 70]; }, { _u setVariable ["bcombat_suppression_level", 0]; }],
		["M2 a round near him a second ago", { _u setVariable ["bcombat_suppression_time", time - 1]; }, { _u setVariable ["bcombat_suppression_time", time - 60]; }],
		["M2 a memory of twenty seconds is a report's", { [20, 60] call _seen; }, {}],
		["M2 a memory about to lapse is not worth it", { [178, 100] call _seen; bcombat_look_memory_least = 0.1; }, { bcombat_look_memory_least = 1/3; }],
		["M3 hold fire", { _u setUnitCombatMode "GREEN"; }, { _u setUnitCombatMode "YELLOW"; }],
		["M3 a COVER lock", { _u disableAI "COVER"; }, { _u enableAI "COVER"; }],
		["M3 a stance of the mission", { _u setUnitPos "MIDDLE"; }, { _u setUnitPos "AUTO"; }],
		["M3 the hold at its cap", { [_u, 0, 0] call _ready; }, { [_u] call _ready; }],
		["M4 the variable off", { bcombat_look_memory = false; }, { bcombat_look_memory = true; }],
		["M4 the dev feature off", { bcombat_dev_body = false; }, { bcombat_dev_body = true; }],
		["M2 all of it undone he looks", {}, {}, true]
	];
	// Another enemy whom he was given and has in view.
	[60] call _seen;
	private _view = bcombat_fnc_blind_in_view_of_his;
	bcombat_fnc_blind_in_view_of_his = { true };
	[call _look, [], "M2 he sees the enemy he was given"] call BCT_assertEqual;
	bcombat_fnc_blind_in_view_of_his = _view;
	// A player's man looks as well, unless his player gave him another target.
	private _led = bcombat_fnc_is_player_led;
	private _target = bcombat_fnc_player_target_free;
	bcombat_fnc_is_player_led = { true };
	bcombat_fnc_player_target_free = { true };
	private _free = [call _look isNotEqualTo []];
	bcombat_fnc_player_target_free = { false };
	_free pushBack (call _look isNotEqualTo []);
	bcombat_fnc_player_target_free = _target;
	bcombat_fnc_is_player_led = _led;
	[_free, [true, false], "M3 a player's target"] call BCT_assertEqual;
	// Off, the comparison is what it was, to the last number.
	private _off = [[true, false], [false, true], [true, true]] apply {
		bcombat_dev_body = _x select 0;
		bcombat_look_memory = _x select 1;
		call _weigh;
		_options apply { _x select 0 }
	};
	[_off, [["continue", "stay"], ["continue", "stay"], ["continue", "look"]], "M4 the options with a part or the dev feature off"] call BCT_assertEqual;

	// M6
	private _cover = (_u getVariable "bcombat_owner") get "cover";
	private _spent = {
		params ["_empties", "_ago", ["_again", true]];
		[90] call _seen;
		_cover set ["looks", [[_e, time - _ago - 10]]];
		_cover set ["empties", [_empties, time - _ago]];
		bcombat_look_again = _again;
		private _may = call _look isNotEqualTo [];
		bcombat_look_again = true;
		_may
	};
	[[[1, 13] call _spent, [1, 17] call _spent, [2, 25] call _spent, [2, 32] call _spent, [3, 80] call _spent], [false, true, false, true, false], "M6 pauses of 15 and 30 s, and never a fourth look"] call BCT_assertEqual;
	[[1, 40, false] call _spent, false, "M6 off it is one look a sighting"] call BCT_assertEqual;
	// The same of a report: seen ten seconds ago, looked at since, the look over for five or sixteen seconds.
	private _reported = {
		params ["_age", "_ago", "_empties", "_again"];
		call _forget;
		BCT_lookReport = [_mate, _age];
		_squad setVariable ["bcombat_squad_eyes", [time - _age, time - _ago]];
		_cover set ["looks", [[_e, time - _ago - 1]]];
		_cover set ["empties", [_empties, time - _ago]];
		bcombat_look_again = _again;
		private _may = [_u, _e, time - _age, false] call bcombat_fnc_look_spent;
		bcombat_look_again = true;
		BCT_lookReport = [objNull, -1];
		!_may
	};
	[[[10, 5, 1, true] call _reported, [20, 16, 1, true] call _reported, [20, 16, 1, false] call _reported, [2, 5, 3, true] call _reported], [false, true, false, true],
		"M6 a report too: again after the pause, one look with the part off, and at once after a new sighting"] call BCT_assertEqual;
	{ _cover deleteAt _x; } forEach ["looks", "empties"];
	[_u, false] call bcombat_fnc_cover_note_seen;
	[_u, false] call bcombat_fnc_cover_note_seen;
	private _kept = [(_cover get "empties") select 0];
	_squad setVariable ["bcombat_squad_eyes", [time + 0.1, -1]];
	[_u, false] call bcombat_fnc_cover_note_seen;
	_kept pushBack ((_cover get "empties") select 0);
	[_u, true] call bcombat_fnc_cover_note_seen;
	_kept pushBack ((_cover get "empties") select 0);
	[_kept, [2, 1, 0], "M6 the count of looks that showed nobody"] call BCT_assertEqual;
	{ _cover deleteAt _x; } forEach ["looks", "empties"];

	// M12
	[_u, 0] call _ready;
	[40, 21] call _seen;
	private _choice = [call _weigh];
	_cover = (_u getVariable "bcombat_owner") get "cover";
	bcombat_look_memory = false;
	_choice pushBack (call _weigh);
	bcombat_look_memory = true;
	diag_log format ["[look memory] M12 %1 %2", _choice, _options];
	private _hold = [_u] call bcombat_fnc_cover_hold;
	private _from = _hold select 7;
	_hold set [7, _from - 6];
	_choice pushBack (call _weigh);
	_hold set [7, _from];
	diag_log format ["[look memory] M12 moved %1", _options];
	[_choice, ["stay", "resume", "resume"], "M12 he waits for the look, not without the part, and not when his squad has moved on"] call BCT_assertEqual;

	[_u] call _ready;
	[60] call _seen;
	private _tick = diag_tickTime;
	for "_i" from 1 to 500 do { call _weigh; };
	private _with = (diag_tickTime - _tick) * 2;
	bcombat_look_memory = false;
	_tick = diag_tickTime;
	for "_i" from 1 to 500 do { call _weigh; };
	diag_log format ["[look memory] M14 ms a question: %1, without %2", _with toFixed 3, ((diag_tickTime - _tick) * 2) toFixed 3];
	bcombat_look_memory = true;
};

// M7: a high wall stands before the place, and the ground beside it is open.
private _screens = [-5, 0, 5] apply {
	private _screen = createVehicle ["Land_CncWall4_F", [7575 + _x, 3280, 0], [], 0, "CAN_COLLIDE"];
	_screen setDir 0;
	_screen setPosATL [7575 + _x, 3280, 0];
	_screen
};
sleep 0.5;
isNil {
	[50] call _seen;
	private _near = call _look;
	[110, 61] call _seen;
	private _far = call _look;
	diag_log format ["[look memory] M7 %1 %2", _near, _far];
	[_near isEqualTo [] && { _far isNotEqualTo [] } && { ((_far select 2 select 1) distance2D _place) > 10 }, format ["M7 beside a place that no rise shows: %1 %2", _near, _far]] call BCT_assertTrue;
};
{ deleteVehicle _x; } forEach _screens;
sleep 0.5;

// M8, M9: the enemy walks where he was seen.
_e setPosATL (ASLToATL _place);
_e enableAI "ALL";
{ _e disableAI _x; } forEach ["TARGET", "AUTOTARGET", "AUTOCOMBAT", "FSM", "WEAPONAIM"];
_e setBehaviour "CARELESS";
_e forceWalk true;
_mate disableAI "ALL";
_e doMove [7600, 3287, 0];
[[{ _e distance2D _place > 1 }, 10] call BCT_waitUntil, "M9 the enemy walks"] call BCT_assertTrue;
BCT_lookShots = 0;
private _fired = _u addEventHandler ["Fired", { BCT_lookShots = BCT_lookShots + 1; }];
isNil {
	{ [_x] call _ready; } forEach [_u, _v];
	[60] call _seen;
	[1, "test_look_memory"] call bcombat_fnc_action_set;
	private _did = [_u call _try, _v call _try];
	diag_log format ["[look memory] M8 %1", _did];
	[_did select 0, "fire", "M8 the first looks"] call BCT_assertEqual;
	[[_v] call bcombat_fnc_has_task, false, "M8 the second does not"] call BCT_assertEqual;
	private _opening = (_u getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["opening", []];
	[[_opening param [3, ""], (_opening param [5, -1]) > 0.8], ["memory", true], format ["M8 on memory: %1", _opening]] call BCT_assertEqual;
	private _state = _u getVariable ["bcombat_fire_state", createHashMap];
	private _running = [];
	{
		_x params ["_do", "_undo"];
		call _do;
		_running pushBack ([_u, _state] call bcombat_fnc_held_fire_intact);
		call _undo;
	} forEach [
		[{}, {}],
		[{ bcombat_look_memory = false; }, { bcombat_look_memory = true; }],
		[{ _u setUnitCombatMode "GREEN"; }, { _u setUnitCombatMode "YELLOW"; }],
		[{ BCT_lookKept = _squad getVariable "bcombat_memory"; _squad setVariable ["bcombat_memory", nil]; }, { _squad setVariable ["bcombat_memory", BCT_lookKept]; }]
	];
	[_running, [true, false, false, false], "M13 it goes on while the part, the permission to fire and the memory stand"] call BCT_assertEqual;
};
[[{ stance _u == "STAND" }, 6] call BCT_waitUntil, "M9 he stands up"] call BCT_assertTrue;
[[{ !([_u] call bcombat_fnc_has_task) }, 25] call BCT_waitUntil, "M9 the look ends"] call BCT_assertTrue;
private _log = (_u getVariable ["bcombat_owner_log", []]) select { _x select 1 == "look" };
diag_log format ["[look memory] M9 %1 shots %2", _log, BCT_lookShots];
[_log isNotEqualTo [] && { ((_log select -1) select 5) find "saw na" < 0 }, format ["M9 he saw him: %1", _log]] call BCT_assertTrue;
[BCT_lookShots > 0, "M9 and fired"] call BCT_assertTrue;
isNil { [_u] call _still; [_v] call _still; };

// M10: the one he remembers died unseen, and nobody is there.
_e disableAI "ALL";
_e allowDamage true;
_e setPosATL _behind;
[[{ stance _u == "CROUCH" && { currentCommand _u == "STOP" } }, 10] call BCT_waitUntil, "M10 he is down again"] call BCT_assertTrue;
sleep 2;
_e setDamage 1;
sleep 3;
BCT_lookShots = 0;
isNil {
	[_u] call _ready;
	bcombat_allow_initiative = true;
	[60] call _seen;
	[_u call _try, "fire", "M10 he looks for a dead man whose death nobody saw"] call BCT_assertEqual;
};
private _since = time;
[[{ stance _u == "STAND" }, 6] call BCT_waitUntil, "M10 he stands up"] call BCT_assertTrue;
[[{ !([_u] call bcombat_fnc_has_task) }, 25] call BCT_waitUntil, "M10 the look ends"] call BCT_assertTrue;
_log = (_u getVariable ["bcombat_owner_log", []]) select { _x select 1 == "look" };
diag_log format ["[look memory] M10 %1 after %2 s, shots %3", _log select -1, time - _since, BCT_lookShots];
[time - _since > bcombat_blind_look_seconds - 2, format ["M10 it runs its time: %1 s", time - _since]] call BCT_assertTrue;
[BCT_lookShots, 0, "M10 nothing is fired at the place"] call BCT_assertEqual;
isNil {
	[(([_u, "empties", [0, 0]] call bcombat_fnc_cover_field) select 0), 1, "M10 it counts as a look that showed nobody"] call BCT_assertEqual;
	[(([_u] call bcombat_fnc_memory_eyes) select 1) > time - 1, true, "M10 the squad has looked until now"] call BCT_assertEqual;
	[_u] call _still;
};

// M11: he remembers the dead one, and another man walks there.
_second = [east, ASLToATL _place] call BCT_spawnUnit;
_second allowDamage false;
removeAllWeapons _second;
{ _second disableAI _x; } forEach ["TARGET", "AUTOTARGET", "AUTOCOMBAT", "FSM", "WEAPONAIM"];
_second setBehaviour "CARELESS";
_second forceWalk true;
_second doMove [7600, 3287, 0];
[[{ stance _u == "CROUCH" && { currentCommand _u == "STOP" } }, 10] call BCT_waitUntil, "M11 he is down again"] call BCT_assertTrue;
sleep 1;
isNil {
	[_u] call _ready;
	bcombat_allow_initiative = true;
	[60] call _seen;
	[_u call _try, "fire", "M11 he looks"] call BCT_assertEqual;
};
private _state = _u getVariable ["bcombat_fire_state", createHashMap];
[[{ "sawAt" in _state }, 20] call BCT_waitUntil, "M11 he sees somebody"] call BCT_assertTrue;
[[(_state get "enemy") == _second, _state call bcombat_fnc_opening_recalls], [true, false], "M11 and it is a look at that man"] call BCT_assertEqual;

_u removeEventHandler ["Fired", _fired];
[0, ""] call bcombat_fnc_action_set;
{ [_x] call bcombat_fnc_task_clear; } forEach [_u, _v];
[[_u, _v, _mate, _e, _second] + _objects] call BCT_cleanup;
{ missionNamespace setVariable [_names select _forEachIndex, _x]; } forEach _saved;
{ missionNamespace setVariable [_x, nil]; } forEach ["BCT_lookReport", "BCT_lookShots", "BCT_lookKept"];
