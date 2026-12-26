// The trace of holds without a view (lib/blind_hold.sqf): what it writes, and that it changes nothing.
//   B0: at level 1 a look at a hold writes no HOLD line.
//   B1: a holder crouches blind, only his squadmate sees the enemy: his own sight is unknown, the squad's is fresh, a
//       rise would show the enemy's place, and the line names his missing contact as what refuses it.
//   B2: the hold ends as "threat lost" on his own knowledge while the squad's sight is fresh.
//   B3: with a sight of his own the comparison runs, and its line names the offers.
//   B4: a look leaves the owner record, the soldier's variables, stance and command as they were.
//       So does one while the squad is on the move again and the hold belongs to its halt, which nobody else has noted yet.
//   B5: what a look costs.
(call compile preprocessFileLineNumbers "tests\blind_hold_helpers.sqf") params ["_make", "_begin"];
private _saved = [bcombat_action_record, bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_halt_cover, bcombat_allow_contact_cover, bcombat_corner_routine, bcombat_blind_compare];
// Told without the comparison, which would keep his hold alive and could choose something else than a look.
bcombat_corner_routine = false;
bcombat_blind_compare = false;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_allow_contact_cover = false;

BCT_blindLines = [];
private _tap = ["bcombat_actionLine", { if ((_this select 0) in ["HOLD", "HTRY"]) then { BCT_blindLines pushBack _this; }; }] call CBA_fnc_addEventHandler;
([[7325, 6275, 0]] call _make) params ["_u", "_mate", "_e", "_objects"];
private _mine = { params ["_kind"]; BCT_blindLines select { (_x select 0) == _kind && { (_x select 3) == netId _u } } };
[[{ ([_mate, _e] call bcombat_fnc_blind_sight_age) >= 0 && { ([_mate, _e] call bcombat_fnc_blind_sight_age) < 1 } }, 10] call BCT_waitUntil, "the squadmate sees the enemy"] call BCT_assertTrue;
[(_u targetKnowledge _e) select 2 < 0, format ["the holder never saw him: %1", _u targetKnowledge _e]] call BCT_assertTrue;

isNil {
	[_u, _mate, objNull] call _begin;
	_u setUnitPos "AUTO";
	[1, "blind"] call bcombat_fnc_action_set;
	BCT_blindLines = [];
	[_u, false, []] call bcombat_fnc_task_rejoin;
	[BCT_blindLines, [], "B0 level 1 writes no line"] call BCT_assertEqual;

	[2, "blind"] call bcombat_fnc_action_set;
	bcombat_allow_initiative = true;
	(group _u) setCombatMode "YELLOW";
	_u setUnitCombatMode "YELLOW";
	_u enableAI "PATH";
	[_u, false, []] call bcombat_fnc_task_rejoin;
	private _line = (["HOLD"] call _mine) param [0, []];
	diag_log format ["[blind trace] B1 %1", _line];
	[_line isNotEqualTo [], "B1 a look at a hold writes one line"] call BCT_assertTrue;
	_line params ["", "", "", "", "_moment", "", "", "_enemy", "_others", "_view", "_rise", "_edge"];
	[_moment, "", "B1 the hold goes on"] call BCT_assertEqual;
	[[_enemy select 3, _enemy select 4], [netId _e, -1], "B1 the squad knows this enemy, the holder has no sight of his own"] call BCT_assertEqual;
	[_enemy select 5 >= 0 && { _enemy select 5 < 1.5 }, format ["B1 the squad's sight is fresh: %1", _enemy]] call BCT_assertTrue;
	[_enemy select 7 >= 0 && { _enemy select 7 < 1.5 }, "B1 and it was a view, not a sound"] call BCT_assertTrue;
	[_enemy select 9, 1, "B1 the engine gives him the place"] call BCT_assertEqual;
	[_others select [1, 4], [1, 0, 1, 0], "B1 one enemy dated, and a rise would show him"] call BCT_assertEqual;
	[_view select 0 <= bcombat_visibility_threshold, "B1 he does not see the place"] call BCT_assertTrue;
	[(_rise select 1) findIf { _x select 0 == "Up" } >= 0, format ["B1 standing would show it: %1", _rise]] call BCT_assertTrue;
	// The engine names no nearest enemy to a soldier whose squad alone knows one.
	[(_rise select 0) - ["no enemy near", "never had contact", "not his own sight"], [], "B1 only his missing contact refuses him"] call BCT_assertEqual;
	[_rise select 0 isNotEqualTo [], "B1 and it does"] call BCT_assertTrue;
	["no halt" in (_edge select 0), "B1 a step to the edge is for a halt only"] call BCT_assertTrue;
	[count (_line call bcombat_fnc_action_json) < 940, "B1 the line fits the log"] call BCT_assertTrue;

	private _names = { ((allVariables _u) select { !isNil { _u getVariable _x } }) apply { [_x, str (_u getVariable _x)] } };
	private _state = { [str (_u getVariable "bcombat_owner"), unitPos _u, currentCommand _u, call _names, str (group _u getVariable ["bcombat_halt", []])] };
	private _before = call _state;
	private _from = diag_tickTime;
	for "_i" from 1 to 20 do { [_u, [_u] call bcombat_fnc_cover_hold, "", _mate, createHashMap] call bcombat_fnc_blind_trace; };
	diag_log format ["[blind trace] B5 one look %1 ms", ((diag_tickTime - _from) * 50) toFixed 3];
	[(call _state) isEqualTo _before, "B4 a look changes nothing"] call BCT_assertTrue;

	// Asked whether players are near when that has not been looked up for a while, it leaves the looking up to the next who asks.
	private _near = [bcombat_degradation_distance, bcombat_player_positions, bcombat_player_positions_until];
	bcombat_degradation_distance = 500;
	bcombat_player_positions = [[1, 2, 3]];
	bcombat_player_positions_until = time - 1;
	_u setVariable ["bcombat_degradation_cache", nil];
	[_u, [_u] call bcombat_fnc_cover_hold, "", _mate, createHashMap] call bcombat_fnc_blind_trace;
	[[bcombat_player_positions, bcombat_player_positions_until < time, isNil { _u getVariable "bcombat_degradation_cache" }], [[[1, 2, 3]], true, true], "B4 a look keeps no note of where the players are"] call BCT_assertEqual;
	bcombat_degradation_distance = _near select 0;
	bcombat_player_positions = _near select 1;
	bcombat_player_positions_until = _near select 2;

	// As if the squad had stood until its waypoint changed.
	private _group = group _u;
	private _was = _group getVariable "bcombat_halt";
	private _trigger = [_u, "trigger", ""] call bcombat_fnc_cover_field;
	private _cover = (_u getVariable "bcombat_owner") get "cover";
	private _note = _cover get "halt";
	_cover set ["halt", 7];
	bcombat_allow_halt_cover = true;
	_group setVariable ["bcombat_halt", [time - 30, 7, [99, 99, [1, 2, 3]], getPosATL _mate]];
	_before = call _state;
	[_u, [_u] call bcombat_fnc_cover_hold, "", _mate, createHashMap] call bcombat_fnc_blind_trace;
	[([_u] call bcombat_fnc_cover_halt_epoch), 7, "B4 fixture, a hold of a halt"] call BCT_assertEqual;
	[(call _state) isEqualTo _before, format ["B4 a look notes no end of the halt: %1", _group getVariable "bcombat_halt"]] call BCT_assertTrue;
	bcombat_allow_halt_cover = false;
	if (isNil "_note") then { _cover deleteAt "halt"; } else { _cover set ["halt", _note]; };
	_group setVariable ["bcombat_halt", if (isNil "_was") then { nil } else { _was }];

	BCT_blindLines = [];
	[_u, _mate, objNull, 0] call _begin;
	[_u, false, []] call bcombat_fnc_task_rejoin;
	[((["HOLD"] call _mine) param [0, []]) param [4, ""], "threat lost", "B2 the end of the hold is named"] call BCT_assertEqual;
	[[_u, "move"] call bcombat_fnc_owner_holds, false, "B2 and he is let go as before"] call BCT_assertEqual;
	bcombat_allow_initiative = false;
	(group _u) setCombatMode "BLUE";
	_u setUnitCombatMode "BLUE";
	_u disableAI "PATH";
	doStop _u;
};

// The engine goes on renewing his sight time for up to a quarter of a minute after the wall has cut the view, so the
// line of sight and not that time says that he is blind again.
// B3: he stands up in the open lane for a moment and sees for himself, then crouches again.
_u setUnitPos "UP";
[[{ ([_u, _e] call bcombat_fnc_blind_sight_age) >= 0 && { stance _u == "STAND" } }, 15] call BCT_waitUntil,
	format ["B3 he sees for himself: %1", [stance _u, getPosATL _u, _u targetKnowledge _e, [_u, "VIEW", _e] checkVisibility [eyePos _u, aimPos _e]]]] call BCT_assertTrue;
_u setUnitPos "MIDDLE";
[[{ stance _u == "CROUCH" && { currentCommand _u == "STOP" } && { ([_u, "VIEW", _e] checkVisibility [eyePos _u, aimPos _e]) <= bcombat_visibility_threshold } }, 8] call BCT_waitUntil, "B3 and crouches again"] call BCT_assertTrue;
isNil {
	[_u, _mate, _e] call _begin;
	_u setUnitPos "AUTO";
	_u enableAI "PATH";
	(group _u) setCombatMode "YELLOW";
	_u setUnitCombatMode "YELLOW";
	bcombat_allow_initiative = true;
	BCT_blindLines = [];
	[_u, false, []] call bcombat_fnc_task_rejoin;
	private _refused = (((["HOLD"] call _mine) param [0, []]) param [10, [[]]]) select 0;
	private _did = [_u, _e, true, false, true] call bcombat_fnc_initiative_try;
	private _try = (["HTRY"] call _mine) param [0, []];
	diag_log format ["[blind trace] B3 refused %1 did %2 line %3", _refused, _did, _try];
	[_refused, [], "B3 nothing refuses a rise now"] call BCT_assertEqual;
	[_try param [10, ""], _did, "B3 the comparison's line names what he does"] call BCT_assertEqual;
	[(_try param [8, []]) findIf { _x select 0 == _try select 9 } >= 0, "B3 and the winner is among its offers"] call BCT_assertTrue;
	[_did, "fire", "B3 he takes the look"] call BCT_assertEqual;
	bcombat_allow_initiative = false;
	[_u] call bcombat_fnc_task_clear;
};

["bcombat_actionLine", _tap] call CBA_fnc_removeEventHandler;
isNil { [_saved select 0, "suite"] call bcombat_fnc_action_set; };
[[_u, _mate, _e] + _objects] call BCT_cleanup;
bcombat_degradation_distance = _saved select 1;
bcombat_allow_initiative = _saved select 2;
bcombat_allow_halt_cover = _saved select 3;
bcombat_allow_contact_cover = _saved select 4;
bcombat_corner_routine = _saved select 5;
bcombat_blind_compare = _saved select 6;
BCT_blindLines = nil;
