// Exercise real incoming reactions through the native danger queue and class Hit handler.
private _savedDetail = bcombat_degradation_distance;
private _savedRadius = bcombat_cover_radius;
private _savedSmoke = bcombat_allow_smoke_grenades;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_cover_radius = [40, 25];

bcombat_allow_smoke_grenades = false;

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

// Count actual solves on repeated passes. Remove the protective observation
// between two passes to ensure a still-live cache cannot outlast the wall.
isNil {
	private _pool = bcombat_fnc_cover_pool;
	private _savedHeld = bcombat_fnc_cover_held;
	private _probe = bcombat_fnc_close_cover_probe;
	private _searches = 0;
	private _solves = 0;
	bcombat_fnc_cover_pool = { _searches = _searches + 1; [(_this select 0) get "base", (_this select 0) get "anchor", 8, [], []] };
	bcombat_fnc_cover_held = { _solves = _solves + 1; _this call _savedHeld };
	_sheltered setVariable ["bcombat_move_to_cover_checktime", -10];
	private _react = { [_sheltered, _shooter, true, true, [], _this] call bcombat_fnc_evasive_cover };
	["incoming fire" call _react, "stay", "Shelter should win"] call BCT_assertEqual;
	private _cache = _sheltered getVariable ["bcombat_evasive_cover", []];
	_cache set [6, 0];
	["incoming fire" call _react, "stay", "Retain protection"] call BCT_assertEqual;
	[_solves, 1, "Repeated fire should reuse a protected decision"] call BCT_assertEqual;
	[_searches, 0, "Unbeatable Stay must skip collection"] call BCT_assertEqual;
	[(_cache param [6,0]) > time, "Reuse renews duck hold"] call BCT_assertTrue;
	bcombat_fnc_close_cover_probe = { [false,objNull,-1] };
	["incoming fire" call _react, "", "Recheck lost protection"] call BCT_assertEqual;
	[_searches, 1, "Losing protection reopens search"] call BCT_assertEqual;
	{
		_sheltered setVariable ["bcombat_evasive_cover", [_x, _shooter, getPosASL _sheltered, time+1]];
		_sheltered setVariable ["bcombat_move_to_cover_checktime", time - 0.3];
		private _before = _searches;
		"hit" call _react;
		[_searches, _before+1, "Hit after " + _x + " should reopen the ordinary search"] call BCT_assertEqual;
	} forEach ["stay","continue",""];
	_sheltered setVariable ["bcombat_move_to_cover_checktime", time+10];
	"hit" call _react;
	[_searches, 4, "Hit must respect the post-move cooldown"] call BCT_assertEqual;
	_sheltered setVariable ["bcombat_move_to_cover_checktime", nil];
	_sheltered setVariable ["bcombat_evasive_cover", nil];
	bcombat_fnc_cover_pool = _pool;
	bcombat_fnc_cover_held = _savedHeld;
	bcombat_fnc_close_cover_probe = _probe;
};

private _sendClosePass = {
	params ["_unit", "_shooter"];
	_unit setVariable ["bcombat_suppression_time", -2];
	// A measured pass (the Suppressed EH path) reacts at once. Cause 9 alone defers by the proximity grace.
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
	_coverTarget = [_exposed] call bcombat_fnc_cover_target;
	[_exposed, _shooter] call _sendClosePass;
	[_exposed, _shooter, 0.2] call bcombat_fnc_eh_hit;
	_sameHandle = (_task select 0) isEqualTo ((_exposed getVariable ["bcombat_task", [scriptNull]]) select 0);
};
[_shelteredMove, "", "soldier screened by the wall should stay in place"] call BCT_assertEqual;
[_wasRunning, "exposed fixture must exceed the old walking-speed threshold"] call BCT_assertTrue;
[_moveTask, "bcombat_fnc_task_move_to_cover", "confirmed close fire should send an exposed runner into nearby cover"] call BCT_assertEqual;
[_sameHandle, "repeat close passes and hits should preserve the active cover task"] call BCT_assertTrue;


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
	private _request = [_low,_lowShooter,false,"request",-1,bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
	_request set ["stance","STAND"];
	[[_request] call bcombat_fnc_cover_held, [], "A request cannot claim Stay on the strength of a hypothetical prone pose"] call BCT_assertEqual;
	_request set ["stance","PRONE"];
	[count ([_request] call bcombat_fnc_cover_held), 1, "An already prone soldier can keep that protection"] call BCT_assertEqual;
	_low setVariable ["bcombat_move_to_cover_checktime", time];
	[_low, _lowShooter] call _sendClosePass;
	[!([_low] call bcombat_fnc_has_task), "Throttled posture cannot dispatch movement"] call BCT_assertTrue;
	private _stay = _low getVariable ["bcombat_evasive_cover", []];
	[_stay param [0, ""], "stay", "standing unit by low cover should choose posture in place"] call BCT_assertEqual;
	[_stay param [4, ""], "Down", "low barrier should require a prone posture"] call BCT_assertEqual;
	[_low getVariable ["bcombat_stance", ""], "Down", "the incoming reaction should use the protective posture"] call BCT_assertEqual;
	[(_stay param [6, 0]) >= time + bcombat_evasive_duck_hold - 0.1, "the protective posture should outlast the 1 s decision cache"] call BCT_assertTrue;
};

// Between rounds, suppression recovery must not raise the soldier to fire over the barrier
// as soon as the decision cache expires.
private _cacheExpiry = (_low getVariable ["bcombat_evasive_cover", []]) param [3, 0];
[{ time > _cacheExpiry + 0.1 }, 3, 0.05] call BCT_waitUntil;
isNil {
	private _between = [_low, time + 10, time + 20, time + 30] call bcombat_fnc_stance_set;
	[_between in ["Down", ""], format ["low-barrier posture should hold between close passes (got %1)", _between]] call BCT_assertTrue;
};

// A prone soldier already ordered to crouch is re-ordered down by the next pass,
// even though its body is still in the wanted stance.
[[{ stance _low == "PRONE" }, 6, 0.05] call BCT_waitUntil, "low-barrier soldier should reach prone"] call BCT_assertTrue;
isNil {
	[_low, _lowShooter] call _sendClosePass;
	// As suppression recovery issues it: the order and bCombat's record of it.
	_low setUnitPosWeak "Middle";
	_low setVariable ["bcombat_stance", "Middle"];
	[toUpper (unitPos _low), "MIDDLE", "fixture: a crouch order should be pending"] call BCT_assertEqual;
	[[_low, time + 10, time + 20, time + 30] call bcombat_fnc_stance_set, "Down", "a pending crouch should be corrected while close fire continues"] call BCT_assertEqual;
	_low setUnitPosWeak "Down";
	_low setVariable ["bcombat_stance", "Down"];
};

// Once close fire pauses, normal suppression posture resumes (here, a crouch to fire over the barrier).
private _holdUntil = (_low getVariable ["bcombat_evasive_cover", []]) param [6, 0];
[{ time > _holdUntil + 0.1 }, bcombat_evasive_duck_hold + 2, 0.05] call BCT_waitUntil;
isNil {
	private _after = [_low, time + 10, time + 20, time + 30] call bcombat_fnc_stance_set;
	[_after != "Down", format ["posture hold should end after a pause in close fire (got %1)", _after]] call BCT_assertTrue;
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

// A positive long run stays available under either setting.
private _house = createVehicle ["Land_Cargo_House_V1_F", [6178, 6500, 0], [], 0, "CAN_COLLIDE"];
_hitTarget setPosATL [6160, 6500, 0];
_shooter setPosATL [6160, 6580, 0];
_hitTarget reveal [_shooter, 4];
bcombat_cover_radius = [0, 25];
isNil {
	bcombat_allow_smoke_grenades = true;
	_hitTarget addMagazine "SmokeShell";
	_hitTarget setVariable ["bcombat_suppression_level",100];
	_hitTarget setVariable ["bcombat_move_to_cover_checktime",-10];
	[_hitTarget,_shooter] call _sendClosePass;
	[[_hitTarget] call bcombat_fnc_task_get_name,"bcombat_fnc_task_move_to_cover","long move wins with smoke carried"] call BCT_assertEqual;
	[_hitTarget] call bcombat_fnc_task_clear;
	bcombat_allow_smoke_grenades = false;
	_hitTarget setVariable ["bcombat_move_to_cover_checktime", -10];
	[_hitTarget, _shooter] call _sendClosePass;
	[[_hitTarget] call bcombat_fnc_task_get_name, "bcombat_fnc_task_move_to_cover", "without smoke, the longer move should still be available"] call BCT_assertEqual;
	[_hitTarget] call bcombat_fnc_task_clear;
};

// Stay behind the same wall. A follower can give the order back to his leader.
private _savedBody = bcombat_dev_body;
private _savedMode = bcombat_cover_mode;
private _spot = [6099, 6498.8, 0];
_sheltered disableAI "PATH";
_sheltered setPosATL [6104, 6493.8, 0];
_shooter setPosATL [6100, 6519, 0];
private _man = (group _sheltered) createUnit ["B_Soldier_F", _spot, [], 0, "NONE"];
_units pushBack _man;
removeAllWeapons _man;
_man allowDamage false;
_man allowFleeing 0;
_man disableAI "AUTOCOMBAT";
_man disableAI "PATH";
[[_man, 8] call BCT_waitUnitInit, "Stay follower ready"] call BCT_assertTrue;
_man reveal [_shooter, 4];
private _stayHere = {
	_man setVariable ["bcombat_move_to_cover_checktime", -10];
	[_man, _shooter, true, true, [], "hit"] call bcombat_fnc_evasive_cover
};
private _noHold = {
	[call _stayHere, "stay", _this + " still screened"] call BCT_assertEqual;
	[[_man, "move"] call bcombat_fnc_owner_holds, _this + " no claim"] call BCT_assertFalse;
};
isNil {
	_man setPosATL _spot;
	_man enableAI "PATH";
	bcombat_dev_body = false;
	"Body off" call _noHold;
	[(_man getVariable ["bcombat_cover_meta", []]) param [1, objNull], _wall, "Body off records the screen"] call BCT_assertEqual;
	bcombat_dev_body = true;
	bcombat_cover_mode = 0;
	"Leader only" call _noHold;
	bcombat_cover_mode = 1;
	_man setVariable ["bcombat_move_to_cover_checktime", time + 1];
	[[_man, _shooter, true, true, [], "hit"] call bcombat_fnc_evasive_cover, "stay", "Stay can win during the movement cooldown"] call BCT_assertEqual;
	[[_man, "move"] call bcombat_fnc_owner_holds, "Cooldown still bars a new claim"] call BCT_assertFalse;
	_man disableAI "PATH";
	"PATH locked" call _noHold;
	_man enableAI "PATH";
	_man forceSpeed 0;
	"Mission speed" call _noHold;
	_man forceSpeed -1;
	[_sheltered, _spot] call bcombat_fnc_cover_blacklist_add;
	"Spot reserved" call _noHold;
	[_sheltered] call bcombat_fnc_cover_blacklist_release;
	[call _stayHere, "stay", "Stay wins with Body on"] call BCT_assertEqual;
	private _hold = [_man] call bcombat_fnc_cover_hold;
	[count _hold, 9, "Stay begins the full hold immediately"] call BCT_assertEqual;
	if (count _hold == 9) then {
		[_hold select 0, _sheltered, "Anchor is the leader"] call BCT_assertEqual;
		[(_hold select 1) distance2D _spot < 0.1 && { [_man] call bcombat_fnc_cover_at_hold }, "Anchor spot and landing"] call BCT_assertTrue;
		[_hold select 3, time + ([_man] call bcombat_fnc_cover_quiet_window), 0.01, "Quiet window"] call BCT_assertNear;
		[_hold select 4, time + bcombat_cover_hold_max_anchor, 0.01, "Ordinary cap"] call BCT_assertNear;
		[_hold select 6, _shooter, "The threat"] call BCT_assertEqual;
		[[_man] call bcombat_fnc_cover_owns_stop, "Arrival owns STOP"] call BCT_assertTrue;
		[[_man] call bcombat_fnc_has_task || { [_man] call bcombat_fnc_cover_moving }, "No travel"] call BCT_assertFalse;
		[((_man getVariable ["bcombat_corner", createHashMap]) getOrDefault ["hold", []]) isEqualRef _hold, "Corner asked for this hold"] call BCT_assertTrue;
		[_man, time + 1, time + 9] call bcombat_fnc_cover_hold_begin;
		call _stayHere;
		[([_man] call bcombat_fnc_cover_hold) isEqualRef _hold && { _hold select 4 == time + 9 }, "Another hit cannot renew it"] call BCT_assertTrue;
	};
};
[[{ currentCommand _man == "STOP" }, 2] call BCT_waitUntil, "Stay stops him"] call BCT_assertTrue;
isNil {
	[_man, time, time] call bcombat_fnc_cover_hold_begin;
	[_man] call bcombat_fnc_task_rejoin;
	[[_man, "move"] call bcombat_fnc_owner_holds, "Expired Stay gives him back"] call BCT_assertFalse;
	[isNil { _man getVariable "bcombat_corner" }, "Release ends the corner"] call BCT_assertTrue;
};
[[{ currentCommand _man != "STOP" }, 3] call BCT_waitUntil, "Rejoin clears the STOP"] call BCT_assertTrue;
doStop _man;
[[{ currentCommand _man == "STOP" }, 2] call BCT_waitUntil, "Mission STOP ready"] call BCT_assertTrue;
isNil {
	_man setPosATL _spot;
	"Mission STOP" call _noHold;
	[currentCommand _man, "STOP", "Mission STOP stands"] call BCT_assertEqual;
};
// A settled personal Move is the return order, with the shorter cap. The leader has no formation anchor.
private _to = [6102, 6460, 0];
_sheltered enableAI "PATH";
_sheltered setPosATL [6102, 6498.8, 0];
_sheltered reveal [_shooter, 4];
_sheltered doMove _to;
private _plannedMove = {
	currentCommand _sheltered == "MOVE" && { (expectedDestination _sheltered select 1) == "LEADER PLANNED" }
		&& { (expectedDestination _sheltered select 0) distance2D _to < 0.2 }
};
[[{ call _plannedMove }, 4, 0.01] call BCT_waitUntil, "Personal order ready"] call BCT_assertTrue;
isNil {
	_sheltered setVariable ["bcombat_move_to_cover_checktime", -10];
	[[_sheltered, _shooter, false] call bcombat_fnc_evasive_cover, "stay", "A Stay on an ordered leg"] call BCT_assertEqual;
	private _hold = [_sheltered] call bcombat_fnc_cover_hold;
	[isNull (_hold param [0, objNull]) && { (_hold param [2, [0,0,0]]) distance2D _to < 0.2 }, "Remember the personal order"] call BCT_assertTrue;
	[_hold param [4, -1], time + bcombat_cover_hold_max_prior, 0.01, "Shorter cap for an ordered leg"] call BCT_assertNear;
};
[[{ currentCommand _sheltered == "STOP" }, 3] call BCT_waitUntil, "The order waits under STOP"] call BCT_assertTrue;
[_sheltered, true] call bcombat_fnc_task_rejoin;
[[{ call _plannedMove }, 4] call BCT_waitUntil, "The same personal Move resumes"] call BCT_assertTrue;
bcombat_cover_mode = _savedMode;
bcombat_dev_body = _savedBody;

bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
bcombat_cover_radius = _savedRadius;
[_units + [_hitTarget]] call BCT_cleanup;
{ deleteVehicle _x; } forEach [_wall, _barrier, _house];
