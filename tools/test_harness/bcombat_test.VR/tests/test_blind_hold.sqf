// A holder without a view and what his squad has seen (lib/blind_hold.sqf).
//   C0: with bcombat_blind_compare off the hold ends as "threat lost" on his own knowledge, and he has nothing to compare.
//   C1: on, a squadmate's contact keeps the threat alive, and he looks over his cover at the place: rises, sees, fires, comes
//       down. The enemy walks: Arma takes ten seconds to see one who stands still (docs/research/probes/blind_hold).
//   C2: a report 5 s old is acted on, one 40 s old is not and keeps no threat alive.
//   C3: a sight time without a line to the place, as a heard shot leaves it, keeps the threat alive and earns no look.
//   C4: what keeps him down: a round 1 s ago, suppression, a round 4 s ago while no squadmate has the enemy in view, his own
//       last look. A round 4 s ago with the enemy in a squadmate's view does not.
//   C12: with bcombat_blind_look off he takes no look on a report. The rest of the comparison, the squad's clock and the age of its view stay.
//   C5: waiting loses its worth: early he stays, later he goes back, sooner once his squad has moved on. A hold's longest
//       time still ends it. An option of another module enters the comparison and is carried out by its own code.
//   C6: a dead squadmate dates nothing. Another squad's sighting is none of his.
//   C7: what the question costs.
//   C8: a squadmate who is captive or unconscious dates nothing. A COVER lock, a TARGET lock and hold fire leave the threat to the hold's
//       own rules. An open line to where an enemy he was given really is, unknown to him, keeps him from no look.
//   C9: a look on a squadmate's sighting ends with the comparison that chose it.
//   C11: a look on a squadmate's sighting makes the enemy his target once he has seen him himself, and not on a clear line alone.
//   C13: if he sees him late in the look he still gets his seconds to fire, whether action records are kept or not.
//   C10: when the hold is over nothing of the clock is left on record.
(call compile preprocessFileLineNumbers "tests\blind_hold_helpers.sqf") params ["_make", "_begin"];
private _saved = [bcombat_blind_compare, bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_halt_cover, bcombat_allow_contact_cover, bcombat_fnc_blind_sight_age];
bcombat_blind_look = true;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_allow_contact_cover = false;
bcombat_blind_compare = false;

([[7725, 6275, 0]] call _make) params ["_u", "_mate", "_e", "_objects"];
private _age = _saved select 5;
[[{ ([_mate, _e] call _age) >= 0 && { ([_mate, _e] call _age) < 1 } }, 10] call BCT_waitUntil, "the squadmate sees the enemy"] call BCT_assertTrue;

private _reason = { [_u, [_u] call bcombat_fnc_cover_hold, _mate] call bcombat_fnc_cover_exit_reason };
// The options of one comparison and its winner, with nothing carried out.
private _weigh = {
	private _blind = [_u] call bcombat_fnc_blind_situation;
	if (count _blind == 0) exitWith { [[], "no blind hold"] };
	private _options = [["continue", 0]];
	private _s = createHashMapFromArray [["unit", _u], ["level", _u getVariable ["bcombat_suppression_level", 0]], ["bold", 0.5],
		["stance", [_u] call bcombat_fnc_stance_get], ["options", _options]];
	[_s, _blind] call bcombat_fnc_blind_offer;
	[_options apply { _x select 0 }, ([_options] call bcombat_fnc_utility_best) select 0]
};
private _ready = {
	params [["_minimum", 0]];
	[_u, _mate, _e, _minimum] call _begin;
	_u setUnitPos "AUTO";
	_u enableAI "PATH";
	(group _u) setCombatMode "YELLOW";
	_u setUnitCombatMode "YELLOW";
	bcombat_allow_initiative = true;
};
private _still = {
	bcombat_allow_initiative = false;
	[_u] call bcombat_fnc_task_clear;
	(group _u) setCombatMode "BLUE";
	_u setUnitCombatMode "BLUE";
	_u disableAI "PATH";
	doStop _u;
	_u setUnitPos "MIDDLE";
};
// The mate's sight time is _this seconds old, and nobody else has one.
private _report = {
	BCT_blindReport = [_mate, _this];
	bcombat_fnc_blind_sight_age = { params ["_who"]; [-1, BCT_blindReport select 1] select (_who == (BCT_blindReport select 0)) };
};

private _place = getPosATL _e;
_e enableAI "ALL";
{ _e disableAI _x; } forEach ["TARGET", "AUTOTARGET", "AUTOCOMBAT", "FSM", "WEAPONAIM"];
_e setBehaviour "CARELESS";
_e forceWalk true;
_e doMove (_place vectorAdd [30, 0, 0]);
[[{ _e distance2D _place > 1 }, 10] call BCT_waitUntil, "C1 the enemy walks"] call BCT_assertTrue;

isNil {
	call _ready;
	[call _reason, "threat lost", "C0 off, his own knowledge ends the hold"] call BCT_assertEqual;
	[[_u, objNull, true, false, true] call bcombat_fnc_initiative_try, "", "C0 off, nothing is compared"] call BCT_assertEqual;
	[isNil { ((_u getVariable "bcombat_owner") get "cover") get "blindFrom" }, true, "C0 off, no clock runs"] call BCT_assertEqual;

	bcombat_blind_compare = true;
	// How a look went is kept for the action records only.
	[1, "test_blind_hold"] call bcombat_fnc_action_set;
	[call _reason, "", "C1 on, a squadmate's contact keeps the threat alive"] call BCT_assertEqual;
	[(_u targetKnowledge _e) select 2 < 0, "C1 he has no sight of his own"] call BCT_assertTrue;
	private _did = [_u, objNull, true, false, true] call bcombat_fnc_initiative_try;
	[_did, "fire", format ["C1 he takes the look: %1", call _weigh]] call BCT_assertEqual;
	private _opening = (_u getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["opening", []];
	[[_opening param [0, ""], _opening param [3, ""]], ["Up", "blind"], "C1 he is to stand up"] call BCT_assertEqual;
	[(_opening param [2, [0, 0, 9]]) distance2D _e < 2 && { abs (((ASLToAGL (_opening param [2, [0, 0, 9]])) select 2) - 1.05) < 0.3 }, format ["C1 for a kneeling man at the place: %1", _opening]] call BCT_assertTrue;
	private _running = [];
	{
		bcombat_blind_compare = _x select 0;
		bcombat_blind_look = _x select 1;
		_running pushBack ([_u, _u getVariable ["bcombat_fire_state", createHashMap]] call bcombat_fnc_held_fire_intact);
	} forEach [[true, true], [false, true], [true, false]];
	bcombat_blind_compare = true;
	bcombat_blind_look = true;
	[_running, [true, false, false], "C9 the look may go on while the comparison and the look are on"] call BCT_assertEqual;
	bcombat_allow_initiative = true;
};
[[{ stance _u == "STAND" }, 6] call BCT_waitUntil, "C1 he stands up"] call BCT_assertTrue;
[[{ !([_u] call bcombat_fnc_has_task) }, 20] call BCT_waitUntil, "C1 the look ends"] call BCT_assertTrue;
private _log = (_u getVariable ["bcombat_owner_log", []]) select { _x select 1 == "look" };
[0, ""] call bcombat_fnc_action_set;
diag_log format ["[blind hold] C1 %1", _log];
[_log isNotEqualTo [] && { ((_log select -1) select 5) find "saw na" < 0 }, format ["C1 he saw the enemy: %1", _log]] call BCT_assertTrue;
[((_log select -1) select 5) find "fired 1" >= 0, format ["C1 and fired: %1", _log]] call BCT_assertTrue;
isNil _still;
_e disableAI "ALL";
_e setPosATL _place;
[[{ stance _u == "CROUCH" && { currentCommand _u == "STOP" } }, 10] call BCT_waitUntil, "C1 and comes down again"] call BCT_assertTrue;
sleep 2;

// A sighting 40 s old needs a mission older than that.
waitUntil { sleep 0.5; time > 41 };
isNil {
	call _ready;
	5 call _report;
	[[call _reason, call _weigh], ["", [["continue", "look", "resume"], "look"]], "C2 a report 5 s old is acted on, however long he has been blind"] call BCT_assertEqual;
	private _rest = { [call _reason, ([_u] call bcombat_fnc_squad_contact) == _e, round ([_u, _e] call bcombat_fnc_squad_view_age), "resume" in ((call _weigh) select 0)] };
	private _with = call _rest;
	bcombat_blind_look = false;
	private _without = [call _rest, (call _weigh) select 0];
	bcombat_blind_look = true;
	[[_with, _without], [["", true, 5, true], [["", true, 5, true], ["continue", "stay", "resume"]]], "C12 without the look the rest is as it was"] call BCT_assertEqual;
	15 call _report;
	// Too old to keep the threat, young enough for a look: the two clocks.
	["look" in ((call _weigh) select 0), "C2 at 15 s he may still look"] call BCT_assertTrue;
	[isNull ([_u] call bcombat_fnc_squad_contact), "C2 at 15 s the threat is lost"] call BCT_assertTrue;
	40 call _report;
	[[isNull ([_u] call bcombat_fnc_squad_contact), "look" in ((call _weigh) select 0)], [true, false], "C2 a report 40 s old is neither"] call BCT_assertEqual;

	// A STOP kept because there is nobody safe to follow. A look can use the original time only.
	private _body = bcombat_dev_body;
	1 call _report;
	[_u, "squad stopped"] call bcombat_fnc_cover_log_retained;
	bcombat_dev_body = false;
	["look" in ((call _weigh) select 0), "Body off bars the retained holder"] call BCT_assertFalse;
	bcombat_dev_body = true;
	[call _weigh, [["continue", "look"], "look"], "A look while retained, still no return"] call BCT_assertEqual;
	[_u, time, time] call bcombat_fnc_cover_hold_begin;
	["look" in ((call _weigh) select 0), "No look past the cap"] call BCT_assertFalse;
	// The sweep used to pass a player's holder by. Substitute leadership and use the report above.
	private _led = bcombat_fnc_is_player_led;
	BCT_blindLeader = _mate;
	bcombat_fnc_is_player_led = { leader (_this select 0) == BCT_blindLeader };
	[5] call _ready;
	bcombat_dev_body = false;
	call bcombat_fnc_maintenance_tick;
	[[_u] call bcombat_fnc_has_task, "Body off leaves the player squad alone"] call BCT_assertFalse;
	bcombat_dev_body = true;
	private _coverAllowed = bcombat_allow_player_group_cover;
	bcombat_allow_player_group_cover = false;
	["look" in ((call _weigh) select 0), "Player cover off bars the look"] call BCT_assertFalse;
	bcombat_allow_player_group_cover = _coverAllowed;
	[_u, "move"] call bcombat_fnc_owner_release;
	call bcombat_fnc_maintenance_tick;
	[[_u] call bcombat_fnc_has_task, "A STOP without a claim grants no look"] call BCT_assertFalse;
	[5] call _ready;
	_u setUnitCombatMode "GREEN";
	call bcombat_fnc_maintenance_tick;
	[[_u] call bcombat_fnc_has_task, "Player hold fire prevents the look"] call BCT_assertFalse;
	_u setUnitCombatMode "YELLOW";
	_u setUnitPos "DOWN";
	call bcombat_fnc_maintenance_tick;
	[[_u] call bcombat_fnc_has_task, "Player stance prevents the look"] call BCT_assertFalse;
	_u setUnitPos "AUTO";
	call bcombat_fnc_maintenance_tick;
	private _lookState = _u getVariable ["bcombat_fire_state", createHashMap];
	[(_lookState getOrDefault ["opening", []]) param [3, ""], "blind", "The player's follower takes the look on the report"] call BCT_assertEqual;
	if ("opening" in _lookState) then {
		[[_u, _lookState] call bcombat_fnc_held_fire_intact, "The look may continue"] call BCT_assertTrue;
		private _given = [east, _u getPos [12, 180]] call BCT_spawnUnit;
		_u doTarget _given;
		[assignedTarget _u, _given, "A player target is assigned"] call BCT_assertEqual;
		[[_u, _lookState] call bcombat_fnc_held_fire_intact, "Another assigned target ends the look even out of sight"] call BCT_assertFalse;
		_u doTarget objNull;
		deleteVehicle _given;
	};
	[_u] call bcombat_fnc_task_clear;
	bcombat_fnc_is_player_led = _led;
	BCT_blindLeader = nil;
	bcombat_dev_body = _body;
	call _ready;

	// C4, still with the mate's line to the place.
	1 call _report;
	private _case = {
		params ["_what", "_age", "_name", "_value", "_expected"];
		_age call _report;
		private _old = _u getVariable _name;
		_u setVariable [_name, _value];
		["look" in ((call _weigh) select 0), _expected, format ["C4 %1", _what]] call BCT_assertEqual;
		_u setVariable [_name, _old];
	};
	["in quiet he may look", 1, "bcombat_suppression_time", time - 60, true] call _case;
	["a round 1 s ago keeps him down", 1, "bcombat_suppression_time", time - 1, false] call _case;
	["a round 4 s ago does not while a squadmate sees the enemy", 1, "bcombat_suppression_time", time - 4, true] call _case;
	["it does while none has him in view", 8, "bcombat_suppression_time", time - 4, false] call _case;
	["suppression keeps him down", 1, "bcombat_suppression_level", 50, false] call _case;
	["his own last look keeps him down", 1, "bcombat_initiative", [time - 4, 1, "fire"], false] call _case;
	["a task that has just ended keeps him down", 1, "bcombat_task_end_time", time - 1, false] call _case;

	// C8, the same report under what must not count.
	{
		_x params ["_what", "_set", "_back"];
		1 call _report;
		private _before = isNull ([_u] call bcombat_fnc_squad_contact);
		call _set;
		[[_before, isNull ([_u] call bcombat_fnc_squad_contact)], [false, true], "C8 no contact with " + _what] call BCT_assertEqual;
		call _back;
	} forEach [
		["a captive squadmate", { _mate setCaptive true; }, { _mate setCaptive false; }],
		["a COVER lock", { _u disableAI "COVER"; }, { _u enableAI "COVER"; }],
		["a TARGET lock", { _u disableAI "TARGET"; }, { _u enableAI "TARGET"; }],
		["hold fire", { _u setUnitCombatMode "GREEN"; }, { _u setUnitCombatMode "YELLOW"; }]
	];
	1 call _report;
	private _other = [east, _u getPos [12, 180]] call BCT_spawnUnit;
	_other setPosATL (_u getPos [12, 180]);
	_u doTarget _other;
	[[assignedTarget _u == _other, [_u, _other] call bcombat_fnc_is_visible, "look" in ((call _weigh) select 0)], [true, true, true], "C8 an open line to an enemy he does not know of keeps him from nothing"] call BCT_assertEqual;
	_u doTarget objNull;
	deleteVehicle _other;

	bcombat_fnc_blind_sight_age = _age;
	[(call _weigh) select 1, "look", "C7 the question measured ends in a look"] call BCT_assertEqual;
	private _from = diag_tickTime;
	for "_i" from 1 to 1000 do { call _weigh; };
	private _all = (diag_tickTime - _from);
	_from = diag_tickTime;
	for "_i" from 1 to 1000 do { [_u] call bcombat_fnc_squad_contact; };
	diag_log format ["[blind hold] C7 one comparison %1 ms, one question for a contact %2 ms", _all toFixed 3, ((diag_tickTime - _from)) toFixed 3];
	// Nothing of his own until the next case: the half second below is long enough for a look.
	call _still;
};

private _screen = createVehicle ["Land_CncWall4_F", _mate getPos [1.2, 0], [], 0, "CAN_COLLIDE"];
_screen setDir 0;
_screen setPosATL (((_mate getPos [1.2, 0]) select [0, 2]) + [0]);
sleep 0.5;
isNil {
	call _ready;
	{ _x setVariable ["bcombat_position_sight", nil]; _x setVariable ["bcombat_last_sight", nil]; } forEach [_mate, _u];
	1 call _report;
	[call _reason, "", "C3 contact without a view keeps the threat alive"] call BCT_assertEqual;
	[call _weigh, [["continue", "stay", "resume"], "stay"], "C3 and he does not look, he stays"] call BCT_assertEqual;

	private _cover = (_u getVariable "bcombat_owner") get "cover";
	_cover set ["blindFrom", time - 20];
	[(call _weigh) select 1, "resume", "C5 after 20 s without a view he would rather go back"] call BCT_assertEqual;
	_cover set ["blindFrom", time - 4];
	[(call _weigh) select 1, "stay", "C5 after 4 s he waits"] call BCT_assertEqual;
	([_u] call bcombat_fnc_cover_hold) set [7, (_u distance2D _mate) - 6];
	[(call _weigh) select 1, "resume", "C5 but not once his squad is 6 m further on"] call BCT_assertEqual;
	call _ready;
	([_u] call bcombat_fnc_cover_hold) set [3, time + 5];
	["resume" in ((call _weigh) select 0), false, "C5 nor does he leave before his shortest hold is over"] call BCT_assertEqual;

	BCT_blindOther = 0;
	bcombat_blind_offers pushBack { params ["_s"]; (_s get "options") pushBack ["other", 50, "data", { params ["", "_chosen"]; BCT_blindOther = _chosen select 2; "other" }]; };
	[[_u, objNull, true, false, true] call bcombat_fnc_initiative_try, "other", "C5 an option of another module can win"] call BCT_assertEqual;
	[BCT_blindOther, "data", "C5 and its own code carries it out"] call BCT_assertEqual;
	bcombat_blind_offers deleteAt (count bcombat_blind_offers - 1);

	call _ready;
	((_u getVariable "bcombat_owner") get "cover") set ["blindFrom", time - 20];
	[[_u, objNull, true, false, true] call bcombat_fnc_initiative_try, "resume", "C5 going back is carried out"] call BCT_assertEqual;
	[[_u, "move"] call bcombat_fnc_owner_holds, false, "C5 by the end of the hold"] call BCT_assertEqual;
	["blindFrom" in ((_u getVariable ["bcombat_owner", createHashMap]) getOrDefault ["cover", createHashMap]), false, "C10 no clock is left"] call BCT_assertEqual;

	call _ready;
	([_u] call bcombat_fnc_cover_hold) set [4, time - 1];
	[_u, false, []] call bcombat_fnc_task_rejoin;
	[[_u, "move"] call bcombat_fnc_owner_holds, false, "C5 the longest time ends a hold as before"] call BCT_assertEqual;

	bcombat_fnc_blind_sight_age = _age;
	_mate setDamage 1;
	[isNull ([_u] call bcombat_fnc_squad_contact), "C6 a dead squadmate has no contact"] call BCT_assertTrue;
	call _still;
};
deleteVehicle _screen;
[[_u, _mate, _e] + _objects] call BCT_cleanup;

([[7725, 6275, 0], false] call _make) params ["_u", "_mate", "_e", "_objects"];
[[{ ([_mate, _e] call _age) >= 0 && { ([_mate, _e] call _age) < 1 } }, 10] call BCT_waitUntil, "C6 a soldier of another squad sees the enemy"] call BCT_assertTrue;
isNil {
	call _ready;
	[isNull ([_u] call bcombat_fnc_squad_contact), "C6 another squad's sighting is no contact of his"] call BCT_assertTrue;
	["look" in ((call _weigh) select 0), false, "C6 and earns no look"] call BCT_assertEqual;
	call _still;
};
[[_u, _mate, _e] + _objects] call BCT_cleanup;

// C11: the enemy stands still, so that Arma brings no sight of him by itself while the test holds it back.
{
	([[7725, 6275, 0]] call _make) params ["_u", "_mate", "_e", "_objects"];
	[[{ ([_mate, _e] call _age) >= 0 && { ([_mate, _e] call _age) < 1 } }, 10] call BCT_waitUntil, "C11 the squadmate sees the enemy"] call BCT_assertTrue;
	isNil {
		call _ready;
		[_x, "test_blind_hold"] call bcombat_fnc_action_set;
		BCT_blindOwn = [_u, bcombat_fnc_blind_seen_ago, -1];
		bcombat_fnc_blind_seen_ago = { BCT_blindOwn select 2 };
		[_u, objNull, true, false, true] call bcombat_fnc_initiative_try;
		private _opening = (_u getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["opening", []];
		[_opening param [4, -1] >= 0, format ["C11 he looks on the squadmate's sighting: %1", _opening]] call BCT_assertTrue;
	};
	private _given = { (_u getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["visible", false] };
	private _clear = { ([_u, _e] call bcombat_fnc_visibility) > bcombat_visibility_threshold && { [_u] call bcombat_fnc_peek_reached } };
	[[_clear, 6] call BCT_waitUntil, "C11 fixture, he is up with a clear line"] call BCT_assertTrue;
	[[_given, 3, 0.05] call BCT_waitUntil, false, "C11 not his target on a clear line alone"] call BCT_assertEqual;
	// He sees him late: the look has less than two seconds left.
	private _left = { ((_u getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["engageUntil", -1]) - time };
	[[{ call _left < 2 }, 12, 0.05] call BCT_waitUntil && { call _clear } && { [_u] call bcombat_fnc_has_task }, "C11 fixture, the line and the look are still there"] call BCT_assertTrue;
	BCT_blindOwn set [2, 0.5];
	[[_given, 2, 0.05] call BCT_waitUntil, "C11 his target once he has seen him himself"] call BCT_assertTrue;
	[call _left > bcombat_blind_fire_seconds - 1, format ["C13 seen late he has time to fire, with action records at %1: %2 s left", _x, call _left]] call BCT_assertTrue;
	BCT_blindOwn set [2, 4];
	sleep 1.5;
	[call _given, "C11 a man out of his sight for 4 s stays his target"] call BCT_assertTrue;
	BCT_blindOwn set [2, 7];
	[[{ !(call _given) }, 3, 0.05] call BCT_waitUntil, "C11 and not after 7 s"] call BCT_assertTrue;
	isNil _still;
	bcombat_fnc_blind_seen_ago = BCT_blindOwn select 1;
	[0, ""] call bcombat_fnc_action_set;
	[[_u, _mate, _e] + _objects] call BCT_cleanup;
} forEach [0, 2];

bcombat_blind_compare = _saved select 0;
bcombat_degradation_distance = _saved select 1;
bcombat_allow_initiative = _saved select 2;
bcombat_allow_halt_cover = _saved select 3;
bcombat_allow_contact_cover = _saved select 4;
BCT_blindReport = nil;
BCT_blindOther = nil;
BCT_blindOwn = nil;
