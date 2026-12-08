// Live multi-unit combat stress test: 4v4 firefight across mixed hard/low/building cover
// with mid-firefight leader kill, followed by ceasefire cohesion rejoin and a strict
// post-combat invariant sweep across all surviving soldiers.

private _savedDegrade = bcombat_degradation_distance;
private _savedDangerMax = bcombat_danger_max_distance;
private _savedCoverRadius = bcombat_cover_radius;
private _savedCqb = bcombat_allow_cqb_radar;
private _savedGrenades = bcombat_allow_grenades;
private _savedSmoke = bcombat_allow_smoke_grenades;

bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_cover_radius = [40, 25];
bcombat_allow_cqb_radar = true;
bcombat_allow_grenades = true;
bcombat_allow_smoke_grenades = true;

private _cleanupObjs = [];
private _cleanupUnits = [];

// Build a mixed-cover battlefield (stone walls, low bag fences, and enterable houses) at [8000..8060, 5990..6080].
{
	_x params ["_cls", "_pos", "_dir"];
	private _obj = createVehicle [_cls, _pos, [], 0, "CAN_COLLIDE"];
	_obj setDir _dir;
	_cleanupObjs pushBack _obj;
} forEach [
	["Land_Stone_8m_F", [8002, 6002, 0], 0],
	["Land_BagFence_Long_F", [8014, 6002, 0], 0],
	["Land_Cargo_House_V1_F", [8028, 6000, 0], 0],
	["Land_Stone_8m_F", [8002, 6062, 0], 0],
	["Land_BagFence_Long_F", [8014, 6062, 0], 0],
	["Land_Cargo_House_V1_F", [8028, 6064, 0], 180]
];

private _westGrp = createGroup [west, true];
private _eastGrp = createGroup [east, true];
_cleanupUnits append [_westGrp, _eastGrp];

private _westClasses = ["B_Soldier_F", "B_Soldier_AR_F", "B_Soldier_F", "B_Soldier_F"];
private _eastClasses = ["O_Soldier_F", "O_Soldier_AR_F", "O_Soldier_F", "O_Soldier_F"];
private _westUnits = [];
private _eastUnits = [];

{
	private _u = _westGrp createUnit [_x, [8000 + (_forEachIndex * 7), 5992, 0], [], 0, "NONE"];
	_u allowDamage false;
	_u allowFleeing 0;
	_u setDir 0;
	_westUnits pushBack _u;
	_cleanupUnits pushBack _u;
} forEach _westClasses;

{
	private _u = _eastGrp createUnit [_x, [8000 + (_forEachIndex * 7), 6072, 0], [], 0, "NONE"];
	_u allowDamage false;
	_u allowFleeing 0;
	_u setDir 180;
	_eastUnits pushBack _u;
	_cleanupUnits pushBack _u;
} forEach _eastClasses;

private _allInit = true;
{
	if !([_x, 8] call BCT_waitUnitInit) then { _allInit = false; };
} forEach (_westUnits + _eastUnits);
[_allInit, "all 8 stress-test units should complete InitPost initialization"] call BCT_assertTrue;

// Track live combat telemetry to ensure the firefight actually exercised bCombat.
BCT_stress_shots = 0;
{
	_x addEventHandler ["FiredMan", { BCT_stress_shots = BCT_stress_shots + 1; }];
} forEach (_westUnits + _eastUnits);

_westGrp setBehaviour "COMBAT";
_westGrp setCombatMode "YELLOW";
_eastGrp setBehaviour "COMBAT";
_eastGrp setCombatMode "YELLOW";

private _wWp = _westGrp addWaypoint [[8010, 6018, 0], 0];
_wWp setWaypointType "MOVE";
_westGrp setCurrentWaypoint _wWp;

private _eWp = _eastGrp addWaypoint [[8010, 6046, 0], 0];
_eWp setWaypointType "MOVE";
_eastGrp setCurrentWaypoint _eWp;

// Seed mutual awareness so both squads immediately enter live fire, suppression, cover, and peeking.
{ _westGrp reveal [_x, 3]; } forEach _eastUnits;
{ _eastGrp reveal [_x, 3]; } forEach _westUnits;

// Phase A: 5s live 4v4 firefight.
sleep 5;

// Mid-firefight WEST leader kill to exercise dead-leader radio promotion window under live fire.
private _westLeader = _westUnits select 0;
_westLeader allowDamage true;
_westLeader setDamage 1;
private _leaderKilled = [{ !alive _westLeader }, 3, 0.05] call BCT_waitUntil;
[_leaderKilled, "WEST squad leader should die mid-firefight"] call BCT_assertTrue;

// Phase B: 6s continued live firefight under dead-leader promotion + cover + suppression.
sleep 6;

[BCT_stress_shots > 0, format ["live 4v4 firefight should fire rounds (shots=%1)", BCT_stress_shots]] call BCT_assertTrue;

// Phase C: Ceasefire & cohesion rejoin.
_westGrp setCombatMode "BLUE";
_eastGrp setCombatMode "BLUE";
{
	_x setCaptive true;
	removeAllWeapons _x;
	_x disableAI "ALL";
} forEach _eastUnits;

// Wait briefly for natural leader promotion; if Arma radio promotion has not fired yet, promote a survivor.
private _westSurvivors = _westUnits select { alive _x };
[count _westSurvivors, 3, "all 3 protected WEST subordinates should survive the firefight"] call BCT_assertEqual;
private _promoted = [{ alive (leader _westGrp) }, 4, 0.1] call BCT_waitUntil;
if (!_promoted && { _westSurvivors isNotEqualTo [] }) then {
	_westGrp selectLeader (_westSurvivors select 0);
};

// Move the surviving WEST leader away beyond the 25m cohesion limit so any cover-holding subordinates must rejoin.
private _newWestLeader = leader _westGrp;
if (!isNull _newWestLeader && { alive _newWestLeader }) then {
	_newWestLeader setPosATL [8010, 5935, 0];
	_newWestLeader doMove [8010, 5930, 0];
};

// Wait for active tasks, cover holds (including building travel + holdUntil + maintenance tick),
// and STOPs to release cleanly across all WEST survivors.
private _settled = [{
	(_westSurvivors findIf {
		([_x] call bcombat_fnc_has_task)
			|| { [_x] call bcombat_fnc_is_stopped }
			|| { [_x, "move"] call bcombat_fnc_owner_holds }
			|| { currentCommand _x == "STOP" }
	}) == -1
}, 32, 0.1] call BCT_waitUntil;

if (!_settled) then {
	{
		diag_log format [
			"[BCOMBAT_TEST] STRESS DIAG t=%16 u=%1 cmd=%2 task=%3 stopped=%4 handoff=%5 spd=%6 canRepo=%7 AT=%8 T=%9 FSM=%10 MOVE=%11 PATH=%12 peek=%13 covPos=%14 sup=%15",
			_x,
			currentCommand _x,
			[_x] call bcombat_fnc_task_get_name,
			[_x] call bcombat_fnc_is_stopped,
			_x getVariable ["bcombat_owner", "NIL"],
			getForcedSpeed _x,
			[_x] call bcombat_fnc_can_reposition,
			_x checkAIFeature "AUTOTARGET",
			_x checkAIFeature "TARGET",
			_x checkAIFeature "FSM",
			_x checkAIFeature "MOVE",
			_x checkAIFeature "PATH",
			_x getVariable ["bcombat_peek_stance", ""],
			[_x] call bcombat_fnc_cover_target,
			_x getVariable ["bcombat_suppression_level", 0],
			time
		];
	} forEach _westSurvivors;
};
[_settled, "all WEST survivors should finish tasks and release cover holds/STOP after ceasefire"] call BCT_assertTrue;

// Strict post-combat invariant sweep across every WEST survivor.
{
	private _u = _x;
	[currentCommand _u != "STOP", format ["survivor %1 must not be stranded in STOP", _u]] call BCT_assertTrue;
	[[_u] call bcombat_fnc_can_reposition, format ["survivor %1 must pass bcombat_fnc_can_reposition", _u]] call BCT_assertTrue;
	[getForcedSpeed _u, -1, format ["survivor %1 must not leak forceSpeed", _u]] call BCT_assertEqual;
	[_u checkAIFeature "TARGET", format ["survivor %1 must not leak disableAI TARGET", _u]] call BCT_assertTrue;
	[_u checkAIFeature "AUTOTARGET", format ["survivor %1 must not leak disableAI AUTOTARGET", _u]] call BCT_assertTrue;
	[_u checkAIFeature "FSM", format ["survivor %1 must not leak disableAI FSM", _u]] call BCT_assertTrue;
	[_u checkAIFeature "MOVE", format ["survivor %1 must not leak disableAI MOVE", _u]] call BCT_assertTrue;
	[_u checkAIFeature "PATH", format ["survivor %1 must not leak disableAI PATH", _u]] call BCT_assertTrue;
	[isNil { _u getVariable "bcombat_peek_stance" }, format ["survivor %1 must not leak bcombat_peek_stance", _u]] call BCT_assertTrue;
	[!([_u] call bcombat_fnc_cover_moving), format ["survivor %1 must not leak a cover move", _u]] call BCT_assertTrue;
	[([_u] call bcombat_fnc_cover_issued_move) isEqualTo [], format ["survivor %1 must not leak an issued cover move", _u]] call BCT_assertTrue;
	// A hearing scout's hold (20 s, by time) may still be on the record; nothing else may.
	private _record = _u getVariable "bcombat_owner";
	[isNil "_record" || { ((keys _record) select { count (_record get _x) > 0 }) isEqualTo ["scout"] }, format ["survivor %1 must not keep an owner record once bCombat holds nothing (record=%2)", _u, _u getVariable ["bcombat_owner", "NIL"]]] call BCT_assertTrue;
	[isNil { _u getVariable "bcombat_rotating" }, format ["survivor %1 must not leak bcombat_rotating", _u]] call BCT_assertTrue;
	[isNil { _u getVariable "bcombat_throw_override" }, format ["survivor %1 must not leak bcombat_throw_override", _u]] call BCT_assertTrue;
	[isNil { _u getVariable "bcombat_fire_stopped" }, format ["survivor %1 must not leak bcombat_fire_stopped", _u]] call BCT_assertTrue;
	[currentWeapon _u != "Throw", format ["survivor %1 must not remain stuck holding Throw weapon", _u]] call BCT_assertTrue;
} forEach _westSurvivors;

// Cleanup all entities and verify suppression PFH drains cleanly.
{ if (!isNull _x) then { deleteVehicle _x; }; } forEach _cleanupObjs;
[_cleanupUnits] call BCT_cleanup;

private _pfhClean = [{ bcombat_suppression_units isEqualTo [] && { bcombat_suppression_pfh == -1 } }, 3, 0.05] call BCT_waitUntil;
[_pfhClean, format ["suppression PFH should drain cleanly after combat cleanup (units=%1 pfh=%2)", count bcombat_suppression_units, bcombat_suppression_pfh]] call BCT_assertTrue;

// Restore globals.
BCT_stress_shots = nil;
bcombat_degradation_distance = _savedDegrade;
bcombat_danger_max_distance = _savedDangerMax;
bcombat_cover_radius = _savedCoverRadius;
bcombat_allow_cqb_radar = _savedCqb;
bcombat_allow_grenades = _savedGrenades;
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_player_positions_until = -1;
