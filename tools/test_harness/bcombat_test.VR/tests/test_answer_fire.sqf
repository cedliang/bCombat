// Experimental: Answer Close Fire. A soldier shot at from close by weighs the shot he already has against running to
// cover, and does not lie down while he has it.
//
// One soldier stands in the open with a barrier 6 m behind him and an enemy 60 m in front.
// The first look, before he has found the enemy:
//   F1 the first round or hit after a quiet spell opens it, a second one soon after does not extend it
//   F2 while it lasts and the rounds come from close by he stays; from far off, with it over, or with no bearing he runs
//   F3 the end of suppression clears it
// The decision, once he has found him:
//   F4 setting off: he runs to cover          F5 setting on: he stays, free to fire back, also after a hit
//   F6 heavy fire, an enemy beyond the range, an empty weapon, hold fire, a lock on fire and a comrade in the line: he runs
//   F7 no view of the enemy: the shot is worth nothing
//   F8 full cover where he stands beats the shot under pressure, ducking behind a low wall does not
// The stance asked of him where the rules would lay him flat:
//   F9 setting off, or heavy fire: flat       F10 setting on: one knee; one who lies stays down; a captive gets none
// The body, under a round every second for 6 s:
//   F11 setting off: he leaves his place for the barrier
//   F12 setting on: he keeps it, is never prone and fires

private _saved = [bcombat_degradation_distance, bcombat_allow_answer_fire, bcombat_allow_halt_cover, bcombat_allow_initiative,
	bcombat_allow_smoke_grenades, bcombat_allow_grenades, bcombat_cover_radius, bcombat_answer_range, bcombat_stance_prone_min_distance,
	bcombat_allow_prone_rolls];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
bcombat_allow_smoke_grenades = false;
bcombat_allow_grenades = false;
bcombat_allow_prone_rolls = false;
bcombat_stance_prone_min_distance = 50;
bcombat_cover_radius = [25, 25];

// Own ground inside the map, about 700 m from any other test and clear of the band that belongs to the attack-order
// test (see the ground rule in tools/AGENTS.md). Beyond the map's edge the soldier found no cover to run to.
private _base = [2950, 3900, 0];
private _barrier = createVehicle ["Land_CncBarrier_F", _base vectorAdd [0, -6, 0], [], 0, "CAN_COLLIDE"];
_barrier setDir 0;
private _u = [west, _base] call BCT_spawnUnit;
private _e = [east, _base vectorAdd [0, 60, 0]] call BCT_spawnUnit;
_e hideObjectGlobal true;
{
	_x allowDamage false;
	_x allowFleeing 0;
	_x disableAI "AUTOCOMBAT";
	(group _x) setBehaviour "COMBAT";
	(group _x) setCombatMode "YELLOW";
} forEach [_u, _e];
_e disableAI "ALL";
_e setDir 180;
_u setPosATL _base;
_u setDir 0;
_u setUnitCombatMode "YELLOW";
[[_u, 8] call BCT_waitUnitInit, "the soldier should initialize"] call BCT_assertTrue;

// Shot at a moment ago, nothing decided yet.
private _fresh = {
	params [["_level", 10]];
	[_u] call bcombat_fnc_task_clear;
	{ _u setVariable [_x, nil]; } forEach ["bcombat_evasive_cover", "bcombat_cover_press_at", "bcombat_cover_decision", "bcombat_alert", "bcombat_last_hit"];
	(group _u) setVariable ["bcombat_cover_blacklist", []];
	_u setVariable ["bcombat_move_to_cover_checktime", -100];
	_u setVariable ["bcombat_suppression_level", _level];
	_u setVariable ["bcombat_disposition", 0.5];
};
// [outcome, winning option, whether return fire may follow]
private _decide = {
	params [["_level", 10], ["_trigger", ""]];
	[_level] call _fresh;
	private _follow = [];
	private _r = [_u, _e, true, false, [], _trigger, 3, [], _follow] call bcombat_fnc_evasive_cover;
	private _won = (_u getVariable ["bcombat_cover_decision", [0, ""]]) select 1;
	if ([_u] call bcombat_fnc_has_task) then { [_u] call bcombat_fnc_task_clear; };
	[_r, _won, _follow param [0, false]]
};
private _runs = ["move", "cover", false];
private _stays = ["press", "answer", true];
// A round from _this metres to the north.
private _bearing = { _u setVariable ["bcombat_fire_bearing", [time, (getPosASL _u) vectorAdd [0, 0, 1], [0, 1, 0], _e, 0, 3, _this]]; };

isNil {
	bcombat_allow_answer_fire = true;
	{ _u setVariable [_x, nil]; } forEach ["bcombat_answer_last", "bcombat_answer_until"];
	[_u] call bcombat_fnc_answer_note;
	private _until = _u getVariable ["bcombat_answer_until", -1];
	[_until, time + bcombat_answer_find, "F1 the first round opens the look"] call BCT_assertEqual;
	_u setVariable ["bcombat_answer_last", time - 5];
	_u setVariable ["bcombat_answer_until", time - 3];
	[_u] call bcombat_fnc_answer_note;
	[_u getVariable ["bcombat_answer_until", -1], time - 3, "F1 a round 5 s later does not"] call BCT_assertEqual;

	[([_u, _u targetKnowledge _e] call bcombat_fnc_opening_age) < 0, "F2 he should not have found the enemy yet"] call BCT_assertTrue;
	_u setVariable ["bcombat_answer_until", time + 1];
	60 call _bearing;
	[[] call _decide, _stays, "F2 rounds from close by, still looking: he stays"] call BCT_assertEqual;
	200 call _bearing;
	[[_u, _e] call bcombat_fnc_answer_worth, 0, "F2 rounds from far off: nothing to stay for"] call BCT_assertEqual;
	[([] call _decide) select 1, "cover", "F2 rounds from far off: he runs"] call BCT_assertEqual;
	60 call _bearing;
	_u setVariable ["bcombat_answer_until", time - 0.1];
	[([] call _decide) select 1, "cover", "F2 the look is over: he runs"] call BCT_assertEqual;
	_u setVariable ["bcombat_answer_until", time + 1];
	_u setVariable ["bcombat_fire_bearing", nil];
	[[_u, _e] call bcombat_fnc_answer_worth, 0, "F2 no bearing: nothing to stay for"] call BCT_assertEqual;

	[_u] call bcombat_fnc_suppression_reset;
	[isNil { _u getVariable "bcombat_answer_last" } && { isNil { _u getVariable "bcombat_answer_until" } }, "F3 the end of suppression clears it"] call BCT_assertTrue;
};

_e hideObjectGlobal false;
_u setUnitPos "UP";
_u doWatch _e;
_u reveal [_e, 4];
private _knows = [{ stance _u == "STAND" && { ([_u, _u targetKnowledge _e] call bcombat_fnc_opening_age) >= 0 } }, 10] call BCT_waitUntil;
[_knows, "the soldier should stand and have found the enemy himself"] call BCT_assertTrue;
_u setUnitPos "AUTO";
isNil {
	bcombat_allow_answer_fire = false;
	[[] call _decide, _runs, "F4 setting off: he runs to cover"] call BCT_assertEqual;
	bcombat_allow_answer_fire = true;
	[[] call _decide, _stays, "F5 setting on: he stays and may fire back"] call BCT_assertEqual;
	[[10, "hit"] call _decide, _stays, "F5 also after a hit"] call BCT_assertEqual;

	[[61] call _decide, _runs, "F6 heavy fire: he runs"] call BCT_assertEqual;
	[([60] call _decide) select 1, "answer", "F6 at the limit he stays"] call BCT_assertEqual;
	private _range = bcombat_answer_range;
	bcombat_answer_range = [20, 40];
	[[] call _decide, _runs, "F6 an enemy beyond the range: he runs"] call BCT_assertEqual;
	bcombat_answer_range = _range;
	private _rounds = _u ammo currentWeapon _u;
	_u setAmmo [currentWeapon _u, 0];
	[[] call _decide, _runs, "F6 an empty weapon: he runs"] call BCT_assertEqual;
	_u setAmmo [currentWeapon _u, _rounds];
	_u setUnitCombatMode "BLUE";
	[[] call _decide, _runs, "F6 hold fire: he runs"] call BCT_assertEqual;
	_u setUnitCombatMode "YELLOW";
	_u disableAI "FIREWEAPON";
	[[] call _decide, _runs, "F6 a mission lock on fire: he runs"] call BCT_assertEqual;
	_u enableAI "FIREWEAPON";
	_u setVariable ["bcombat_lof_blocked", true];
	[[_u, _e] call bcombat_fnc_answer_worth, 0, "F6 a comrade in the line: no shot"] call BCT_assertEqual;
	_u setVariable ["bcombat_lof_blocked", false];
	[[] call _decide, _stays, "F6 all clear again: he stays"] call BCT_assertEqual;

	// F8 on the comparison itself: ducking behind a low wall is worth 65, full cover 75.
	private _shot = { bcombat_answer_value - ([_this, 0.5, true] call bcombat_fnc_recover_value) };
	[60 call _shot > bcombat_cover_hard_low + bcombat_cover_stay_bonus, "F8 the shot beats ducking behind a low wall"] call BCT_assertTrue;
	[60 call _shot < bcombat_cover_hard_full + bcombat_cover_stay_bonus, "F8 full cover beats the shot under pressure"] call BCT_assertTrue;

	private _wanted = {
		_u setVariable ["bcombat_evasive_cover", nil];
		[_u, time + 8, time + 15, time + 25] call bcombat_fnc_stance_set
	};
	[] call _fresh;
	bcombat_allow_answer_fire = false;
	[call _wanted, "Down", "F9 setting off: flat"] call BCT_assertEqual;
	bcombat_allow_answer_fire = true;
	[call _wanted, "Middle", "F10 setting on: one knee"] call BCT_assertEqual;
	_u setVariable ["bcombat_suppression_level", 61];
	[call _wanted, "Down", "F9 heavy fire: flat"] call BCT_assertEqual;
	[] call _fresh;
	_u setCaptive true;
	[call _wanted, "", "F10 a captive gets no stance"] call BCT_assertEqual;
	_u setCaptive false;
};

private _wall = createVehicle ["Land_CncWall4_F", _base vectorAdd [0, 2, 0], [], 0, "CAN_COLLIDE"];
_wall setPosATL (_base vectorAdd [0, 2, 0]);
sleep 0.3;
[[_u, _e] call bcombat_fnc_answer_worth, 0, "F7 a wall in the way: no shot"] call BCT_assertEqual;
deleteVehicle _wall;

_u setUnitPos "DOWN";
[[{ stance _u == "PRONE" }, 8] call BCT_waitUntil, "the soldier should lie down"] call BCT_assertTrue;
[] call _fresh;
// The wall has just gone. He may have to find the enemy again.
[[{ ([_u, _e] call bcombat_fnc_answer_worth) > 0 }, 8] call BCT_waitUntil, format ["F10 a lying soldier has a shot too (%1)", _u targetKnowledge _e]] call BCT_assertTrue;
isNil {
	[] call _fresh;
	[[_u] call bcombat_fnc_answer_stays, "F10 but is not asked to get up for it"] call BCT_assertFalse;
};

// The body. He starts on his feet at the same place each time.
private _run = {
	params ["_on"];
	bcombat_allow_answer_fire = _on;
	[_u] call bcombat_fnc_task_clear;
	[_u] call bcombat_fnc_suppression_end;
	[_u, "move"] call bcombat_fnc_owner_release;
	_u doFollow _u;
	_u setVelocity [0, 0, 0];
	_u setPosATL _base;
	_u setDir 0;
	_u setUnitPos "UP";
	[] call _fresh;
	_u setVariable ["bcombat_suppression_time", -999];
	_u setVariable ["bcombat_bullet_last_window", nil];
	_u setVehicleAmmo 1;
	private _up = [{ stance _u == "STAND" && { [_u, _e] call bcombat_fnc_is_visible } }, 8] call BCT_waitUntil;
	[_up, "the soldier should stand with the enemy in view"] call BCT_assertTrue;
	_u setUnitPos "AUTO";
	private _from = getPosATL _u;
	private _fired = _u addEventHandler ["FiredMan", { (_this select 0) setVariable ["BCT_answer_shots", ((_this select 0) getVariable ["BCT_answer_shots", 0]) + 1]; }];
	_u setVariable ["BCT_answer_shots", 0];
	private _far = 0;
	private _prone = false;
	private _next = 0;
	private _end = time + 6;
	while { time < _end } do {
		if (time >= _next) then {
			_next = time + 1;
			60 call _bearing;
			[_u, _e, getPosATL _e, 3] call bcombat_fnc_bullet_incoming;
		};
		_far = _far max (_u distance2D _from);
		_prone = _prone || { stance _u == "PRONE" };
		sleep 0.1;
	};
	_u removeEventHandler ["FiredMan", _fired];
	[_far, _prone, _u getVariable ["BCT_answer_shots", 0]]
};
([false] call _run) params ["_far"];
[_far > 3, format ["F11 setting off: he should leave his place (%1 m)", _far]] call BCT_assertTrue;
([true] call _run) params ["_near", "_prone", "_shots"];
[_near < 2, format ["F12 setting on: he should keep it (%1 m)", _near]] call BCT_assertTrue;
[_prone, "F12 he should not lie down"] call BCT_assertFalse;
[_shots > 0, format ["F12 he should fire (%1 rounds)", _shots]] call BCT_assertTrue;

[_u] call bcombat_fnc_task_clear;
_u setVariable ["BCT_answer_shots", nil];
_saved params ["_s0", "_s1", "_s2", "_s3", "_s4", "_s5", "_s6", "_s7", "_s8", "_s9"];
bcombat_degradation_distance = _s0;
bcombat_allow_answer_fire = _s1;
bcombat_allow_halt_cover = _s2;
bcombat_allow_initiative = _s3;
bcombat_allow_smoke_grenades = _s4;
bcombat_allow_grenades = _s5;
bcombat_cover_radius = _s6;
bcombat_answer_range = _s7;
bcombat_stance_prone_min_distance = _s8;
bcombat_allow_prone_rolls = _s9;
[[_u, _e, _barrier]] call BCT_cleanup;
