// What a place is worth to a soldier whose squad knows of an enemy (lib/places.sqf), and its trace.
//   P0: the points as pure numbers, for the cases a soldier without orders meets.
//   P1: the questions asked of real places: the low barrier he kneels behind, open ground, behind a wall he cannot see
//       over, and just inside the end of a wall against its middle.
//   P2: only what his own squad has had in view counts.
//   P3: the search finds places that hide him from the enemy he knows best, inside the limits asked for.
//   P4: the trace writes its lines at level 2, none at level 1, and changes nothing.
(call compile preprocessFileLineNumbers "tests\blind_hold_helpers.sqf") params ["_make"];
private _saved = [bcombat_action_record, bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_halt_cover];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;

// Worth of a place: its answers, and what the trip costs. Every sighting is new.
private _worth = {
	params ["_answers", ["_trip", 0], ["_views", []], ["_blind", 0], ["_sides", 2]];
	([_answers, _answers apply { 0 }, _sides, _views, _blind] call bcombat_fnc_place_points) params ["_fight", "_risk"];
	_fight - _risk - _trip
};
// Seconds, metres in view, and whether a squadmate fires: the price as bcombat_fnc_place_way sets it.
private _trip = {
	params ["_seconds", "_seen", ["_covered", false]];
	bcombat_place_second * _seconds + bcombat_place_seen_second * 1.7 * _seen / bcombat_place_pace * ([1, 0.5] select _covered)
};
{
	_x params ["_name", "_here", "_there", "_goes"];
	private _gain = (_there call _worth) - (_here call _worth);
	diag_log format ["[places] P0 %1: gain %2", _name, _gain toFixed 2];
	[_gain > 2.5, _goes, format ["P0 %1 (gain %2)", _name, _gain toFixed 2]] call BCT_assertEqual;
} forEach [
	["hidden and blind, a low wall 9 m off shows two enemies", [[5, 5], 0, [-1, -1], 20], [[2, 2], [4.3, 0] call _trip], true],
	["the same with the way in view of both", [[5, 5], 0, [-1, -1], 20], [[2, 2], [4.3, 13.5] call _trip], false],
	["the same with a squadmate firing", [[5, 5], 0, [-1, -1], 20], [[2, 2], [4.3, 13.5, true] call _trip], true],
	["a view of one of them against a view of both", [[2, 5], 0, [1, -1]], [[2, 2], [4.3, 0] call _trip], false],
	["a second enemy on his open flank, a corner that hides him from both", [[2, 0], 0, [1, -1]], [[2, 5], [2.8, 0] call _trip], true],
	["he sees nobody and a place as blind lies near", [[5, 5], 0, [-1, -1], 20], [[5, 5], [2.8, 0] call _trip], false],
	["a place that should show one and has not", [[2], 0, [-1], 20], [[2], [2.8, 0] call _trip], true],
	["a place that should show one and has not yet", [[2], 0, [-1], 3], [[2], [2.8, 0] call _trip], false],
	["a place that shows two and is open to one of them", [[2, 5], 0, [1, -1]], [[2, 1], [2.8, 0] call _trip], false],
	["just inside the end of a wall against its middle", [[2], 0, [-1], 0, 2], [[2], 0, [-1], 0, 1], false]
];

([[8125, 6275, 0]] call _make) params ["_u", "_mate", "_e", "_objects"];
private _base = getPosATL (_objects select 0);
[[{ ([_u, _e] call bcombat_fnc_squad_view_age) >= 0 }, 10] call BCT_waitUntil, "the squadmate sees the enemy"] call BCT_assertTrue;
private _tall = createVehicle ["Land_CncWall4_F", _base vectorAdd [-14, 0, 0], [], 0, "CAN_COLLIDE"];
_tall setDir 0;
_objects pushBack _tall;
sleep 0.2;

BCT_placeLines = [];
private _tap = ["bcombat_actionLine", { if ((_this select 0) in ["PLACE", "SPOT"]) then { BCT_placeLines pushBack _this; }; }] call CBA_fnc_addEventHandler;
isNil {
	(group _u) setVariable ["bcombat_place_known", nil];
	private _against = [_u] call bcombat_fnc_place_against;
	[_against apply { _x select 0 }, [_e], "P2 the squad's enemy is the one he weighs"] call BCT_assertEqual;
	private _stances = ["Middle", "Up"] apply { [_x] + (bcombat_stance_heights get _x) };
	private _ask = {
		params ["_at"];
		private _pos = ATLToASL _at;
		[([_u, _pos, _against, _stances, [], 500] call bcombat_fnc_place_ask) select 0, [_u, _pos, _against] call bcombat_fnc_place_ask_sides]
	};
	private _low = [getPosATL _u] call _ask;
	[(_low select 0) in [2, 3], format ["P1 behind the barrier he is hidden and can rise to fire: %1", _low]] call BCT_assertTrue;
	[([_base vectorAdd [6, -2, 0]] call _ask) select 0, 1, "P1 on open ground he sees and is seen"] call BCT_assertEqual;
	private _middle = [(getPosATL _tall) vectorAdd [0, -1.2, 0]] call _ask;
	[_middle, [5, 2], "P1 behind the middle of a high wall he is hidden standing, from both sides"] call BCT_assertEqual;
	(boundingBoxReal _tall) params ["_mn", "_mx"];
	private _end = [(getPosATL _tall) vectorAdd [(_mx select 0) - 0.4, -1.2, 0]] call _ask;
	[_end select 0, 5, "P1 just inside its end he is hidden from this enemy"] call BCT_assertEqual;
	[_end select 1 < 2, format ["P1 and not from one a little to the side: %1", _end]] call BCT_assertTrue;

	private _step = [_u, ATLToASL ((getPosATL _tall) vectorAdd [(_mx select 0) - 0.4, -1.2, 0]), _against] call bcombat_fnc_place_ask_step;
	[(_step select [0, 2]) in [[1, 0], [2, 0]], format ["P1 a step past its end shows him: %1", _step]] call BCT_assertTrue;
	([_u, getPosASL _u, _against, 25, true, []] call bcombat_fnc_place_slots) params ["_found", "_reserved"];
	private _judged = [_u, getPosASL _u, _against, _found, _reserved, 8, 24] call bcombat_fnc_place_judge;
	diag_log format ["[places] P3 %1", _judged apply { [_x select 0, _x select 2, _x select 3, _x select 4, _x select 5] }];
	[_judged findIf { ((_x select 1) select 1) == _tall } >= 0, "P3 the wall beside him is among the places"] call BCT_assertTrue;
	[_judged findIf { ((_x select 2) select 0) < 2 || { _x select 0 > 25 } || { _x select 0 < 3 } }, -1, "P3 every place hides him and is within reach"] call BCT_assertEqual;
	[([_u, getPosASL _u, _against, 3, true, []] call bcombat_fnc_place_slots) select 0, [], "P3 none within 3 m"] call BCT_assertEqual;
	private _spot = getPosASL _tall;
	private _near = _found select { ((_x select 2) select 0) distance2D _spot < 3 };
	private _left = _near apply { [(_x select 2) select 0, time] };
	private _kept = ([_u, getPosASL _u, _against, 25, true, _left] call bcombat_fnc_place_slots) select 0;
	[_kept findIf { ((_x select 2) select 0) distance2D ((_left select 0) select 0) < 2.5 }, -1, "P3 a place he has just left is not offered"] call BCT_assertEqual;

	// The mate alone is no longer of his squad: nobody has seen the enemy for him.
	private _group = group _u;
	private _own = bcombat_fnc_squad_view_age;
	bcombat_fnc_squad_view_age = { -1 };
	_group setVariable ["bcombat_place_known", nil];
	[[_u] call bcombat_fnc_place_against, [], "P2 without a view in the squad there is nobody to weigh"] call BCT_assertEqual;
	bcombat_fnc_squad_view_age = _own;
	_group setVariable ["bcombat_place_known", nil];

	[1, "places"] call bcombat_fnc_action_set;
	private _state = { [str (_u getVariable ["bcombat_owner", 0]), unitPos _u, currentCommand _u, str (group _u getVariable ["bcombat_halt", []]), _u getVariable ["bcombat_position_trip", 0]] };
	[group _u] call bcombat_fnc_group_halt_state;
	bcombat_allow_initiative = true;
	bcombat_allow_halt_cover = true;
	{ _x setCombatMode "YELLOW"; _x setBehaviour "COMBAT"; } forEach [group _u];
	_u setUnitCombatMode "YELLOW";
	_u setUnitPos "AUTO";
	_u enableAI "PATH";
	_u enableAI "AUTOCOMBAT";
	[[_u] call bcombat_fnc_place_block, "ordered to stop", "P4 a mission's stop is respected"] call BCT_assertEqual;
	private _before = call _state;
	[2, "places"] call bcombat_fnc_action_set;
	private _from = diag_tickTime;
	[_u] call bcombat_fnc_place_trace;
	diag_log format ["[places] P4 %1 ms, %2", ((diag_tickTime - _from) * 1000) toFixed 2, BCT_placeLines];
	[call _state, _before, "P4 the trace changes nothing"] call BCT_assertEqual;
	[BCT_placeLines apply { _x select 0 }, ["PLACE"], "P4 one line, and no search for a man under orders"] call BCT_assertEqual;
	[(BCT_placeLines select 0) select 5, "ordered to stop", "P4 it names the reason"] call BCT_assertEqual;
	[count ((BCT_placeLines select 0) call bcombat_fnc_action_json) < 940, "P4 the line fits the log"] call BCT_assertTrue;
	bcombat_allow_initiative = false;
	bcombat_allow_halt_cover = false;
	_u setCombatMode "BLUE";
	_u disableAI "PATH";
};
["bcombat_actionLine", _tap] call CBA_fnc_removeEventHandler;
isNil { [_saved select 0, "suite"] call bcombat_fnc_action_set; };
[[_u, _mate, _e] + _objects] call BCT_cleanup;
bcombat_degradation_distance = _saved select 1;
bcombat_allow_initiative = _saved select 2;
bcombat_allow_halt_cover = _saved select 3;
BCT_placeLines = nil;
