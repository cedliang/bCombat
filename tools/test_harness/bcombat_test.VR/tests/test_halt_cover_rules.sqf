// The halt posture (lib/halt.sqf), continued from test_halt_cover: the cover solver's "hold" intent (S1) and how long a
// halt hold keeps a threat (T1). Each case has its own soldier, so it needs none of test_halt_cover's squad fixture.

private _savedDegrade = bcombat_degradation_distance;
private _savedDangerMax = bcombat_danger_max_distance;
private _savedAllow = bcombat_allow_halt_cover;
private _savedMode = bcombat_cover_mode;
private _savedSmoke = bcombat_allow_smoke_grenades;
private _savedInitiative = bcombat_allow_initiative;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
// The same settings as test_halt_cover: no initiative peeks or bursts from the holds, and no halt move of the
// maintenance tick's own, so only the cases' direct calls act.
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;

private _base = [6200, 3000, 0];
private _cleanup = [];

// S1. The solver's "hold" intent re-ranks like the "fight" intent: with a tall wall and a low one both in the leash, it
// takes the low one it can fire from, where "evade" takes the tall one.
private _sBase = _base vectorAdd [60, 0, 0];
private _sTall = createVehicle ["Land_Stone_8m_F", _sBase vectorAdd [-5, 3, 0], [], 0, "CAN_COLLIDE"];
private _sLow = createVehicle ["Land_BagFence_Long_F", _sBase vectorAdd [5, 3, 0], [], 0, "CAN_COLLIDE"];
{ _x setDir 0; } forEach [_sTall, _sLow];
_cleanup append [_sTall, _sLow];
private _solo = [west, _sBase] call BCT_spawnUnit;
_solo allowDamage false;
group _solo setBehaviour "COMBAT";
_cleanup append [_solo, group _solo];
[_solo, 8] call BCT_waitUnitInit;
private _sEnemy = [east, _sBase vectorAdd [0, 120, 0]] call BCT_spawnUnit;
_sEnemy disableAI "ALL";
removeAllWeapons _sEnemy;
_sEnemy allowDamage false;
_cleanup append [_sEnemy, group _sEnemy];
_solo reveal [_sEnemy, 4];
[{ ([_solo, _sEnemy] call bcombat_fnc_get_threat_anchor) select 0 }, 8, 0.1] call BCT_waitUntil;
private _sArea = [_sBase, 8, 8, 0, false];
private _pick = {
	params ["_intent"];
	_solo setPosATL _sBase;
	private _ret = [_solo, _sEnemy, [10, 10], _sArea, [], _intent] call bcombat_fnc_find_cover_pos;
	if (isNil "_ret") exitWith { "nil" };
	[["low", "tall"] select (((_ret select 0) distance2D _sTall) < ((_ret select 0) distance2D _sLow)), (_ret select 3) getOrDefault ["intent", ""]]
};
[["evade"] call _pick, ["tall", "evade"], "S1: evade should take the tall wall"] call BCT_assertEqual;
[["hold"] call _pick, ["low", "hold"], "S1: hold should take the low wall it can fire from"] call BCT_assertEqual;
// The leash: a wall farther than the area reaches is never a candidate.
private _farArea = [_sBase vectorAdd [0, -20, 0], 8, 8, 0, false];
_solo setPosATL (_sBase vectorAdd [0, -20, 0]);
private _far = [_solo, _sEnemy, [30, 30], _farArea, [], "hold"] call bcombat_fnc_find_cover_pos;
[isNil "_far" || { ((_far select 0) distance2D (_sBase vectorAdd [0, -20, 0])) <= 8.5 }, "S1: no spot outside the leash should be taken"] call BCT_assertTrue;

// T1. A halt hold keeps a threat for 60 s, where an ordinary hold counts it lost after 10 s. The enemy is moved far
// out of sight after the reveal, so the soldier's knowledge of it ages from the reveal.
private _tBase = _base vectorAdd [-80, 0, 0];
private _tGrp = createGroup [west, true];
private _tLdr = _tGrp createUnit ["B_Soldier_F", _tBase, [], 0, "NONE"];
private _tSub = _tGrp createUnit ["B_Soldier_F", _tBase vectorAdd [4, -4, 0], [], 0, "NONE"];
{ _x allowDamage false; } forEach [_tLdr, _tSub];
// The leader is pinned; the soldier may move, or its hold would be kept as "PATH lock" whatever the threat.
_tLdr disableAI "PATH";
_tGrp setBehaviour "COMBAT";
_tGrp setCombatMode "BLUE";
private _tEnemy = [east, _tBase vectorAdd [0, 80, 0]] call BCT_spawnUnit;
_tEnemy disableAI "ALL";
removeAllWeapons _tEnemy;
_tEnemy allowDamage false;
_cleanup append [_tLdr, _tSub, _tGrp, _tEnemy, group _tEnemy];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_tLdr, _tSub, _tEnemy];
_tSub reveal [_tEnemy, 4];
// Out of sight for good: the soldier's knowledge keeps the reveal's position and time and ages from there.
sleep 0.5;
_tEnemy setPosATL (_tBase vectorAdd [0, 1400, 0]);
private _aged = [{
	([_tSub, _tEnemy] call bcombat_fnc_get_target_knowledge) params ["_known", "_age"];
	_known && { _age >= bcombat_cover_threat_lost_age + 1 }
}, 25, 0.5] call BCT_waitUntil;
[_aged, "T1 fixture: the soldier's knowledge of the hidden enemy should age past 10 s"] call BCT_assertTrue;
private _tAsk = {
	params ["_epoch"];
	private _holds = false;
	isNil {
		[_tSub] call bcombat_fnc_task_clear;
		if ([_tSub, "move"] call bcombat_fnc_owner_holds) then { [_tSub, "move"] call bcombat_fnc_owner_release; };
		[_tSub, getPosATL _tSub, ["direct", "halt"] select (_epoch >= 0), _epoch] call bcombat_fnc_cover_begin;
		[_tSub, _tLdr, getPosATL _tSub, []] call bcombat_fnc_cover_claim_move;
		[_tSub] call bcombat_fnc_cover_end_move;
		[_tSub, time - 1, time + 60, 1, _tEnemy] call bcombat_fnc_cover_hold_begin;
		_tSub setVariable ["bcombat_suppression_time", -1e6];
		_tSub setVariable ["bcombat_suppression_level", 0];
		[_tSub] call bcombat_fnc_task_rejoin;
		_holds = [_tSub, "move"] call bcombat_fnc_owner_holds;
	};
	_holds
};
doStop _tSub;
[{ currentCommand _tSub == "STOP" }, 2, 0.05] call BCT_waitUntil;
private _tEpoch = ([_tGrp] call bcombat_fnc_group_halt_state) select 1;
[[_tEpoch] call _tAsk, format ["T1: a halt hold should keep a threat seen 11 s ago (last entry %1)", [_tSub] call BCT_ownerLastEntry]] call BCT_assertTrue;
doStop _tSub;
[{ currentCommand _tSub == "STOP" }, 2, 0.05] call BCT_waitUntil;
[[-1] call _tAsk, "T1: an ordinary hold should count the same threat lost"] call BCT_assertFalse;
[([_tSub, "released"] call BCT_ownerLastEntry) param [5, ""], "threat lost", "T1: the ordinary hold should end as threat lost"] call BCT_assertEqual;

// The quiet wall has its own ground and four soldiers.
call {
	#include "halt_combat.sqf"
};

bcombat_allow_halt_cover = _savedAllow;
bcombat_cover_mode = _savedMode;
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_allow_initiative = _savedInitiative;
bcombat_degradation_distance = _savedDegrade;
bcombat_danger_max_distance = _savedDangerMax;
[_cleanup] call BCT_cleanup;
