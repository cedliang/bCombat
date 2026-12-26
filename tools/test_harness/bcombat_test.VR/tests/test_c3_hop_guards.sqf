// Direct hops (lib/hop.sqf), the helper's own contract:
//   G1: bcombat_fnc_hop_probe is a dry run: it changes nothing on the soldier, passing or not.
//   G2: The probe refuses what a hop must not do (distance, mission locks and stances, speed caps, wounds, weapons,
//       busy or missing animations, thin obstacles, an occupied spot) and picks the gait from the mission's stance.
//   G3: A new mission lock stops even a fresh plan. A stale one must clear the route again.
//   G4: Every way out of a running hop inside a cover move (bcombat_enable = false, unconscious, captive, death,
//       a leg wound, an order to walk) ends the hop and gives MOVE, PATH, speed and the task's AI features back.
//   G5: With no arrival test a hop stops on the spot; a caller's arrival test ends it there instead.
//   G6: A snap's ownMoveDest lets the underlying doMove finish planning without tripping "order", while a different doMove does.
//   G7: A crouched hop arriving under active suppression holds crouch (no transient prone drop in AUTO).
//   G8: A standalone hop over an active doMove settles before restoring MOVE/PATH and never teleports onto the stale spline.
//   G9: An engine ATTACK under COMBAT/RED neither aborts a cover hop nor teleports when MOVE/PATH return on arrival.
//       He runs it upright and kneels at the spot, and gets MOVE back only on his knee.
//       What a run that began with a doMove of its own takes for an order: not an ATTACK, and not a plan still being made.
//   G10: Stall detection requires closing toward the leg target (progDist), not sideways drift at constant distance.
//   G11: An outgoing sprint cannot pull the body back on a zero-time tick during the blend.

private _savedDetail = bcombat_degradation_distance;
private _savedAllowSmoke = bcombat_allow_smoke_grenades;
private _savedAllowHop = bcombat_allow_driven_movement;
private _savedSides = +bcombat_allowed_sides;
private _savedEnable = bcombat_enable;
private _savedGaits = bcombat_hop_gaits;

bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_driven_movement = true;
bcombat_allowed_sides = [west];

private _cleanup = [];
private _why = { params ["_u", "_dest"]; ([_u, _dest] call bcombat_fnc_hop_probe) get "why" };

// ============================================================================
// G1/G2: the probe
// ============================================================================
private _base = [4600, 5600, 0];
private _u = [west, _base] call BCT_spawnUnit;
_cleanup pushBack _u;
_u allowDamage false;
_u allowFleeing 0;
(group _u) setBehaviour "AWARE";
(group _u) setCombatMode "BLUE";
[[_u, 8] call BCT_waitUnitInit, "G unit init"] call BCT_assertTrue;
private _clear = _base vectorAdd [5, 0, 0];

// G1: nothing the probe reads is written, whether it passes or refuses.
private _snapshot = {
	[
		_u checkAIFeature "MOVE", _u checkAIFeature "PATH", getForcedSpeed _u, unitPos _u,
		_u getVariable ["bcombat_stance", ""], currentCommand _u,
		isNil { _u getVariable "bcombat_hop" }, isNil { _u getVariable "bcombat_hop_ai_state" },
		_u getVariable ["bcombat_debug_last_move", []]
	]
};
private _before = call _snapshot;
private _plan = [_u, _clear] call bcombat_fnc_hop_probe;
[_plan get "why", "", format ["G1 a clear 5 m hop should pass the probe (plan=%1 state=%2)", _plan, animationState _u]] call BCT_assertEqual;
[[_plan get "gait", _plan get "stance", _plan get "move"], ["crouch", "Middle", "AmovPknlMrunSrasWrflDf"], "G1 the default gait should be the crouched rifle run"] call BCT_assertEqual;
[_u, _base vectorAdd [1, 0, 0]] call bcombat_fnc_hop_probe;
[_u, _base vectorAdd [14, 0, 0]] call bcombat_fnc_hop_probe;
[call _snapshot, _before, "G1 probing must change nothing on the soldier"] call BCT_assertEqual;
sleep 0.3;
[[_u] call bcombat_fnc_hop_active, "G1 probing must start no hop"] call BCT_assertFalse;

// G2: what the probe refuses.
[[_u, _base vectorAdd [1, 0, 0]] call _why, "too short", "G2 under 1.5 m"] call BCT_assertEqual;
[[_u, _base vectorAdd [13, 0, 0]] call _why, "too far", "G2 over 12 m"] call BCT_assertEqual;
bcombat_allow_driven_movement = false;
[[_u, _clear] call _why, "disabled", "G2 the setting off"] call BCT_assertEqual;
bcombat_allow_driven_movement = true;
{
	_u disableAI _x;
	[[_u, _clear] call _why, "cannot reposition", format ["G2 a mission %1 lock", _x]] call BCT_assertEqual;
	_u enableAI _x;
} forEach ["PATH", "MOVE"];
_u disableAI "ANIM";
[[_u, _clear] call _why, "animation locked", "G2 a mission ANIM lock"] call BCT_assertEqual;
_u enableAI "ANIM";

// The mission's stance order picks the gait; prone is not a hop.
_u setVariable ["bcombat_stance", nil];
_u setUnitPos "DOWN";
[[_u, _clear] call _why, "mission stance", "G2 a mission DOWN stance"] call BCT_assertEqual;
_u setUnitPos "UP";
private _upPlan = [_u, _clear] call bcombat_fnc_hop_probe;
[[_upPlan get "why", _upPlan get "stance", _upPlan get "move"], ["", "Up", "AmovPercMrunSrasWrflDf"], "G2 a mission UP stance should run upright"] call BCT_assertEqual;
_u setUnitPos "MIDDLE";
[([_u, _clear] call bcombat_fnc_hop_probe) getOrDefault ["stance", ""], "Middle", "G2 a mission MIDDLE stance should crouch"] call BCT_assertEqual;
_u setUnitPos "AUTO";

// A mission speed cap below the run's speed stays the mission's.
_u forceSpeed 2;
[[_u, _clear] call _why, "speed cap", "G2 forceSpeed 2"] call BCT_assertEqual;
_u forceSpeed 5;
[[_u, _clear] call _why, "", "G2 forceSpeed 5 is above the crouched run"] call BCT_assertEqual;
_u setDir 0;
_u forceSpeed 3;
private _capped = [_u, _clear] call bcombat_fnc_hop_probe;
[(_capped get "why") == "" && { (_capped get "speed") <= 3 }, "G2 a lateral run may not exceed the mission cap"] call BCT_assertTrue;
_u forceSpeed -1;
private _launch = [_u, _base vectorAdd [18, 0, 0]] call bcombat_fnc_hop_launch_probe;
[_launch getOrDefault ["legMoves", []], ["AmovPknlMrunSrasWrflDf"], format ["G2 a launch should face the following walk (why=%1)", _launch getOrDefault ["why", ""]]] call BCT_assertEqual;

// allowDamage false blocks a scripted hit point too.
_u allowDamage true;
_u setHitPointDamage ["HitLegs", 0.6];
[[_u, _clear] call _why, "wounded", format ["G2 wounded legs (%1)", _u getHitPointDamage "HitLegs"]] call BCT_assertEqual;
_u setHitPointDamage ["HitLegs", 0];
_u allowDamage false;

// A mission's forceWalk: Arma walks him, whatever his stance, and so does bCombat.
_u forceWalk true;
[[_u, _clear] call _why, "forced walk", "G2 a mission's order to walk"] call BCT_assertEqual;
_u forceWalk false;
[[_u, _clear] call _why, "", "G2 the order to walk is lifted"] call BCT_assertEqual;

// An action owns the body.
_u switchMove "AinvPknlMstpSlayWrflDnon_medic";
[[_u, _clear] call _why, "busy animation", format ["G2 an action animation (state=%1)", animationState _u]] call BCT_assertEqual;
_u switchMove "AmovPercMstpSrasWrflDnon";

// A skeleton without the run animation never hops (an unknown state does nothing, probe December 2026).
private _missing = ["BCT_NoSuchRun", "BCT_NoSuchStop", 2.93, 0.63];
bcombat_hop_gaits = createHashMapFromArray [["crouch", ["Middle", [_missing, _missing], [0.3]]]];
[[_u, _clear] call _why, "no animation", "G2 a missing animation"] call BCT_assertEqual;
// Directional variants are optional. Keep a usable forward stride on this skeleton.
private _forward = ["AmovPknlMrunSrasWrflDf", "AmovPknlMstpSrasWrflDnon", 2.93, 0.63, [[45, "BCT_NoSuchDiagonal"]]];
bcombat_hop_gaits = createHashMapFromArray [["crouch", ["Middle", [_forward, _missing], [0.3, 0.8, 1.3]]]];
_u setDir 45;
private _forwardOnly = [_u, _clear] call bcombat_fnc_hop_probe;
[_forwardOnly get "legMoves", ["AmovPknlMrunSrasWrflDf"], "G2 a missing diagonal should leave the forward run available"] call BCT_assertEqual;
bcombat_hop_gaits = _savedGaits;

// Geometry the prototype missed: a 0.3 m pole 0.21 m off the line passed between its three lanes, and an
// animation runs straight through it.
private _pole = createVehicle ["Land_PowerPoleWooden_L_F", _base vectorAdd [2.5, 0.21, 0], [], 0, "CAN_COLLIDE"];
_cleanup pushBack _pole;
[([_u, _clear, "", -1, false] call bcombat_fnc_hop_probe) get "why", "obstacle", "G2 a thin pole beside the line"] call BCT_assertEqual;
// With corners allowed, the hop rounds the pole on two legs.
private _polePlan = [_u, _clear] call bcombat_fnc_hop_probe;
[[_polePlan get "why", count (_polePlan getOrDefault ["path", []])], ["", 2], "G2 a corner hop should round the pole"] call BCT_assertEqual;
deleteVehicle _pole;
[{ isNull _pole }, 2, 0.05] call BCT_waitUntil;
// A tall house overlapping the line still fails hop_boxes_clear (modelToWorldWorld vertical bounds + wider search).
private _bigHouse = createVehicle ["Land_i_House_Small_01_V1_F", _base vectorAdd [2.5, 4.0, 0], [], 0, "CAN_COLLIDE"];
_cleanup pushBack _bigHouse;
[[_u, getPosASL _u, AGLToASL _clear] call bcombat_fnc_hop_boxes_clear, "G2 a tall house crossing the line should fail hop_boxes_clear"] call BCT_assertFalse;
deleteVehicle _bigHouse;
[{ isNull _bigHouse }, 2, 0.05] call BCT_waitUntil;
[[_u, _clear] call _why, "", "G2 the line should be clear again without the pole or building"] call BCT_assertEqual;
private _mate = (group _u) createUnit ["B_Soldier_F", _clear vectorAdd [0.3, 0.2, 0], [], 0, "CAN_COLLIDE"];
_cleanup pushBack _mate;
_mate disableAI "MOVE";
_mate disableAI "PATH";
[{ _mate distance2D _clear < 0.8 }, 2, 0.05] call BCT_waitUntil;
[[_u, _clear] call _why, "destination occupied", format ["G2 a squadmate on the spot (%1 m)", (_mate distance2D _clear) toFixed 2]] call BCT_assertEqual;
_mate setPosASL AGLToASL (_base vectorAdd [2.5, 0.3, 0]);
[[_u, _clear] call _why, "man in the way", "G2 a squadmate beside the line"] call BCT_assertEqual;
_mate setUnitPos "DOWN";
[{ stance _mate == "PRONE" }, 4, 0.05] call BCT_waitUntil;
[[_u, _clear] call _why, "man in the way", format ["G2 a prone squadmate on the line (%1)", stance _mate]] call BCT_assertEqual;
deleteVehicle _mate;
[{ isNull _mate }, 2, 0.05] call BCT_waitUntil;

// Weapons: the pistol has its own run; no weapon, no hop.
_u removeWeapon (primaryWeapon _u);
if (handgunWeapon _u == "") then {
	_u addWeapon "hgun_P07_F";
	_u addMagazine "16Rnd_9x21_Mag";
};
_u selectWeapon (handgunWeapon _u);
[{ currentWeapon _u == handgunWeapon _u }, 3, 0.05] call BCT_waitUntil;
[{ (toLowerANSI (animationState _u)) select [0, 4] in ["amov", "aidl"] }, 3, 0.05] call BCT_waitUntil;
private _pistolPlan = [_u, _clear] call bcombat_fnc_hop_probe;
[[_pistolPlan get "why", _pistolPlan get "move"], ["", "AmovPknlMrunSrasWpstDf"], format ["G2 a pistol should take the pistol run (state=%1 pos=%2 near=%3)", animationState _u, getPosATL _u, (nearestObjects [_u, [], 6]) apply { typeOf _x }]] call BCT_assertEqual;
_u forceSpeed 3;
[[_u, _clear] call _why, "speed cap", "G2 a crouched pistol run is faster than 3 m/s"] call BCT_assertEqual;
_u forceSpeed -1;
removeAllWeapons _u;
[{ currentWeapon _u == "" }, 2, 0.05] call BCT_waitUntil;
[[_u, _clear] call _why, "weapon", "G2 unarmed"] call BCT_assertEqual;

// ============================================================================
// G3: a stale plan is probed again before it starts
// ============================================================================
private _g3Base = [4700, 5600, 0];
private _u3 = [west, _g3Base] call BCT_spawnUnit;
_cleanup pushBack _u3;
_u3 allowDamage false;
(group _u3) setBehaviour "AWARE";
(group _u3) setCombatMode "BLUE";
[[_u3, 8] call BCT_waitUnitInit, "G3 unit init"] call BCT_assertTrue;
private _g3Dest = _g3Base vectorAdd [6, 0, 0];
private _g3Plan = [_u3, _g3Dest] call bcombat_fnc_hop_probe;
[_g3Plan get "why", "", "G3 the path should be clear when probed"] call BCT_assertEqual;
// Nothing may turn or claim the soldier between a successful probe and a newly locked first stride.
isNil {
	private _dir = getDir _u3;
	_u3 disableAI "ANIM";
	[([_u3, _g3Plan] call bcombat_fnc_hop_start) get "result", "animation locked", "G3 late animation lock"] call BCT_assertEqual;
	_u3 enableAI "ANIM";
	_u3 disableAI "PATH";
	[([_u3, _g3Plan] call bcombat_fnc_hop_start) get "result", "cannot reposition", "G3 late path lock"] call BCT_assertEqual;
	_u3 enableAI "PATH";
	_u3 forceSpeed 1;
	[([_u3, _g3Plan] call bcombat_fnc_hop_start) get "result", "speed cap", "G3 late speed cap"] call BCT_assertEqual;
	_u3 forceSpeed -1;
	_u3 setUnitPos "UP";
	[([_u3, _g3Plan] call bcombat_fnc_hop_start) get "result", "mission stance", "G3 late stance change"] call BCT_assertEqual;
	_u3 setUnitPos "AUTO";
	bcombat_allow_driven_movement = false;
	[([_u3, _g3Plan] call bcombat_fnc_hop_start) get "result", "disabled", "G3 late opt-out"] call BCT_assertEqual;
	bcombat_allow_driven_movement = true;
	[getDir _u3, _dir, "G3 no turn on a refused plan"] call BCT_assertEqual;
};
// 8 m across the line, too long to round on a corner.
private _g3Wall = createVehicle ["Land_Stone_8m_F", _g3Base vectorAdd [3, 0, 0], [], 0, "CAN_COLLIDE"];
_g3Wall setDir 90;
_cleanup pushBack _g3Wall;
sleep 0.6;
private _g3Hop = [_u3, _g3Plan] call bcombat_fnc_hop_start;
[_g3Hop get "result", "obstacle", "G3 a plan probed before a wall went up should not start"] call BCT_assertEqual;
[!([_u3] call bcombat_fnc_hop_active) && { _u3 checkAIFeature "MOVE" } && { _u3 checkAIFeature "PATH" } && { getForcedSpeed _u3 == -1 } && { isNil { _u3 getVariable "bcombat_hop_ai_state" } }, "G3 a hop that did not start must leave no trace"] call BCT_assertTrue;

// ============================================================================
// G4: every way out of a running hop inside a cover move gives the soldier back
// ============================================================================
private _cases = [
	["disable", { bcombat_enable = false; }, { bcombat_enable = true; }],
	["unconscious", { params ["_v"]; _v setUnconscious true; }, { params ["_v"]; _v setUnconscious false; [{ lifeState _v != "INCAPACITATED" }, 3, 0.05] call BCT_waitUntil; }],
	["captive", { params ["_v"]; _v setCaptive true; }, { params ["_v"]; _v setCaptive false; }],
	["dead", { params ["_v"]; _v setDamage 1; }, {}],
	["wounded", { params ["_v"]; _v allowDamage true; _v setHitPointDamage ["HitLegs", 0.7]; }, {}],
	["forced walk", { params ["_v"]; _v forceWalk true; }, { params ["_v"]; _v forceWalk false; }]
];
private _subjects = [];
{
	private _p = [4800 + _forEachIndex * 60, 5600, 0];
	private _s = [west, _p] call BCT_spawnUnit;
	_s allowDamage false;
	_s allowFleeing 0;
	_s setDir 90;
	(group _s) setBehaviour "AWARE";
	(group _s) setCombatMode "BLUE";
	_cleanup pushBack _s;
	_subjects pushBack [_s, _p vectorAdd [7, 0, 0]];
} forEach _cases;
{ [[_x select 0, 8] call BCT_waitUnitInit, format ["G4 %1 unit init", (_cases select _forEachIndex) select 0]] call BCT_assertTrue; } forEach _subjects;

// Disabling bCombat reaches every soldier, so that case runs on its own after the others.
{
	private _i = _x;
	(_cases select _i) params ["_label", "_exitCode", "_restoreCode"];
	(_subjects select _i) params ["_s", "_dest"];
	_s setVariable ["bcombat_owner_log", []];
	private _started = [_s, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_dest, objNull, 2], objNull, "incoming fire"]] call bcombat_fnc_task_set;
	[_started, format ["G4 %1: the cover move should start", _label]] call BCT_assertTrue;
	private _running = [{
		[_s] call bcombat_fnc_hop_active && { vectorMagnitude (velocity _s) > 1 }
	}, 4, 0.03] call BCT_waitUntil;
	[_running, format ["G4 %1: the move should run as a hop (log=%2)", _label, _s getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;
	if (_running) then {
		[!(_s checkAIFeature "MOVE") && { _s checkAIFeature "PATH" } && { getForcedSpeed _s == 20 }, format ["G4 %1: a running hop holds MOVE off at speed 20 and leaves PATH to the mission", _label]] call BCT_assertTrue;
		private _hop = _s getVariable "bcombat_hop";
		[_s] call _exitCode;
		private _ended = [{ (_hop get "result") != "" }, 2, 0.03] call BCT_waitUntil;
		[_ended, format ["G4 %1: the hop should end", _label]] call BCT_assertTrue;
		// The cover task's own guard (every 0.05 s) may see it before the hop's next check, and leaving bCombat's
		// scope may reach the hop through the maintenance loop's release first.
		private _expect = [
			["not eligible", "cannot reposition", "cover ended"], ["not eligible", "cannot reposition"],
			["not eligible", "cannot reposition"], ["dead", "cannot reposition"], ["wounded"], ["forced walk"]
		] select _i;
		[(_hop get "result") in _expect, format ["G4 %1: the hop's result should be one of %2 (was %3)", _label, _expect, _hop get "result"]] call BCT_assertTrue;
		[isNil { _s getVariable "bcombat_hop" } && { isNil { _s getVariable "bcombat_hop_ai_state" } }, format ["G4 %1: the hop must leave no state behind", _label]] call BCT_assertTrue;
		if (_label == "unconscious") then {
			[[_s] call bcombat_fnc_hop_may_brake, "G4 unconscious: no stop animation over the medical one"] call BCT_assertFalse;
		};
		if (_label in ["wounded", "forced walk"]) then {
			// The engine takes the limp or the walk on from where the hop stopped.
			private _fallback = [{ (([_s] call BCT_ownerEntries) findIf { (_x select 4) == "doMove" && { format ["after hop (%1)", _label] in (_x select 5) } }) >= 0 }, 2, 0.05] call BCT_waitUntil;
			[_fallback, format ["G4 %1: the move should go on as a doMove (log=%2)", _label, _s getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;
			if (_label == "forced walk") then {
				private _fastest = 0;
				for "_i" from 1 to 20 do { sleep 0.05; if (_i > 8) then { _fastest = _fastest max vectorMagnitude (velocity _s); }; };
				[_fastest < 3, format ["G4 forced walk: he walks on (%1 m/s)", _fastest toFixed 1]] call BCT_assertTrue;
			};
			[_s] call bcombat_fnc_task_clear;
		};
		[[{ !([_s] call bcombat_fnc_has_task) }, 4, 0.05] call BCT_waitUntil, format ["G4 %1: the cover task should end", _label]] call BCT_assertTrue;
		[_s] call _restoreCode;
		sleep 0.2;
		if (alive _s) then {
			[_s checkAIFeature "MOVE" && { _s checkAIFeature "PATH" } && { _s checkAIFeature "TARGET" } && { _s checkAIFeature "AUTOTARGET" }, format ["G4 %1: MOVE, PATH, TARGET and AUTOTARGET must be back", _label]] call BCT_assertTrue;
			[getForcedSpeed _s, -1, format ["G4 %1: the speed must be back to -1", _label]] call BCT_assertEqual;
			// Their doMove was preempted above, which stops them on purpose.
			if !(_label in ["wounded", "forced walk"]) then {
				[currentCommand _s != "STOP", format ["G4 %1: no stranded STOP (cmd=%2)", _label, currentCommand _s]] call BCT_assertTrue;
			};
			[_s getVariable ["bcombat_stance", ""], "", format ["G4 %1: the hop's stance must be released", _label]] call BCT_assertEqual;
		};
	};
} forEach [1, 2, 3, 4, 5, 0];

// ============================================================================
// G5: where a hop stops
// ============================================================================
{
	_x params ["_label", "_arrive", "_minEnd", "_maxEnd"];
	private _p = [5150 + _forEachIndex * 60, 5600, 0];
	private _s = [west, _p] call BCT_spawnUnit;
	_s allowDamage false;
	_s setDir 90;
	(group _s) setBehaviour "AWARE";
	(group _s) setCombatMode "BLUE";
	_cleanup pushBack _s;
	[[_s, 8] call BCT_waitUnitInit, format ["G5 %1: unit init", _label]] call BCT_assertTrue;
	private _dest = _p vectorAdd [7, 0, 0];
	private _arriveHook = if (_arrive isEqualTo {}) then { [] } else { [_arrive, [_dest]] };
	private _hop = [_s, [_s, _dest] call bcombat_fnc_hop_probe, _arriveHook] call bcombat_fnc_hop_start;
	[_hop get "result", "", format ["G5 %1: the hop should start", _label]] call BCT_assertEqual;
	private _ended = [{ (_hop get "result") != "" }, 8, 0.03] call BCT_waitUntil;
	[_ended && { (_hop get "result") == "arrived" }, format ["G5 %1: the hop should arrive (result=%2)", _label, _hop get "result"]] call BCT_assertTrue;
	[{ vectorMagnitude (velocity _s) < 0.2 }, 3, 0.05] call BCT_waitUntil;
	private _end = _s distance2D _dest;
	diag_log format ["[BCOMBAT_TEST] INFO test_c3_hop_guards: G5 %1 braked %2 m from the spot, came to rest %3 m from it", _label, ((_hop getOrDefault ["endPos", [0, 0, 0]]) distance2D (AGLToASL _dest)) toFixed 2, _end toFixed 2];
	[_end >= _minEnd && { _end <= _maxEnd }, format ["G5 %1: should come to rest %2-%3 m from the spot (%4 m)", _label, _minEnd, _maxEnd, _end toFixed 2]] call BCT_assertTrue;
	[_s checkAIFeature "MOVE" && { _s checkAIFeature "PATH" } && { getForcedSpeed _s == -1 }, format ["G5 %1: MOVE, PATH and speed must be back", _label]] call BCT_assertTrue;
} forEach [
	["spot", {}, 0, 0.8],
	// Ends at the first check within 4 m of the spot (checks are 0.08 s apart), then slides on about 0.6-1.5 m.
	["arrival test", { params ["_u", "_d"]; (_u distance2D _d) <= 4 }, 2.0, 4.0]
];

// ============================================================================
// G6: snap ownMoveDest ignores our own doMove planning, still catches a different order
// ============================================================================
private _g6Base = [5300, 5600, 0];
private _u6a = [west, _g6Base] call BCT_spawnUnit;
private _u6b = [west, _g6Base vectorAdd [0, 40, 0]] call BCT_spawnUnit;
_cleanup append [_u6a, _u6b];
{
	_x allowDamage false;
	_x setDir 90;
	(group _x) setBehaviour "AWARE";
	(group _x) setCombatMode "BLUE";
	[[_x, 8] call BCT_waitUnitInit, "G6 unit init"] call BCT_assertTrue;
} forEach [_u6a, _u6b];

private _g6DestA = _g6Base vectorAdd [6, 0, 0];
private _g6PlanA = [_u6a, _g6DestA] call bcombat_fnc_hop_probe;
// Issue our own doMove to _g6DestA right before starting with _ownMoveDest = _g6DestA (as snap does).
_u6a doMove _g6DestA;
private _g6HopA = [_u6a, _g6PlanA, [], _g6DestA] call bcombat_fnc_hop_start;
[_g6HopA get "result", "", "G6a snap hop with ownMoveDest should start"] call BCT_assertEqual;
private _g6EndedA = [{ (_g6HopA get "result") != "" }, 8, 0.05] call BCT_waitUntil;
[_g6EndedA && { (_g6HopA get "result") == "arrived" }, format ["G6a own doMove planning must not falsely trip 'order' (result=%1)", _g6HopA get "result"]] call BCT_assertTrue;

private _g6DestB = (_g6Base vectorAdd [0, 40, 0]) vectorAdd [6, 0, 0];
private _g6PlanB = [_u6b, _g6DestB] call bcombat_fnc_hop_probe;
_u6b doMove _g6DestB;
private _g6HopB = [_u6b, _g6PlanB, [], _g6DestB] call bcombat_fnc_hop_start;
[_g6HopB get "result", "", "G6b snap hop should start"] call BCT_assertEqual;
[{ vectorMagnitude (velocity _u6b) > 1 || { (_g6HopB get "result") != "" } }, 4, 0.03] call BCT_waitUntil;
// External order to a different destination must still end the hop as "order".
_u6b doMove ((_g6Base vectorAdd [0, 40, 0]) vectorAdd [0, 25, 0]);
private _g6EndedB = [{ (_g6HopB get "result") != "" }, 3, 0.03] call BCT_waitUntil;
[_g6EndedB && { (_g6HopB get "result") == "order" }, format ["G6b a different doMove must still end the snap as 'order' (result=%1)", _g6HopB get "result"]] call BCT_assertTrue;

// ============================================================================
// G7: crouched hop arriving under active suppression holds crouch without dropping prone
// ============================================================================
private _g7Base = [5450, 5600, 0];
private _w7 = createVehicle ["Land_Stone_8m_F", _g7Base, [], 0, "CAN_COLLIDE"];
_w7 setDir 0;
private _u7 = [west, _g7Base vectorAdd [6, -1.2, 0]] call BCT_spawnUnit;
private _e7 = [east, _g7Base vectorAdd [0, 19, 0]] call BCT_spawnUnit;
_cleanup append [_w7, _u7, _e7];
{
	_x allowDamage false;
	_x allowFleeing 0;
	(group _x) setBehaviour "COMBAT";
	(group _x) setCombatMode "BLUE";
} forEach [_u7, _e7];
removeAllWeapons _e7;
_e7 disableAI "ALL";
[[_u7, 8] call BCT_waitUnitInit, "G7 subject init"] call BCT_assertTrue;
[[_e7, 8] call BCT_waitUnitInit, "G7 shooter init"] call BCT_assertTrue;
_u7 reveal [_e7, 4];
private _savedAllowCover7 = bcombat_allow_cover;
bcombat_allow_cover = true;
// Trigger a close pass (activates suppression + queues cover hop behind _w7).
[_u7, _e7, getPosATL _u7, 0.6] call bcombat_fnc_bullet_incoming;
private _g7Arrived = [{ !([_u7] call bcombat_fnc_has_task) && { (_u7 distance2D (_g7Base vectorAdd [6, -1.2, 0])) > 1.5 } }, 8, 0.05] call BCT_waitUntil;
[_g7Arrived, format ["G7 suppressed soldier should hop into cover (log=%1)", _u7 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;
if (_g7Arrived) then {
	[_u7 getVariable ["bcombat_stance", ""], "Middle", "G7 arrival under active suppression should keep Middle stance"] call BCT_assertEqual;
	private _droppedProne = false;
	private _watchEnd = time + 2.5;
	while { time < _watchEnd } do {
		if (stance _u7 == "PRONE") exitWith { _droppedProne = true; };
		sleep 0.1;
	};
	[_droppedProne, "G7 soldier arriving crouched under active suppression must not drop transiently prone"] call BCT_assertFalse;
};
bcombat_allow_cover = _savedAllowCover7;

// ============================================================================
// G8/G9/G10: post-hop teleport settle, ATTACK non-abort/no-teleport, directional stall
// ============================================================================
private _g8Base = [5550, 5600, 0];
private _u8 = [west, _g8Base] call BCT_spawnUnit;
private _g10Base = [5750, 5600, 0];
private _u10 = [west, _g10Base] call BCT_spawnUnit;
_cleanup append [_u8, _u10];

{
	_x allowDamage false;
	_x allowFleeing 0;
	_x setDir 90;
} forEach [_u8, _u10];
(group _u8) setBehaviour "AWARE";
(group _u8) setCombatMode "BLUE";
(group _u10) setBehaviour "AWARE";
(group _u10) setCombatMode "BLUE";

{ [[_x, 8] call BCT_waitUnitInit, format ["G8 and G10 unit %1 init", _forEachIndex]] call BCT_assertTrue; } forEach [_u8, _u10];

// G8: standalone angled hop over an active doMove sprint must not teleport back onto the stale spline.
private _g8MoveDest = _g8Base vectorAdd [25, 5, 0];
_u8 doMove _g8MoveDest;
// He turns onto his way as he sets off, and overshoots. The hop is laid 25 degrees off the way he runs, so wait until he runs
// where he faces: at a sharper angle the mod leaves the turn to the engine, which is not the case here.
private _g8Course = { [0, 0, 0] getDir velocity _u8 };
private _g8Running = [{
	vectorMagnitude (velocity _u8) > 1.5 && { cos ((call _g8Course) - getDir _u8) > 0.985 }
}, 6, 0.05] call BCT_waitUntil;
[_g8Running, "G8 soldier should be sprinting on doMove before snap hop"] call BCT_assertTrue;
if (_g8Running) then {
	private _g8HopDest = (getPosATL _u8) getPos [7.2, (call _g8Course) + 25];
	private _g8Plan = [_u8, _g8HopDest] call bcombat_fnc_hop_probe;
	// Speed and headings decide hop_can_join, so show them with a refusal.
	[_g8Plan get "why", "", format ["G8 angled hop plan should pass (plan=%1 speed=%2 dir=%3 motion=%4 bearing=%5 anim=%6)", _g8Plan,
		(vectorMagnitude velocity _u8) toFixed 2, (getDir _u8) toFixed 0, (call _g8Course) toFixed 0,
		(_u8 getDir _g8HopDest) toFixed 0, animationState _u8]] call BCT_assertEqual;
	BCT_g8MaxStep = 0;
	BCT_g8Prev = getPosASL _u8;
	private _g8Pfh = [{
		params ["_u"];
		private _p = getPosASL _u;
		private _s = _p distance2D BCT_g8Prev;
		if (_s > BCT_g8MaxStep) then { BCT_g8MaxStep = _s; };
		BCT_g8Prev = _p;
	}, 0, _u8] call CBA_fnc_addPerFrameHandler;
	private _g8Hop = [_u8, _g8Plan, [], _g8MoveDest] call bcombat_fnc_hop_start;
	[_g8Hop get "result", "", "G8 standalone hop over doMove should start"] call BCT_assertEqual;
	private _g8Done = [{ (_g8Hop get "result") != "" }, 8, 0.05] call BCT_waitUntil;
	sleep 1.5;
	[_g8Pfh] call CBA_fnc_removePerFrameHandler;
	diag_log format ["[BCOMBAT_TEST] INFO test_c3_hop_guards: G8 res=%1 maxStep=%2 m dist=%3 m", _g8Hop get "result", BCT_g8MaxStep toFixed 2, (_u8 distance2D _g8HopDest) toFixed 2];
	[_g8Done && { (_g8Hop get "result") == "arrived" }, format ["G8 angled hop over doMove should arrive (result=%1)", _g8Hop get "result"]] call BCT_assertTrue;
	[BCT_g8MaxStep <= 1.15, format ["G8 post-hop restore over active doMove must not teleport (maxStep=%1 m)", BCT_g8MaxStep toFixed 2]] call BCT_assertTrue;
	[_u8 checkAIFeature "MOVE" && { _u8 checkAIFeature "PATH" } && { _u8 checkAIFeature "TARGET" } && { _u8 checkAIFeature "AUTOTARGET" } && { getForcedSpeed _u8 == -1 }, "G8 MOVE, PATH, TARGET, AUTOTARGET and speed must be back"] call BCT_assertTrue;
	BCT_g8MaxStep = nil;
	BCT_g8Prev = nil;
};

// G9: engine ATTACK in COMBAT/RED must neither abort a cover hop nor teleport on arrival.
// Arma decides whether the leader gives an ATTACK, and about one squad in fifty never gets it. Such a squad proves nothing, so
// up to three fresh ones are tried, each on its own ground.
private _g9Base = [];
private _g9Grp = grpNull;
private _ldr9 = objNull;
private _sub9 = objNull;
private _g9GotAttack = false;
for "_try" from 0 to 2 do {
	if (_g9GotAttack) exitWith {};
	_g9Base = [5650, 5600 - 250 * _try, 0];
	_g9Grp = createGroup [west, true];
	_ldr9 = _g9Grp createUnit ["B_Soldier_F", _g9Base, [], 0, "NONE"];
	_sub9 = _g9Grp createUnit ["B_Soldier_F", _g9Base vectorAdd [0, 4, 0], [], 0, "NONE"];
	_cleanup append [_ldr9, _sub9];
	{ _x allowDamage false; _x allowFleeing 0; _x setDir 90; } forEach [_ldr9, _sub9];
	_g9Grp setBehaviour "COMBAT";
	_g9Grp setCombatMode "RED";
	_g9Grp enableAttack true;
	_ldr9 disableAI "PATH";
	{ [[_x, 8] call BCT_waitUnitInit, "G9 soldier init"] call BCT_assertTrue; } forEach [_ldr9, _sub9];
	// Spawn _e9 fresh (never captive, rifle kept with empty mags) so _ldr9 recognizes real east threat immediately.
	private _e9 = [east, _g9Base vectorAdd [75, 4, 0]] call BCT_spawnUnit;
	_cleanup pushBack _e9;
	_e9 allowDamage false;
	_e9 allowFleeing 0;
	removeAllMagazines _e9;
	_e9 disableAI "ALL";
	_g9Grp reveal [_e9, 4];
	_sub9 commandTarget _e9;
	// Wait through a possible first bound. A sharp turn mid-bound deliberately stays with
	// the engine, whereas this case needs a real hop over the active attack path.
	private _asked = time;
	_g9GotAttack = [{
		[_sub9] call bcombat_fnc_in_engine_attack && { vectorMagnitude velocity _sub9 < 1.2 }
	}, 18, 0.05] call BCT_waitUntil;
	diag_log format ["[BCOMBAT_TEST] INFO test_c3_hop_guards: G9 squad %1 ATTACK=%2 after %3 s", _try + 1, _g9GotAttack, (time - _asked) toFixed 1];
};
private _g9StartCmd = currentCommand _sub9;
[_g9GotAttack, format ["G9 squad leader should assign ATTACK before cover hop (cmd=%1)", _g9StartCmd]] call BCT_assertTrue;
private _g9Dest = (getPosATL _sub9) vectorAdd [8, 0, 0];
// The same for a run that began with a doMove of its own (behind a leader who runs to cover).
private _g9Ordered = createHashMapFromArray [["ordered", [_g9Dest, true]], ["start", time - 1], ["startFrame", diag_frameNo - 30]];
private _g9Asked = [];
isNil { _g9Asked = [currentCommand _sub9, [_sub9, _g9Ordered] call bcombat_fnc_hop_order_replaced]; };
[(_g9Asked select 0) in bcombat_engine_attack_commands, format ["G9 he is under ATTACK when the run is asked (%1)", _g9Asked]] call BCT_assertTrue;
[_g9Asked select 1, "G9 an ATTACK is no order against a run with its own move"] call BCT_assertFalse;
// Such a run whose plan does not show. While it has not shown yet it may still be coming, at a low frame rate for longer than
// half a second. Seen once and gone, somebody took it away. The soldier here has neither command nor plan.
isNil {
	_g9Asked = [currentCommand _u10] + ([[false, 1, 5], [false, 0.1, 30], [false, 1, 30], [true, 0.1, 5]] apply {
		_x params ["_seen", "_age", "_frames"];
		[_u10, createHashMapFromArray [["ordered", [_g9Dest, _seen]], ["start", time - _age], ["startFrame", diag_frameNo - _frames]]] call bcombat_fnc_hop_order_replaced
	});
};
[_g9Asked, ["", false, false, true, true], "G9 a plan that does not show: 1 s and 5 frames, 0.1 s and 30, 1 s and 30, seen before"] call BCT_assertEqual;
_sub9 setVariable ["bcombat_owner_log", []];
_sub9 setVariable ["bcombat_move_to_cover_checktime", time + 60];
BCT_g9MaxStep = 0;
BCT_g9Prev = getPosASL _sub9;
private _g9Pfh = [{
	params ["_u"];
	private _p = getPosASL _u;
	private _s = _p distance2D BCT_g9Prev;
	if (_s > BCT_g9MaxStep) then { BCT_g9MaxStep = _s; };
	BCT_g9Prev = _p;
}, 0, _sub9] call CBA_fnc_addPerFrameHandler;
private _g9Started = [_sub9, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_g9Dest, objNull, 2, createHashMap], objNull, "incoming fire"]] call bcombat_fnc_task_set;
[_g9Started, "G9 cover task under ATTACK should start"] call BCT_assertTrue;
// Wait for the cover task itself to finish (in COMBAT/RED, task_fire may immediately follow cover arrival).
private _g9Done = [{
	!([_sub9] call bcombat_fnc_hop_active)
		&& { !([_sub9] call bcombat_fnc_cover_moving) }
		&& { ((_sub9 getVariable ["bcombat_task", []]) param [1, ""]) != "bcombat_fnc_task_move_to_cover" }
}, 10, 0.05] call BCT_waitUntil;
sleep 1.5;
[_g9Pfh] call CBA_fnc_removePerFrameHandler;
private _g9Entries = [_sub9] call BCT_ownerEntries;
private _g9Hopped = (_g9Entries findIf { (_x select 4) == "direct hop" }) >= 0;
private _g9OrderAborted = (_g9Entries findIf { (_x select 5) == "order replaced" }) >= 0;
diag_log format ["[BCOMBAT_TEST] INFO test_c3_hop_guards: G9 startCmd=%1 endCmd=%2 hopped=%3 orderAborted=%4 maxStep=%5 m dist=%6 m", _g9StartCmd, currentCommand _sub9, _g9Hopped, _g9OrderAborted, BCT_g9MaxStep toFixed 2, (_sub9 distance2D _g9Dest) toFixed 2];
[_g9Done && { _g9Hopped } && { !_g9OrderAborted }, format ["G9 cover hop under engine ATTACK must arrive without 'order' abort (log=%1)", _sub9 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;
[BCT_g9MaxStep <= 1.15, format ["G9 arrival under ATTACK must not teleport back onto stale spline (maxStep=%1 m)", BCT_g9MaxStep toFixed 2]] call BCT_assertTrue;
// After arrival _sub9 may immediately engage _e9 with task_fire (which owns task_ai_state/AUTOTARGET/forceSpeed),
// so assert hop state + MOVE/PATH are always clean, and full task state when no follow-up task is active.
[
	isNil { _sub9 getVariable "bcombat_hop" }
		&& { isNil { _sub9 getVariable "bcombat_hop_ai_state" } }
		&& { _sub9 checkAIFeature "MOVE" }
		&& { _sub9 checkAIFeature "PATH" }
		&& { [_sub9] call bcombat_fnc_has_task || { isNil { _sub9 getVariable "bcombat_task_ai_state" } && { _sub9 checkAIFeature "TARGET" } && { _sub9 checkAIFeature "AUTOTARGET" } && { getForcedSpeed _sub9 == -1 } } },
	"G9 hop and cover task must cleanly restore AI state"
] call BCT_assertTrue;
BCT_g9MaxStep = nil;
BCT_g9Prev = nil;

// G10: stall detection requires closing toward the target (progDist), not sideways drift.
private _g10Origin = getPosASL _u10;
private _g10Target = _g10Origin vectorAdd [6, 0, 0];
private _g10Hop = createHashMapFromArray [
	["unit", _u10],
	["dest", _g10Target],
	["path", [_g10Target]],
	["boxes", []],
	["leg", 0],
	["dist", 6],
	["move", "AmovPknlMrunSrasWrflDf"],
	["moveL", "amovpknlmrunsraswrfldf"],
	["stop", "AmovPknlMstpSrasWrflDnon"],
	["weapon", currentWeapon _u10],
	["stance", "Middle"],
	["speed", 2.9],
	["slide", 0.6],
	["start", time - 2],
	["deadline", time + 10],
	["animAt", time - 2],
	["runAt", time - 1.8],
	["progDist", 6.0],
	["progT", time - (bcombat_hop_stall_time + 0.1)],
	["minDist", 6.0],
	["nextCheck", 0],
	["lastPlay", time],
	["preCmd", currentCommand _u10],
	["preDest", []],
	["ownMoveDest", []],
	["arrive", []]
];
// Sideways displacement of 1 m keeps distance >= 6 m: must report "stalled".
_u10 setPosASL (_g10Origin vectorAdd [0, 1.0, 0]);
private _g10SideRes = [_u10, _g10Hop, _u10 distance2D _g10Target, _g10Target, true] call bcombat_fnc_hop_check;
[_g10SideRes, "stalled", "G10 sideways drift without closing toward target must trigger 'stalled'"] call BCT_assertEqual;
// Closing by 0.5 m (>= 0.35 m threshold) resets progDist and progT: must not stall.
_u10 setPosASL (_g10Origin vectorAdd [0.5, 0, 0]);
_g10Hop set ["progT", time - (bcombat_hop_stall_time + 0.1)];
private _g10CloseRes = [_u10, _g10Hop, _u10 distance2D _g10Target, _g10Target, true] call bcombat_fnc_hop_check;
[_g10CloseRes, "", "G10 closing by 0.5 m toward target must clear stall timer"] call BCT_assertEqual;
[(_g10Hop get "progDist") <= 5.6, format ["G10 progDist should advance on closing (%1)", _g10Hop get "progDist"]] call BCT_assertTrue;

// G11: reproduce a fast-server tick. The feet are travelling east but the outgoing
// sprint has just turned the body back 4.6 degrees. No time has passed for a new turn.
isNil {
	private _blend = createHashMapFromArray [
		["animAt", time - 0.2], ["runAt", time - 0.2], ["moveOff", 0],
		["turnAt", time], ["turnDir", 90]
	];
	_u10 setDir 85.4;
	[_u10, _blend, _g10Target, _u10 distance2D _g10Target, true, time] call bcombat_fnc_hop_steer;
	[getDir _u10, 90, 0.01, "G11 keep the requested heading through a sprint transition"] call BCT_assertNear;
};

[_cleanup] call BCT_cleanup;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
bcombat_allow_driven_movement = _savedAllowHop;
bcombat_allowed_sides = _savedSides;
bcombat_enable = _savedEnable;
bcombat_hop_gaits = _savedGaits;
