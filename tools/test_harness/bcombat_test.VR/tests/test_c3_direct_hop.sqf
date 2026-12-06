// Regression tests for Roadmap C3 prototype (animation-driven short clear outdoor cover hops):
//   C3-1: Clear ~6 m outdoor hop under sustained close-range fire uses "direct hop", reaches hard
//         cover quickly, and cleanly restores MOVE/PATH/TARGET/AUTOTARGET and C3 variables.
//   C3-2: Solid wall blocking the hop path fails direct_hop_clear, falls back to "doMove" (never
//         "direct hop"), and never clips straight through the blocking wall.
//   C3-3: Distance bounds (< 1.5 m, > 8.0 m), unsupported weapons (unarmed), mission "DOWN" stance,
//         mission PATH/MOVE locks, and pistol crouch-run animation selection.
//   C3-4: Task preemption (task_clear mid-hop) removes AnimDone EH, plays stop anim, restores
//         MOVE/PATH/TARGET/AUTOTARGET, clears bcombat_c3_hop/ai_state, and stops movement.
//   C3-5: bcombat_allow_direct_hop = false disables direct hops cleanly.

private _savedDetail = bcombat_degradation_distance;
private _savedAllowCover = bcombat_allow_cover;
private _savedAllowSmoke = bcombat_allow_smoke_grenades;
private _savedAllowHop = bcombat_allow_direct_hop;
private _savedSides = +bcombat_allowed_sides;
private _savedFallback = bcombat_fnc_danger_fallback_may_stop;

bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_cover = true;
bcombat_allow_smoke_grenades = false;
bcombat_allow_direct_hop = true;
bcombat_allowed_sides = [west];
bcombat_fnc_danger_fallback_may_stop = { false };

private _cleanup = [];

// ============================================================================
// C3-1: Clear ~6 m hop under sustained aimed fire reaches hard cover via "direct hop"
// ============================================================================
private _c1Base = [4600, 5400, 0];
private _u1 = [west, _c1Base] call BCT_spawnUnit;
private _w1 = createVehicle ["Land_Stone_8m_F", _c1Base vectorAdd [6.0, 1.5, 0], [], 0, "CAN_COLLIDE"];
_w1 setDir 0;
private _e1a = [east, _c1Base vectorAdd [-1.5, 16, 0]] call BCT_spawnUnit;
private _e1b = [east, _c1Base vectorAdd [1.5, 16, 0]] call BCT_spawnUnit;
_cleanup append [_u1, _w1, _e1a, _e1b];

_u1 allowDamage false;
_u1 allowFleeing 0;
_u1 setDir 0;
(group _u1) setBehaviour "AWARE";
(group _u1) setCombatMode "YELLOW";

{
	_x allowDamage false;
	_x setCaptive true;
	_x disableAI "MOVE";
	_x disableAI "PATH";
	_x disableAI "TARGET";
	_x disableAI "AUTOTARGET";
	_x setUnitPos "UP";
	_x setSkill ["aimingAccuracy", 0.99];
	_x setSkill ["aimingShake", 0.99];
	(group _x) setBehaviour "COMBAT";
	(group _x) setCombatMode "BLUE";
	private _aimPos = _c1Base vectorAdd [[-0.4, 0.4] select _forEachIndex, -5, 1.15];
	_x setDir (_x getDir _aimPos);
	_x doWatch _aimPos;
} forEach [_e1a, _e1b];

[[_u1, 8] call BCT_waitUnitInit, "C3-1 subject unit init"] call BCT_assertTrue;
sleep 2.0;
{ _x setCaptive false; } forEach [_e1a, _e1b];
_u1 reveal [_e1a, 4];

// Start direct hop straight to behind _w1 (~6.2 m clear line).
private _c1Dest = _c1Base vectorAdd [6.0, -0.5, 0];
[[_u1, _c1Dest] call bcombat_fnc_direct_hop_clear, "C3-1 clear 6 m hop should pass direct_hop_clear"] call BCT_assertTrue;

// Fire continuously past _u1 so Layer-1/2 would fight doMove while _u1 runs to cover.
BCT_c3Shooters = [[_e1a, time + 5.5, -1], [_e1b, time + 5.5, -1]];
private _firePfh = [{
	private _any = false;
	{
		_x params ["_s", "_endF", "_last"];
		if (!isNull _s && { alive _s } && { time < _endF }) then {
			_any = true;
			if (time - _last >= 0.08) then {
				_x set [2, time];
				private _w = currentWeapon _s;
				if (_w != "") then {
					_s setWeaponReloadingTime [_s, currentMuzzle _s, 0];
					_s forceWeaponFire [_w, (getArray (configFile >> "CfgWeapons" >> _w >> "modes")) select 0];
				};
			};
		};
	} forEach BCT_c3Shooters;
	if (!_any) then { [_this select 1] call CBA_fnc_removePerFrameHandler; };
}, 0] call CBA_fnc_addPerFrameHandler;

_u1 setVariable ["bcombat_owner_log", []];
private _c1Cover = [_c1Dest, _w1, 2, createHashMapFromArray [["class", "hard"], ["height", "full"], ["threatASL", eyePos _e1a]]];
private _c1Started = [_u1, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_c1Cover, _e1a, "incoming fire"]] call bcombat_fnc_task_set;
[_c1Started, "C3-1 cover task should start"] call BCT_assertTrue;

private _c1Done = [{
	!([_u1] call bcombat_fnc_has_task) && { _u1 distance2D _c1Dest <= 1.5 }
}, 7.0, 0.05] call BCT_waitUntil;
[_firePfh] call CBA_fnc_removePerFrameHandler;
BCT_c3Shooters = nil;

[_c1Done, format ["C3-1 soldier should arrive behind cover within 6 s under fire (pos=%1 dest=%2 log=%3)", getPosATL _u1, _c1Dest, _u1 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;

private _c1HopLogs = (_u1 getVariable ["bcombat_owner_log", []]) select {
	(_x select 1) == "cover" && { (_x select 2) == "moving" } && { (_x select 4) == "direct hop" }
};
[count _c1HopLogs > 0, format ["C3-1 log should record direct hop (log=%1)", _u1 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;
[_u1 checkAIFeature "MOVE" && { _u1 checkAIFeature "PATH" } && { _u1 checkAIFeature "TARGET" } && { _u1 checkAIFeature "AUTOTARGET" }, "C3-1 MOVE/PATH/TARGET/AUTOTARGET must be restored on arrival"] call BCT_assertTrue;
[isNil { _u1 getVariable "bcombat_c3_hop" } && { isNil { _u1 getVariable "bcombat_c3_ai_state" } }, "C3-1 transient C3 vars must be cleared after arrival"] call BCT_assertTrue;

// ============================================================================
// C3-2: Blocking wall across hop line must reject direct hop and fall back to doMove
// ============================================================================
private _c2Base = [4750, 5400, 0];
private _u2 = [west, _c2Base] call BCT_spawnUnit;
private _w2Mid = createVehicle ["Land_CncWall4_F", _c2Base vectorAdd [3.0, 0, 0], [], 0, "CAN_COLLIDE"];
_w2Mid setDir 90; // runs north-south right across the eastbound path
private _w2Cov = createVehicle ["Land_Stone_8m_F", _c2Base vectorAdd [6.0, 1.5, 0], [], 0, "CAN_COLLIDE"];
_w2Cov setDir 0;
_cleanup append [_u2, _w2Mid, _w2Cov];

_u2 allowDamage false;
_u2 allowFleeing 0;
_u2 setDir 90;
(group _u2) setBehaviour "AWARE";
(group _u2) setCombatMode "BLUE";
[[_u2, 8] call BCT_waitUnitInit, "C3-2 unit init"] call BCT_assertTrue;

private _c2Dest = _c2Base vectorAdd [6.0, -0.5, 0];
[[_u2, _c2Dest] call bcombat_fnc_direct_hop_clear, "C3-2 wall across path must fail direct_hop_clear"] call BCT_assertFalse;

_u2 setVariable ["bcombat_owner_log", []];
private _c2Cover = [_c2Dest, _w2Cov, 2, createHashMapFromArray [["class", "hard"], ["height", "full"]]];
private _c2Started = [_u2, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_c2Cover, objNull, "incoming fire"]] call bcombat_fnc_task_set;
[_c2Started, "C3-2 fallback cover task should start"] call BCT_assertTrue;

private _c2Moving = [{
	(({ (_x select 1) == "cover" && { (_x select 2) == "moving" } } count (_u2 getVariable ["bcombat_owner_log", []])) > 0)
}, 3.0, 0.05] call BCT_waitUntil;
[_c2Moving, "C3-2 should log moving fallback"] call BCT_assertTrue;

private _c2Logs = _u2 getVariable ["bcombat_owner_log", []];
[({ (_x select 4) == "direct hop" } count _c2Logs), 0, format ["C3-2 blocked path must never dispatch direct hop (log=%1)", _c2Logs]] call BCT_assertEqual;
[({ (_x select 4) == "doMove" } count _c2Logs) > 0, format ["C3-2 blocked path must fall back to doMove (log=%1)", _c2Logs]] call BCT_assertTrue;
[_u2] call bcombat_fnc_task_clear;

// ============================================================================
// C3-3: Distance bounds, unsupported weapons, mission stance/AI locks, pistol
// ============================================================================
private _c3Base = [4900, 5400, 0];
private _u3 = [west, _c3Base] call BCT_spawnUnit;
_cleanup pushBack _u3;
_u3 allowDamage false;
_u3 allowFleeing 0;
[[_u3, 8] call BCT_waitUnitInit, "C3-3 unit init"] call BCT_assertTrue;

// Too short (< 1.5 m) and too long (> 8.0 m)
[[_u3, _c3Base vectorAdd [1.0, 0, 0]] call bcombat_fnc_direct_hop_clear, "C3-3 < 1.5 m hop should be rejected"] call BCT_assertFalse;
[[_u3, _c3Base vectorAdd [10.0, 0, 0]] call bcombat_fnc_direct_hop_clear, "C3-3 > 8.0 m hop should be rejected"] call BCT_assertFalse;

private _c3Clear = _c3Base vectorAdd [5.0, 0, 0];
[[_u3, _c3Clear] call bcombat_fnc_direct_hop_clear, "C3-3 clear 5 m hop should pass geometry"] call BCT_assertTrue;

// Mission PATH / MOVE locks
_u3 disableAI "PATH";
[([_u3, _c3Clear] call bcombat_fnc_direct_hop_anims) isEqualTo [], "C3-3 PATH lock must block direct hop"] call BCT_assertTrue;
[([_u3] call bcombat_fnc_can_reposition), "C3-3 PATH lock must fail can_reposition"] call BCT_assertFalse;
_u3 enableAI "PATH";

_u3 disableAI "MOVE";
[([_u3, _c3Clear] call bcombat_fnc_direct_hop_anims) isEqualTo [], "C3-3 MOVE lock must block direct hop"] call BCT_assertTrue;
_u3 enableAI "MOVE";

// Strong mission DOWN stance
_u3 setUnitPos "DOWN";
_u3 setVariable ["bcombat_stance", nil];
[([_u3, _c3Clear] call bcombat_fnc_direct_hop_anims) isEqualTo [], "C3-3 mission DOWN stance must block crouch-run direct hop"] call BCT_assertTrue;
_u3 setUnitPos "AUTO";

// Pistol selection
_u3 removeWeapon (primaryWeapon _u3);
if (handgunWeapon _u3 == "") then {
	_u3 addWeapon "hgun_P07_F";
	_u3 addMagazine "16Rnd_9x21_Mag";
};
_u3 selectWeapon (handgunWeapon _u3);
[{ currentWeapon _u3 == handgunWeapon _u3 }, 2.0, 0.05] call BCT_waitUntil;
private _pistAnims = [_u3, _c3Clear] call bcombat_fnc_direct_hop_anims;
[_pistAnims param [0, ""], "AmovPknlMrunSrasWpstDf", "C3-3 pistol unit should select pistol crouch-run anim"] call BCT_assertEqual;

// Unarmed unit falls back
removeAllWeapons _u3;
[([_u3, _c3Clear] call bcombat_fnc_direct_hop_anims) isEqualTo [], "C3-3 unarmed unit must fall back (empty direct_hop_anims)"] call BCT_assertTrue;

// Toggle off (C3-5)
private _c5Base = [5050, 5400, 0];
private _u5 = [west, _c5Base] call BCT_spawnUnit;
_cleanup pushBack _u5;
_u5 allowDamage false;
_u5 allowFleeing 0;
[[_u5, 8] call BCT_waitUnitInit, "C3-4/5 unit init"] call BCT_assertTrue;

bcombat_allow_direct_hop = false;
[([_u5, _c5Base vectorAdd [6.0, 0, 0]] call bcombat_fnc_direct_hop_anims) isEqualTo [], "C3-5 bcombat_allow_direct_hop=false must disable direct hops"] call BCT_assertTrue;
bcombat_allow_direct_hop = true;

// ============================================================================
// C3-4: Preemption (task_clear mid-hop) cleans up EH, AI locks, and motion
// ============================================================================
_u5 setDir 90;
private _c4Dest = _c5Base vectorAdd [7.5, 0, 0];
private _c4Cover = [_c4Dest, objNull, 2, createHashMap];
private _c4Started = [_u5, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_c4Cover, objNull, "incoming fire"]] call bcombat_fnc_task_set;
[_c4Started, "C3-4 cover task should start"] call BCT_assertTrue;

private _c4Active = [{ [_u5] call bcombat_fnc_direct_hop_active && { vectorMagnitude (velocity _u5) > 0.5 } }, 3.0, 0.04] call BCT_waitUntil;
[_c4Active, "C3-4 direct hop should become active and moving"] call BCT_assertTrue;

[_u5] call bcombat_fnc_task_clear;
private _c4Cleared = [{ !([_u5] call bcombat_fnc_has_task) && { isNil { _u5 getVariable "bcombat_c3_hop" } } }, 1.5, 0.04] call BCT_waitUntil;
[_c4Cleared, "C3-4 preemption must clear bcombat_c3_hop promptly"] call BCT_assertTrue;
[isNil { _u5 getVariable "bcombat_c3_ai_state" }, "C3-4 preemption must clear bcombat_c3_ai_state"] call BCT_assertTrue;
[_u5 checkAIFeature "MOVE" && { _u5 checkAIFeature "PATH" } && { _u5 checkAIFeature "TARGET" } && { _u5 checkAIFeature "AUTOTARGET" }, "C3-4 preemption must restore MOVE/PATH/TARGET/AUTOTARGET"] call BCT_assertTrue;

sleep 0.6;
private _pPre = getPosATL _u5;
sleep 0.4;
[(_u5 distance2D _pPre) < 0.3, format ["C3-4 preempted soldier must stop moving (drifted=%1 m)", (_u5 distance2D _pPre) toFixed 2]] call BCT_assertTrue;

[_cleanup] call BCT_cleanup;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
bcombat_allow_cover = _savedAllowCover;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
bcombat_allow_direct_hop = _savedAllowHop;
bcombat_allowed_sides = _savedSides;
bcombat_fnc_danger_fallback_may_stop = _savedFallback;
