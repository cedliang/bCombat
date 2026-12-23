// One observer and one contact. Run the real danger decision while intercepting
// the task dispatch in the same frame so the control and smoke trials cannot shoot.
private _unit = [west, [3300, 3200, 0]] call BCT_spawnUnit;
private _enemy = [east, [3300, 3234, 0]] call BCT_spawnUnit;
// Screen _friend from _enemy and face it away so passive engine spotting cannot record a personal sighting. All in the frame
// that creates him: this script can wait between any two lines, and a soldier left alone for two frames may see the enemy.
private _friend = objNull;
private _friendScreen = objNull;
isNil {
	_friend = (group _unit) createUnit ["B_Soldier_F", [3293, 3200, 0], [], 0, "NONE"];
	_friendScreen = createVehicle ["Land_CncWall4_F", [3293, 3204, 0], [], 0, "CAN_COLLIDE"];
	_friendScreen setDir 0;
	_friend disableAI "ALL";
	_friend setDir 180;
	_friend doWatch objNull;
};
{
	_x allowDamage false;
	_x setUnitPos "UP";
	_x disableAI "MOVE";
	_x disableAI "AUTOCOMBAT";
	(group _x) setCombatMode "BLUE";
} forEach [_unit, _enemy, _friend];
{ removeAllWeapons _x; _x disableAI "ALL"; } forEach [_friend, _enemy];
_unit disableAI "FSM";
_unit setDir (_unit getDir _enemy);
_unit doWatch (ASLToAGL (eyePos _enemy));
[_unit, 8] call BCT_waitUnitInit;
[_friend, 8] call BCT_waitUnitInit;
private _seen = [{ ((_unit targetKnowledge _enemy) select 2) >= 0 }, 8] call BCT_waitUntil;
[_seen, "observer should see the exposed contact"] call BCT_assertTrue;
private _debug = bcombat_debug_enable;
private _levels = bcombat_debug_levels;
bcombat_debug_enable = true;
bcombat_debug_levels = [3];
private _clear = [_unit, _enemy] call bcombat_fnc_visibility;
[_clear > 0.9, "unobstructed VIEW control should be clear"] call BCT_assertTrue;

private _dispatch = {
	params ["_cause"];
	private _dispatched = false;
	isNil {
		private _original = bcombat_fnc_task_set;
		bcombat_fnc_task_set = {
			if ((_this select 1) == "bcombat_fnc_task_fire") then { _dispatched = true; };
			true
		};
		(group _unit) setCombatMode "YELLOW";
		[_unit, [[_cause, getPosATL _enemy, time + 5, _enemy]]] call bcombat_fnc_danger_handle_queue;
		(group _unit) setCombatMode "BLUE";
		bcombat_fnc_task_set = _original;
	};
	_dispatched
};
[((_friend targetKnowledge _enemy) select 2) < 0, "pacified squadmate should have no personal sighting of _enemy"] call BCT_assertTrue;
private _friendLevelBefore = _friend getVariable ["bcombat_suppression_level", 0];
private _friendContact = [_friend, [[0, getPosATL _enemy, time + 5, _enemy]]] call bcombat_fnc_process_danger_queue;
[_friendContact, [], "group-shared contact without personal sighting should not apply first-contact penalty"] call BCT_assertEqual;
[_friend getVariable ["bcombat_suppression_level", 0], _friendLevelBefore, "group-shared contact should not increase squadmate suppression"] call BCT_assertEqual;
deleteVehicle _friendScreen;

diag_log text format ["first sight %1 raw=%2 nearby=%3",time,_unit targetKnowledge _enemy,count (_unit nearTargets 50)];
[[0] call _dispatch, "first contact should dispatch with a squadmate nearby"] call BCT_assertTrue;
[[_unit] call bcombat_fnc_suppression_is_active, "first contact should activate suppression contact window"] call BCT_assertTrue;

// Re-emitting Cause 0 for the same lone enemy after level decays to 0 during active contact must not re-apply shock.
_unit setVariable ["bcombat_suppression_level", 0];
private _repeatSame = [_unit, [[0, getPosATL _enemy, time + 5, _enemy]]] call bcombat_fnc_process_danger_queue;
[_repeatSame, [], "repeated Cause-0 for same lone enemy during active contact window should not re-apply penalty"] call BCT_assertEqual;
[_unit getVariable ["bcombat_suppression_level", 0], 0, "repeated Cause-0 for same lone enemy must not raise suppression"] call BCT_assertEqual;

[[8] call _dispatch, "clear DCCanFire should dispatch a direct fire task"] call BCT_assertTrue;

private _second = [east, [3340, 3200, 0]] call BCT_spawnUnit;
_second disableAI "ALL";
private _unknownRaw = _unit targetKnowledge _second;
private _unknownKnowledge = [_unit, _second] call bcombat_fnc_get_target_knowledge;
diag_log format ["[BCOMBAT_TEST] perception unknownRaw=%1 unknownWrapped=%2 knprec=%3", _unknownRaw, _unknownKnowledge, [_unit, _second] call bcombat_fnc_knprec];
[_unknownKnowledge select 0, "unknown enemy should report isKnown=false"] call BCT_assertFalse;
[_unknownKnowledge select 1, -1, "unknown enemy should report age=-1"] call BCT_assertEqual;
[[_unit, _second] call bcombat_fnc_knprec, 1000, "unknown enemy knprec should report 1000"] call BCT_assertEqual;
private _additional = [_unit, [[0, getPosATL _second, time + 5, _second]]] call bcombat_fnc_process_danger_queue;
[_additional, [], "detecting another enemy during contact should not repeat the first-contact penalty"] call BCT_assertEqual;
[[_second]] call BCT_cleanup;

private _tryFrag = {
	private _allowed = false;
	isNil {
		private _queue = bcombat_fnc_queue_throw;
		private _noLOS = bcombat_grenades_no_los_only;
		bcombat_grenades_no_los_only = false;
		bcombat_fnc_queue_throw = { true };
		_allowed = [_unit] call bcombat_fnc_handle_grenade;
		bcombat_fnc_queue_throw = _queue;
		bcombat_grenades_no_los_only = _noLOS;
	};
	_allowed
};
diag_log text format ["contact processed %1 raw=%2 nearby=%3",time,_unit targetKnowledge _enemy,count (_unit nearTargets 50)];
[call _tryFrag, "recently seen contact should qualify for frag evaluation"] call BCT_assertTrue;

// The leafy fig's VIEW geometry has a dense crown on one side and a gap on the other.
// Shift the same model across the fixed sightline to exercise both decisions.
private _bush = createSimpleObject ["a3\plants_f\bush\b_ficusc2s_f.p3d", AGLToASL [3301, 3217, 1.4], true];
private _foliage = [_unit, _enemy] call bcombat_fnc_visibility;
[_foliage <= bcombat_visibility_threshold, format ["fig crown should obscure the contact (view=%1)", _foliage]] call BCT_assertTrue;
[[8] call _dispatch, "DCCanFire through the fig crown should not dispatch direct fire"] call BCT_assertFalse;
_bush setPosWorld (AGLToASL [3298, 3217, 1.4]);
private _gap = [_unit, _enemy] call bcombat_fnc_visibility;
[_gap > bcombat_visibility_threshold, format ["gap in the same fig should reveal the contact (view=%1)", _gap]] call BCT_assertTrue;
deleteVehicle _bush;

private _shell = "SmokeShell" createVehicle [3300, 3217, 0];
private _bloom = [{
	!([_unit, _enemy] call bcombat_fnc_is_visible) && { !([_unit, _enemy] call bcombat_fnc_is_visible_head) }
}, 16, 0.05] call BCT_waitUntil;
[_bloom, "live smoke should obscure both sight checks"] call BCT_assertTrue;
[[8] call _dispatch, "DCCanFire through bloomed smoke should not dispatch direct fire"] call BCT_assertFalse;
[[_unit, _enemy] call bcombat_fnc_is_visible_simple, "bloomed smoke must not count as ballistic hard cover"] call BCT_assertTrue;

// Incoming fire through bloomed smoke must still suppress and trigger react_cover.
private _smokeCoverHouse = createVehicle ["Land_Cargo_House_V1_F", [3315, 3200, 0], [], 0, "CAN_COLLIDE"];
private _savedCoverRadP = bcombat_cover_radius;
private _savedPenaltyBulletP = bcombat_penalty_bullet;
private _savedAllowSmokeP = bcombat_allow_smoke_grenades;
private _savedDegradeP = bcombat_degradation_distance;
bcombat_cover_radius = [40, 30];
bcombat_penalty_bullet = 25;
bcombat_allow_smoke_grenades = false;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
_unit enableAI "MOVE";
(group _unit) setBehaviour "COMBAT";
[_unit] call bcombat_fnc_suppression_end;
[_unit] call bcombat_fnc_task_clear;
_unit setVariable ["bcombat_suppression_time", -999];
_unit setVariable ["bcombat_move_to_cover_checktime", -999];
[_unit, _enemy, getPosATL _unit, 4] call bcombat_fnc_bullet_incoming;
[{ ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover" }, 1.5, 0.05] call BCT_waitUntil;
[(_unit getVariable ["bcombat_suppression_level", 0]) > 5, format ["incoming fire through smoke should build full suppression (level=%1)", _unit getVariable ["bcombat_suppression_level", 0]]] call BCT_assertTrue;
[[_unit] call bcombat_fnc_task_get_name, "bcombat_fnc_task_move_to_cover", "incoming fire through smoke should still trigger react_cover for known shooter"] call BCT_assertEqual;
[([_unit, "requested"] call BCT_ownerLastEntry) param [3, ""], "incoming fire", "the decision log should name incoming fire as the cover request's trigger"] call BCT_assertEqual;
[_unit] call bcombat_fnc_task_clear;
[_unit] call bcombat_fnc_suppression_end;
[_unit, "move"] call bcombat_fnc_owner_release;
_unit setPosATL [3300, 3200, 0];
_unit disableAI "MOVE";
deleteVehicle _smokeCoverHouse;
bcombat_cover_radius = _savedCoverRadP;
bcombat_penalty_bullet = _savedPenaltyBulletP;
bcombat_allow_smoke_grenades = _savedAllowSmokeP;
bcombat_degradation_distance = _savedDegradeP;
bcombat_player_positions_until = -1;

private _wall = createVehicle ["Land_CncWall4_F", [3300, 3217, 0], [], 0, "CAN_COLLIDE"];
_wall setDir 0;
deleteVehicle _shell;
[[_unit, _enemy] call bcombat_fnc_is_visible_simple, "solid concrete wall should block ballistic exposure"] call BCT_assertFalse;
private _trySuppress = {
	private _allowed = false;
	isNil {
		(group _unit) setCombatMode "YELLOW";
		_allowed = [_unit, _enemy, 0.1] call bcombat_fnc_suppress;
		(group _unit) setCombatMode "BLUE";
	};
	_allowed
};
[call _trySuppress, "a recently seen contact behind cover should permit managed suppression"] call BCT_assertTrue;
private _stale = [{ (([_unit, _enemy] call bcombat_fnc_get_target_knowledge) select 1) >= 12 }, 20, 0.1] call BCT_waitUntil;
[_stale, "a personal sighting behind solid cover should age out"] call BCT_assertTrue;
[call _trySuppress, "stale contact should not start suppression"] call BCT_assertFalse;
[call _tryFrag, "stale contact should not queue a frag"] call BCT_assertFalse;
private _staleUnitLevel = _unit getVariable ["bcombat_suppression_level", 0];
// Even after suppression_end and 12s memory expiry, _enemy remains known in targets [true, 500].
[_enemy in (_unit targets [true, 500]), "contact behind cover should remain in unit targets after 12s memory expiry"] call BCT_assertTrue;
private _third = [east, [3300, 3210, 0]] call BCT_spawnUnit;
_third allowDamage false;
removeAllWeapons _third;
_third disableAI "ALL";
_third setUnitPos "UP";
private _thirdSeen = [{ ((_unit targetKnowledge _third) select 2) >= 0 }, 6, 0.1] call BCT_waitUntil;
[_thirdSeen, "observer should personally see _third in front of the wall"] call BCT_assertTrue;
private _afterMemory = [_unit, [[0, getPosATL _third, time + 5, _third]]] call bcombat_fnc_process_danger_queue;
[_afterMemory, [], "Cause-0 on new seen contact after 12s memory expiry of prior known enemy should not repeat first-contact penalty"] call BCT_assertEqual;
[_unit getVariable ["bcombat_suppression_level", 0], _staleUnitLevel, "Cause-0 after target memory expiry should not raise suppression"] call BCT_assertEqual;
[[_third]] call BCT_cleanup;
diag_log format ["[BCOMBAT_TEST] perception clear=%1 foliage=%2 gap=%3 covered=%4 knowledge=%5", _clear, _foliage, _gap, [_unit, _enemy] call bcombat_fnc_visibility, [_unit, _enemy] call bcombat_fnc_get_target_knowledge];

// Start an ordinary engagement outside the default 50 m suppression minimum,
// then close its view between task ticks. The same task should see the transition.
deleteVehicle _wall;
_enemy setPosATL [3360, 3260, 0];
_unit setDir (_unit getDir _enemy);
_unit doWatch (ASLToAGL (eyePos _enemy));
private _reacquired = [{
	private _age = ([_unit, _enemy] call bcombat_fnc_get_target_knowledge) select 1;
	_age >= 0 && { _age < 1 } && { [_unit, _enemy] call bcombat_fnc_is_visible }
}, 8] call BCT_waitUntil;
[_reacquired, "observer should reacquire a contact emerging in clear view"] call BCT_assertTrue;
(group _unit) setCombatMode "YELLOW";
private _started = [_unit, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_enemy, 1]] call bcombat_fnc_task_set;
[_started, "reacquired contact should accept a normal fire task"] call BCT_assertTrue;
private _state = _unit getVariable ["bcombat_fire_state", createHashMap];
_state set ["engageUntil", time + 6];
[{ _state getOrDefault ["visible", false] }, 1, 0.05] call BCT_waitUntil;
[_state getOrDefault ["visible", false], "fire task should start in direct fire"] call BCT_assertTrue;
_wall = createVehicle ["Land_CncWall4_F", [3330, 3230, 0], [], 0, "CAN_COLLIDE"];
_wall setDir 45;
private _lost = [{ !(_state getOrDefault ["visible", true]) }, 2, 0.05] call BCT_waitUntil;
[_lost, "running fire task should detect lost sight at its next contact check"] call BCT_assertTrue;
deleteVehicle _wall;
_wall = objNull;
private _regained = [{ _state getOrDefault ["visible", false] }, 2, 0.05] call BCT_waitUntil;
[_regained, "running fire task should resume direct fire when sight is regained"] call BCT_assertTrue;

[_unit] call bcombat_fnc_task_clear;
bcombat_debug_enable = _debug;
bcombat_debug_levels = _levels;
if (!isNull _wall) then { deleteVehicle _wall; };
[[_unit, _friend, _enemy]] call BCT_cleanup;
