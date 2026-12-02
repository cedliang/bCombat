// Exercise real incoming reactions through the native danger queue and class Hit handler.
private _savedDetail = bcombat_degradation_distance;
private _savedRadius = bcombat_cover_radius;
private _savedSmoke = bcombat_fnc_react_smoke;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_cover_radius = [40, 25];

// Count fallback entry independently of smoke availability and random throw rolls.
BCT_evasiveSmokeChecks = [];
BCT_evasiveSmokeAvailable = false;
bcombat_fnc_react_smoke = {
	BCT_evasiveSmokeChecks pushBack (_this select 0);
	BCT_evasiveSmokeAvailable
};

private _wall = createVehicle ["Land_Stone_8m_F", [6100, 6500, 0], [], 0, "CAN_COLLIDE"];
_wall setDir 0;
private _barrier = createVehicle ["Land_CncBarrier_F", [6130, 6500, 0], [], 0, "CAN_COLLIDE"];
_barrier setDir 0;
private _sheltered = [west, [6099, 6498.8, 0]] call BCT_spawnUnit;
private _exposed = [west, [6106, 6498.8, 0]] call BCT_spawnUnit;
private _low = [west, [6130, 6498.8, 0]] call BCT_spawnUnit;
private _shooter = [east, [6100, 6519, 0]] call BCT_spawnUnit;
private _lowShooter = [east, [6130, 6519, 0]] call BCT_spawnUnit;
private _units = [_sheltered, _exposed, _low, _shooter, _lowShooter];

{
	_x allowDamage false;
	_x allowFleeing 0;
	removeAllWeapons _x;
	_x disableAI "AUTOCOMBAT";
	(group _x) setBehaviour "COMBAT";
	(group _x) setCombatMode "BLUE";
} forEach _units;
{ _x disableAI "ALL"; } forEach [_shooter, _lowShooter];
{
	[[_x, 8] call BCT_waitUnitInit, "evasive-cover fixture should initialize"] call BCT_assertTrue;
} forEach _units;
{ _x reveal [_shooter, 4]; } forEach [_sheltered, _exposed];
_low reveal [_lowShooter, 4];

private _anchor = [_sheltered, _shooter] call bcombat_fnc_get_threat_anchor;
[_anchor select 0, "stone-wall fixture should have a perceived bearing"] call BCT_assertTrue;
private _threatASL = _anchor select 1;
[([_sheltered, _threatASL, _shooter] call bcombat_fnc_unit_in_cover) select 0, "wall baseline should already shield the sheltered unit"] call BCT_assertTrue;
[([_exposed, _threatASL, _shooter] call bcombat_fnc_unit_in_cover) select 0, "soldier outside the end of the wall should begin exposed"] call BCT_assertFalse;
[_exposed distance _shooter < 25, "runner should be inside the previous shooter-distance cutoff"] call BCT_assertTrue;

private _sendClosePass = {
	params ["_unit", "_shooter"];
	_unit setVariable ["bcombat_suppression_time", -2];
	// A measured pass (the Suppressed EH path) reacts at once. Cause 9 alone defers by the T9 proximity grace.
	[_unit, _shooter, getPosATL _shooter, 1] call bcombat_fnc_bullet_incoming;
};

private _wasRunning = false;
private _moveTask = "";
private _coverTarget = [];
private _sameHandle = false;
private _shelteredMove = "";
isNil {
	[_sheltered, _shooter] call _sendClosePass;
	_shelteredMove = [_sheltered] call bcombat_fnc_task_get_name;

	_exposed setVelocity [0, -4, 0];
	_wasRunning = vectorMagnitude (velocity _exposed) > 3;
	[_exposed, _shooter] call _sendClosePass;
	_moveTask = [_exposed] call bcombat_fnc_task_get_name;
	private _task = _exposed getVariable ["bcombat_task", [scriptNull]];
	_coverTarget = _exposed getVariable ["bcombat_cover_pos", []];
	[_exposed, _shooter] call _sendClosePass;
	[_exposed, _shooter, 0.2] call bcombat_fnc_eh_hit;
	_sameHandle = (_task select 0) isEqualTo ((_exposed getVariable ["bcombat_task", [scriptNull]]) select 0);
};
[_shelteredMove, "", "soldier screened by the wall should stay in place"] call BCT_assertEqual;
[_wasRunning, "exposed fixture must exceed the old walking-speed threshold"] call BCT_assertTrue;
[_moveTask, "bcombat_fnc_task_move_to_cover", "confirmed close fire should send an exposed runner into nearby cover"] call BCT_assertEqual;
[_sameHandle, "repeat close passes and hits should preserve the active cover task"] call BCT_assertTrue;
[BCT_evasiveSmokeChecks, [], "existing shelter and an improving cover move should take precedence over smoke"] call BCT_assertEqual;

private _arrived = [{
	!([_exposed] call bcombat_fnc_has_task)
		&& { ([_exposed, _threatASL, _shooter] call bcombat_fnc_unit_in_cover) select 0 }
}, 12, 0.1] call BCT_waitUntil;
[_arrived, format ["runner should arrive inside wall protection (target=%1 pos=%2)", _coverTarget, getPosATL _exposed]] call BCT_assertTrue;

private _planned = [6101.8, 6498.8, 0];
[_exposed] call bcombat_fnc_suppression_end;
_exposed setPosATL [6101.8, 6502, 0];
private _startProbe = (getPosASL _exposed) vectorAdd [0, 0, 0.6];
private _goalProbe = (AGLToASL _planned) vectorAdd [0, 0, 0.6];
[[_startProbe, _goalProbe, _exposed] call bcombat_fnc_is_hard_occluded, "the planned path fixture should require navigating around the wall"] call BCT_assertTrue;
_exposed doMove _planned;
private _moveReady = [{
	currentCommand _exposed == "MOVE"
		&& { ((expectedDestination _exposed) param [0, [0, 0, 0]]) distance2D _planned < 0.75 }
}, 3, 0.02] call BCT_waitUntil;
[_moveReady, "ordered movement to a shielded endpoint should be recognized"] call BCT_assertTrue;
isNil {
	_exposed setVariable ["bcombat_move_to_cover_checktime", -10];
	[_exposed, _shooter] call _sendClosePass;
	[(_exposed getVariable ["bcombat_evasive_cover", []]) param [0, ""], "continue", "nearby shielded destination should favor the current move"] call BCT_assertEqual;
	[!([_exposed] call bcombat_fnc_has_task), "incoming fire should preserve the current move to protection"] call BCT_assertTrue;
	[_exposed, _shooter, 0.2] call bcombat_fnc_eh_hit;
	[!([_exposed] call bcombat_fnc_has_task), "a hit should preserve the same move"] call BCT_assertTrue;
};

// The low barrier blocks a prone body but leaves the standing unit exposed.
_low setUnitPos "UP";
[{ stance _low == "STAND" }, 3, 0.05] call BCT_waitUntil;
_low setUnitPos "AUTO";
isNil {
	[_low, _lowShooter] call _sendClosePass;
	private _stay = _low getVariable ["bcombat_evasive_cover", []];
	[_stay param [0, ""], "stay", "standing unit by low cover should choose posture in place"] call BCT_assertEqual;
	[_stay param [4, ""], "Down", "low barrier should require a prone posture"] call BCT_assertEqual;
	[_low getVariable ["bcombat_stance", ""], "Down", "the incoming reaction should use the protective posture"] call BCT_assertEqual;
};

// Use a fresh unit for the hit so it carries no earlier MOVE or cover handoff.
[[_exposed]] call BCT_cleanup;
private _hitTarget = [west, [6106, 6498.8, 0]] call BCT_spawnUnit;
_hitTarget allowDamage false;
_hitTarget allowFleeing 0;
removeAllWeapons _hitTarget;
_hitTarget disableAI "AUTOCOMBAT";
(group _hitTarget) setBehaviour "COMBAT";
(group _hitTarget) setCombatMode "BLUE";
[[_hitTarget, 8] call BCT_waitUnitInit, "hit fixture should initialize"] call BCT_assertTrue;
_hitTarget reveal [_shooter, 4];
[([_hitTarget, _shooter] call bcombat_fnc_get_threat_anchor) select 0, "hit fixture should perceive the hostile instigator"] call BCT_assertTrue;
[[_hitTarget] call bcombat_fnc_can_move_to_cover, "hit fixture should be free to take cover"] call BCT_assertTrue;
[([_hitTarget, _threatASL, _shooter] call bcombat_fnc_unit_in_cover) select 0, "hit fixture should begin exposed"] call BCT_assertFalse;
isNil {
	[_hitTarget, objNull, 0.2] call bcombat_fnc_eh_hit;
	[!([_hitTarget] call bcombat_fnc_has_task), "an unattributed hit should apply suppression without choosing cover"] call BCT_assertTrue;
	[_hitTarget, objNull, 0.2, _shooter] call bcombat_fnc_eh_hit;
	[[_hitTarget] call bcombat_fnc_task_get_name, "bcombat_fnc_task_move_to_cover", "damaging hit from a perceived hostile instigator should seek nearby cover"] call BCT_assertEqual;
	[_hitTarget] call bcombat_fnc_task_clear;
};

// Keep the configured building reach for a stationary unit. Let available smoke
// take precedence over this longer run, then exercise the same candidate without smoke.
private _house = createVehicle ["Land_Cargo_House_V1_F", [6178, 6500, 0], [], 0, "CAN_COLLIDE"];
_hitTarget setPosATL [6160, 6500, 0];
_shooter setPosATL [6160, 6580, 0];
_hitTarget reveal [_shooter, 4];
bcombat_cover_radius = [0, 25];
isNil {
	BCT_evasiveSmokeAvailable = true;
	BCT_evasiveSmokeChecks = [];
	_hitTarget setVariable ["bcombat_move_to_cover_checktime", -10];
	[_hitTarget, _shooter] call _sendClosePass;
	[BCT_evasiveSmokeChecks, [_hitTarget], "a longer move should give available smoke first refusal"] call BCT_assertEqual;
	[!([_hitTarget] call bcombat_fnc_has_task), "successful smoke should prevent the longer cover move"] call BCT_assertTrue;

	BCT_evasiveSmokeAvailable = false;
	_hitTarget setVariable ["bcombat_move_to_cover_checktime", -10];
	[_hitTarget, _shooter] call _sendClosePass;
	[[_hitTarget] call bcombat_fnc_task_get_name, "bcombat_fnc_task_move_to_cover", "without smoke, the longer move should still be available"] call BCT_assertEqual;
	[_hitTarget] call bcombat_fnc_task_clear;
};

bcombat_fnc_react_smoke = _savedSmoke;
BCT_evasiveSmokeChecks = nil;
BCT_evasiveSmokeAvailable = nil;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
bcombat_cover_radius = _savedRadius;
[_units + [_hitTarget]] call BCT_cleanup;
{ deleteVehicle _x; } forEach [_wall, _barrier, _house];
