// Experimental: Fight From Cover. A soldier holding cover without a view may weigh a rise while rounds are still
// coming in, with the pressure as its cost, instead of waiting for a lull.
//
// One soldier crouches in a cover hold behind a barrier he can only see over standing, and has seen the enemy himself.
// He is under moderate fire (a round 1 s ago, suppression 40) unless a case says otherwise. The decision:
//   H1 setting off: stays                      H2 setting on: rises, on a plan marked as taken under fire
//   H3 heavy fire: stays, above the limit and by the comparison for a cautious soldier just below it
//   H4 hit 2 s ago: stays                      H5 down for 1 s only: stays
//   H6 each lock, hold fire, a mission stance, a captive: stays
//   H7 nothing seen since the last look: stays H8 without a cover hold: stays
// The pending rise:
//   H9 further rounds do not call it off, where they do call off an ordinary look
//   H10 a new waypoint and a lock do           H11 a hit does
// The body:
//   H12 he stands up under a round every second, comes down within 12 s, stays down for at least 2 s and leaves no
//       lock, speed or stance behind
//   H13 over a low wall he fires from one knee: near rounds put him flat during the burst with the setting off, and
//       not with it on; heavy fire still does
//   H14 on one knee with a shot and no task: the stance rule asks for prone with the setting off, under heavy fire,
//       after a hit, right after he came down, without a hold, under a lock and on hold fire, and keeps him on his
//       knee otherwise, for 8 s at a stretch

private _saved = [bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_halt_cover, bcombat_allow_hold_fight,
	bcombat_allow_cover, bcombat_allow_smoke_grenades];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_allow_smoke_grenades = false;

private _base = [400, 6500, 0];
private _u = [west, _base vectorAdd [0, -2.84, 0]] call BCT_spawnUnit;
private _e = [east, _base vectorAdd [0, 75, 0]] call BCT_spawnUnit;
{
	_x allowDamage false;
	_x allowFleeing 0;
	_x disableAI "AUTOCOMBAT";
	_x disableAI "PATH";
	(group _x) setBehaviour "COMBAT";
	(group _x) setCombatMode "BLUE";
	[[_x, 8] call BCT_waitUnitInit, "the soldiers should initialize"] call BCT_assertTrue;
} forEach [_u, _e];
_u setPosATL (_base vectorAdd [0, -2.84, 0]);
_u setDir 0;
_u setUnitPos "MIDDLE";
_e setUnitPos "UP";
doStop _u;
private _ready = [{
	currentCommand _u == "STOP" && { stance _u == "CROUCH" }
		&& { ([_u, _u targetKnowledge _e, time] call bcombat_fnc_sight_fix) isNotEqualTo [] }
}, 10] call BCT_waitUntil;
[_ready, "the soldier should have seen the enemy before the barrier appears"] call BCT_assertTrue;
private _wall = createVehicle ["Land_HBarrier_3_F", _base, [], 0, "CAN_COLLIDE"];
_wall setDir 0;
_wall setPosATL (_base vectorAdd [0, 0, -0.23]);
_u setUnitPos "AUTO";
_u setUnitPosWeak "Middle";
_u setVariable ["bcombat_stance", "Middle"];

private _hold = {
	[_u, _u, getPosATL _u, []] call bcombat_fnc_cover_claim_move;
	[_u, "move", ["STOP", getPosATL _u]] call bcombat_fnc_owner_note_issued;
	[_u, time + 20, time + 40, 5, _e] call bcombat_fnc_cover_hold_begin;
};
// Moderate fire: a round a second ago, nothing else going on, an even temper.
private _pressed = {
	params [["_level", 40], ["_bold", 0.5]];
	[_u] call bcombat_fnc_task_clear;
	{ _u setVariable [_x, time - 60]; } forEach ["bcombat_fire_time", "bcombat_task_end_time", "bcombat_hold_fight_down"];
	_u setVariable ["bcombat_suppression_time", time - 1];
	_u setVariable ["bcombat_last_hit", nil];
	_u setVariable ["bcombat_initiative", nil];
	_u setVariable ["bcombat_suppression_level", _level];
	_u setVariable ["bcombat_disposition", _bold];
};
private _try = { [_u, _e, _this] call bcombat_fnc_initiative_try };

isNil {
	call _hold;
	_u enableAI "PATH";
	bcombat_allow_initiative = true;
	(group _u) setCombatMode "YELLOW";
	_u setUnitCombatMode "YELLOW";

	bcombat_allow_hold_fight = false;
	[] call _pressed;
	[true call _try, "", "H1 setting off: he stays"] call BCT_assertEqual;
	bcombat_allow_hold_fight = true;
	[true call _try, "fire", "H2 setting on: he rises"] call BCT_assertEqual;
	private _plan = _u getVariable ["bcombat_fire_state", createHashMap];
	[(_plan getOrDefault ["opening", []]) param [3, ""], "pressed", "H2 the plan is marked as taken under fire"] call BCT_assertEqual;

	[61, 1] call _pressed;
	[true call _try, "", "H3 above the limit: he stays"] call BCT_assertEqual;
	[58, 0] call _pressed;
	[true call _try, "", "H3 just below it: a cautious soldier stays"] call BCT_assertEqual;
	[58, 1] call _pressed;
	[true call _try, "fire", "H3 just below it: a bold one rises"] call BCT_assertEqual;

	[] call _pressed;
	_u setVariable ["bcombat_last_hit", time - 2];
	[true call _try, "", "H4 hit 2 s ago: he stays"] call BCT_assertEqual;
	[] call _pressed;
	_u setVariable ["bcombat_hold_fight_down", time - 1];
	[true call _try, "", "H5 down for a second only: he stays"] call BCT_assertEqual;

	{
		[] call _pressed;
		_u disableAI _x;
		[true call _try, "", "H6 respects a lock on " + _x] call BCT_assertEqual;
		_u enableAI _x;
	} forEach ["COVER", "PATH", "MOVE", "FIREWEAPON", "TARGET", "AUTOTARGET"];
	[] call _pressed;
	_u setUnitCombatMode "BLUE";
	[true call _try, "", "H6 respects hold fire"] call BCT_assertEqual;
	_u setUnitCombatMode "YELLOW";
	// bCombat's own tag would make the order look like its own request.
	_u setVariable ["bcombat_stance", nil];
	_u setUnitPos "MIDDLE";
	[true call _try, "", "H6 respects a mission stance"] call BCT_assertEqual;
	_u setUnitPos "AUTO";
	_u setUnitPosWeak "Middle";
	_u setVariable ["bcombat_stance", "Middle"];
	_u setCaptive true;
	[true call _try, "", "H6 leaves a captive alone"] call BCT_assertEqual;
	_u setCaptive false;

	[] call _pressed;
	[_u, _e] call bcombat_fnc_cover_note_look;
	[true call _try, "", "H7 nothing seen since the last look: he stays"] call BCT_assertEqual;
	[_u] call bcombat_fnc_owner_clear;
	[] call _pressed;
	[false call _try, "", "H8 without a cover hold: nothing changes"] call BCT_assertEqual;

	// The pending rise.
	call _hold;
	[] call _pressed;
	[true call _try, "fire", "H9 he rises again on a new hold"] call BCT_assertEqual;
	_plan = _u getVariable ["bcombat_fire_state", createHashMap];
	_u setVariable ["bcombat_suppression_time", time];
	[[_u, _plan] call bcombat_fnc_held_fire_intact, "H9 another round does not call it off"] call BCT_assertTrue;
	private _opening = _plan get "opening";
	if (!isNil "_opening") then {
		_opening set [3, "initiative"];
		_u setVariable ["bcombat_suppression_time", time + 0.1];
		[[_u, _plan] call bcombat_fnc_held_fire_intact, "H9 an ordinary look is called off"] call BCT_assertFalse;
		_opening set [3, "pressed"];
	};
	_u setVariable ["bcombat_suppression_time", time - 1];
	private _waypoint = (group _u) addWaypoint [_base vectorAdd [0, -30, 0], 0];
	_waypoint setWaypointType "MOVE";
	(group _u) setCurrentWaypoint _waypoint;
	[[_u, _plan] call bcombat_fnc_held_fire_intact, "H10 a new waypoint calls it off"] call BCT_assertFalse;
	deleteWaypoint _waypoint;
	_u disableAI "PATH";
	[[_u, _plan] call bcombat_fnc_held_fire_intact, "H10 a lock calls it off"] call BCT_assertFalse;
	_u enableAI "PATH";
	_u setVariable ["bcombat_suppression_stance_priority", [11] call bcombat_fnc_suppression_event_priority];
	_u setVariable ["bcombat_suppression_stance_wait", time + 3];
	[_u, _plan, true] call bcombat_fnc_task_fire_update_peek;
	[_u getVariable ["bcombat_peek_stance", ""], "", "H11 a hit keeps him from getting up"] call BCT_assertEqual;
	_u setVariable ["bcombat_suppression_stance_priority", nil];
	_u setVariable ["bcombat_suppression_stance_wait", nil];
	[_u] call bcombat_fnc_task_clear;
	(group _u) setCombatMode "BLUE";
	_u setUnitCombatMode "BLUE";
};

// H12. The rounds pass 4 m away: enough to keep a lull from coming, too little to pin him.
isNil {
	call _hold;
	[] call _pressed;
	(group _u) setCombatMode "YELLOW";
	_u setUnitCombatMode "YELLOW";
	[true call _try, "fire", "H12 he takes the rise"] call BCT_assertEqual;
};
private _t0 = time;
private _next = 0;
private _rose = -1;
private _down = -1;
private _again = -1;
while { time < _t0 + 16 } do {
	if (time >= _next) then { [_u, _e, getPosATL _e, 4] call bcombat_fnc_bullet_incoming; _next = time + 1; };
	private _standing = stance _u == "STAND";
	if (_rose < 0 && { _standing }) then { _rose = time - _t0; };
	if (_rose >= 0 && { _down < 0 } && { !_standing }) then { _down = time - _t0; };
	if (_down >= 0 && { _again < 0 } && { _standing }) then { _again = time - _t0; };
	sleep 0.05;
};
(group _u) setCombatMode "BLUE";
_u setUnitCombatMode "BLUE";
[_u] call bcombat_fnc_task_clear;
diag_log format ["[BCOMBAT_TEST] INFO fight from cover: up after %1 s, down after %2 s, up again after %3 s", _rose, _down, _again];
[_rose >= 0 && { _rose < 4 }, format ["H12 he stands up under fire (%1)", _rose]] call BCT_assertTrue;
[_down >= 0 && { _down < 13 }, format ["H12 he comes down again (%1)", _down]] call BCT_assertTrue;
[_again < 0 || { _again - _down >= 2 }, format ["H12 he does not bob (down %1, up %2)", _down, _again]] call BCT_assertTrue;
[[_u getVariable ["bcombat_peek_stance", ""], getForcedSpeed _u, _u checkAIFeature "AUTOTARGET", _u checkAIFeature "TARGET"],
	["", -1, true, true], "H12 nothing is left behind"] call BCT_assertEqual;

// H13. A lower wall: one knee sees over it, lying down does not.
deleteVehicle _wall;
_wall = createVehicle ["Land_BagFence_Long_F", _base vectorAdd [0, -2, 0], [], 0, "CAN_COLLIDE"];
_wall setDir 0;
// Sunk a little: at its full height it just reaches the muzzle of a kneeling soldier, who then stands or not by chance.
_wall setPosATL (_base vectorAdd [0, -2, -0.2]);
// The value of a shot falls with the age of his last sight of the enemy, and with nothing to look at he may not have
// looked that way for half a minute. Each case starts with a soldier who has just seen him.
private _sees = {
	_u doWatch _e;
	private _seen = [{
		stance _u == "CROUCH" && { [_u, _e] call bcombat_fnc_is_visible }
			&& { ([_u, _u targetKnowledge _e, time] call bcombat_fnc_sight_fix) isNotEqualTo [] }
	}, 15] call BCT_waitUntil;
	_u doWatch objNull;
	[_seen, format ["he should have just seen the enemy over the wall (%1, last seen %2 s ago)", stance _u,
		time - ((_u targetKnowledge _e) select 2)]] call BCT_assertTrue;
};
private _burst = {
	params ["_on", "_level"];
	bcombat_allow_hold_fight = false;
	[_u] call bcombat_fnc_task_clear;
	[_u] call bcombat_fnc_owner_clear;
	[_u] call bcombat_fnc_suppression_end;
	_u setUnitPosWeak "Middle";
	_u setVariable ["bcombat_stance", "Middle"];
	call _sees;
	// A reload ends the burst, and rightly: he has to be able to finish it.
	_u setAmmo [currentWeapon _u, 30];
	isNil {
		call _hold;
		[_level] call _pressed;
		_u setUnitPosWeak "Middle";
		_u setVariable ["bcombat_stance", "Middle"];
		bcombat_allow_hold_fight = _on;
		(group _u) setCombatMode "YELLOW";
		_u setUnitCombatMode "YELLOW";
		[_u, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_e, 2]] call bcombat_fnc_task_set;
	};
	private _t = time;
	private _shot = time + 0.7;
	private _flat = 0;
	private _all = 0;
	private _posture = [];
	while { time < _t + 4 && { [_u] call bcombat_fnc_has_task } } do {
		if (time >= _shot) then { [_u, _e, getPosATL _e, 3] call bcombat_fnc_bullet_incoming; _shot = time + 1; };
		_all = _all + 1;
		private _is = [stance _u, unitPos _u, _u getVariable ["bcombat_peek_stance", ""], _u ammo currentWeapon _u];
		if (count _posture < 12 && { _posture isEqualTo [] || { ((_posture select -1) select 1) select [0, 3] isNotEqualTo (_is select [0, 3]) } }) then { _posture pushBack [(time - _t) toFixed 2, _is]; };
		if (toUpper unitPos _u == "DOWN" || { stance _u == "PRONE" }) then { _flat = _flat + 1; };
		sleep 0.05;
	};
	(group _u) setCombatMode "BLUE";
	_u setUnitCombatMode "BLUE";
	private _end = [_flat / (_all max 1), time - _t, _u getVariable ["bcombat_suppression_level", 0],
		(_u getVariable ["bcombat_evasive_cover", []]) param [0, "no answer"], (_u getVariable ["bcombat_evasive_cover", []]) param [4, ""], _posture];
	[_u] call bcombat_fnc_task_clear;
	_end
};
private _off = [false, 20] call _burst;
private _on = [true, 20] call _burst;
private _heavy = [true, 70] call _burst;
diag_log format ["[BCOMBAT_TEST] INFO burst over a low wall [share flat, seconds, level, last answer to a round, its stance]: off %1, on %2, on under heavy fire %3", _off, _on, _heavy];
[(_off select 0) > 0.2, format ["H13 setting off: near rounds put him flat during the burst (%1)", _off]] call BCT_assertTrue;
[(_on select 0) < 0.05 && { (_on select 1) > 1 }, format ["H13 setting on: he finishes it (%1)", _on]] call BCT_assertTrue;
[(_heavy select 0) > 0.5, format ["H13 heavy fire puts him flat (%1)", _heavy]] call BCT_assertTrue;
[[_u getVariable ["bcombat_peek_stance", ""], getForcedSpeed _u, _u checkAIFeature "AUTOTARGET"], ["", -1, true], "H13 nothing is left behind"] call BCT_assertEqual;

// H14.
[_u] call bcombat_fnc_suppression_end;
_u setUnitPosWeak "Middle";
call _sees;
isNil {
	// The answer to a near round behind this wall: down for three seconds.
	private _duck = { _u setVariable ["bcombat_evasive_cover", ["stay", _e, getPosASL _u, time + 1, "Down", [], time + 3]]; };
	private _asks = {
		// What the stance rule asks of him under near fire: "" when he should stay as he is.
		_u setVariable ["bcombat_stance", "Middle"];
		_u setVariable ["bcombat_hold_fight_stay", nil];
		call _duck;
		[_u, time + 5, time + 10, time + 15] call bcombat_fnc_stance_set
	};
	[_u] call bcombat_fnc_owner_clear;
	call _hold;
	(group _u) setCombatMode "YELLOW";
	_u setUnitCombatMode "YELLOW";
	[] call _pressed;
	bcombat_allow_hold_fight = false;
	[call _asks, "Down", "H14 setting off: flat"] call BCT_assertEqual;
	bcombat_allow_hold_fight = true;
	[call _asks, "", "H14 setting on: he stays on his knee"] call BCT_assertEqual;
	[61, 1] call _pressed;
	[call _asks, "Down", "H14 heavy fire: flat"] call BCT_assertEqual;
	[] call _pressed;
	_u setVariable ["bcombat_last_hit", time - 2];
	[call _asks, "Down", "H14 hit 2 s ago: flat"] call BCT_assertEqual;
	[] call _pressed;
	_u setVariable ["bcombat_hold_fight_down", time - 1];
	[call _asks, "Down", "H14 he has just come down: flat"] call BCT_assertEqual;
	[] call _pressed;
	{
		_u disableAI _x;
		[call _asks, "Down", "H14 respects a lock on " + _x] call BCT_assertEqual;
		_u enableAI _x;
	} forEach ["PATH", "FIREWEAPON"];
	_u setUnitCombatMode "BLUE";
	[call _asks, "Down", "H14 respects hold fire"] call BCT_assertEqual;
	_u setUnitCombatMode "YELLOW";
	[call _asks, "", "H14 he stays on his knee again"] call BCT_assertEqual;
	_u setVariable ["bcombat_hold_fight_stay", [time - bcombat_hold_fight_up - 1, time - 1]];
	call _duck;
	[[_u, time + 5, time + 10, time + 15] call bcombat_fnc_stance_set, "Down", "H14 8 s on his knee: down"] call BCT_assertEqual;
	[[_u] call bcombat_fnc_hold_fight_due, "H14 and he rests there"] call BCT_assertFalse;
	[] call _pressed;
	[_u] call bcombat_fnc_owner_clear;
	[call _asks, "Down", "H14 without a cover hold: flat"] call BCT_assertEqual;
	(group _u) setCombatMode "BLUE";
	_u setUnitCombatMode "BLUE";
};

_saved params ["_distance", "_initiative", "_haltCover", "_holdFight", "_cover", "_smoke"];
bcombat_allow_smoke_grenades = _smoke;
bcombat_allow_cover = _cover;
bcombat_allow_hold_fight = _holdFight;
bcombat_allow_halt_cover = _haltCover;
bcombat_allow_initiative = _initiative;
bcombat_degradation_distance = _distance;
bcombat_player_positions_until = -1;
[[_wall, _u, _e]] call BCT_cleanup;
