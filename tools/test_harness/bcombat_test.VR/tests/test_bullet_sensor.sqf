// Live contract test (roadmap B1): the Suppressed EH is the only bullet sensor. A live near miss reaches
// bullet_incoming with a measured pass distance; danger Cause 9 (DCBulletClose) is ignored; a call without a
// distance does nothing.

private _origDegradationDist = bcombat_degradation_distance;
private _origDangerMaxDist = bcombat_danger_max_distance;
BCT_c9_origProcessDangerQueue = bcombat_fnc_process_danger_queue;

// Enable detail range on headless server (no human players in VR).
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_danger_max_distance = 1250;

private _target = [west, [2600, 2000, 0], "B_Soldier_F"] call BCT_spawnUnit;
private _shooter = [east, [2600, 2035, 0], "O_Soldier_F"] call BCT_spawnUnit;

// Pacify both units immediately before waiting for init so they cannot engage/kill each other.
removeAllWeapons _target;
_target disableAI "MOVE";
_target disableAI "TARGET";
_target disableAI "AUTOTARGET";
(group _target) setCombatMode "BLUE";
_target setUnitPos "UP";
_target allowDamage false;
_target allowFleeing 0;

_shooter disableAI "MOVE";
_shooter disableAI "TARGET";
_shooter disableAI "AUTOTARGET";
(group _shooter) setCombatMode "BLUE";
_shooter setUnitPos "UP";
_shooter allowDamage false;
_shooter allowFleeing 0;

private _initTarget = [_target, 8] call BCT_waitUnitInit;
private _initShooter = [_shooter, 8] call BCT_waitUnitInit;
[_initTarget && _initShooter, "both Cause-9 test units should initialize"] call BCT_assertTrue;
[[_target] call bcombat_fnc_is_active, "Cause-9 target unit should be active"] call BCT_assertTrue;

BCT_c9_hitCount = 0;
_target addEventHandler ["Hit", {
	BCT_c9_hitCount = BCT_c9_hitCount + 1;
}];

// Spy on bcombat_fnc_process_danger_queue as a pure pass-through before reveal so all causes are visible.
BCT_c9_target = _target;
BCT_c9_cause9Events = [];
BCT_c9_allCauses = [];
BCT_c9_preRevealCauses = [];
BCT_c9_inBurst = false;
BCT_c9_origIncoming = bcombat_fnc_bullet_incoming;
BCT_c9_incomingProx = [];
bcombat_fnc_bullet_incoming = {
	if (BCT_c9_inBurst && { (_this select 0) == BCT_c9_target }) then { BCT_c9_incomingProx pushBack (_this param [3, -1]); };
	_this call BCT_c9_origIncoming
};
bcombat_fnc_process_danger_queue = {
	params ["_unit", "_queue"];
	if (_unit == BCT_c9_target) then {
		{
			private _cause = _x select 0;
			if (BCT_c9_inBurst) then {
				BCT_c9_allCauses pushBack _cause;
				if (_cause == 9) then {
					BCT_c9_cause9Events pushBack _x;
				};
			} else {
				BCT_c9_preRevealCauses pushBack _cause;
			};
		} forEach _queue;
	};
	_this call BCT_c9_origProcessDangerQueue
};

// Reveal shooter and wait for initial Cause-0 contact to flush before opening the burst window.
_target reveal [_shooter, 4];
[{ count BCT_c9_preRevealCauses > 0 }, 2.5, 0.05] call BCT_waitUntil;
sleep 0.15;

_target setVariable ["bcombat_suppression_level", 0];
_target setVariable ["bcombat_suppression_penalty", 0];
_target setVariable ["bcombat_suppression_event", 0];
_target setVariable ["bcombat_suppression_time", -999];
BCT_c9_inBurst = true;

// Configure shooter to fire near-miss rifle shots ~0.8m east of target at chest height.
_shooter disableAI "MOVE";
_shooter disableAI "TARGET";
_shooter disableAI "AUTOTARGET";
(group _shooter) setCombatMode "BLUE";
_shooter setUnitPos "UP";
_shooter setBehaviour "COMBAT";

private _aimPos = [2601.0, 1990, 1.3];
_shooter setDir (_shooter getDir _aimPos);
_shooter doWatch _aimPos;

BCT_c9_shotsFired = 0;
BCT_c9_bullets = [];
BCT_c9_minBulletDist = 9999;
BCT_c9_lastBulletVel = [];
private _efId = addMissionEventHandler ["EachFrame", {
	private _targetPos = aimPos BCT_c9_target;
	{
		if (!isNull _x) then {
			private _d = (getPosASL _x) distance _targetPos;
			if (_d < BCT_c9_minBulletDist) then {
				BCT_c9_minBulletDist = _d;
			};
		};
	} forEach BCT_c9_bullets;
}];

_shooter addEventHandler ["Fired", {
	params ["_unit", "_weapon", "_muzzle", "_mode", "_ammo", "_magazine", "_projectile"];
	BCT_c9_shotsFired = BCT_c9_shotsFired + 1;
	if (!isNull _projectile) then {
		BCT_c9_bullets pushBack _projectile;
		BCT_c9_lastBulletVel = velocity _projectile;
	};
}];

private _weapon = primaryWeapon _shooter;
private _mode = (getArray (configFile >> "CfgWeapons" >> _weapon >> "modes")) param [0, "Single"];
if (_mode == "this") then {
	_mode = _weapon;
};

// Wait for posture/aim settle before firing.
sleep 1.0;
private _aimed = [{
	private _dirToAim = vectorNormalized ((ATLToASL _aimPos) vectorDiff (eyePos _shooter));
	(_dirToAim vectorCos (_shooter weaponDirection _weapon)) > 0.99
}, 2.0, 0.1] call BCT_waitUntil;

private _fireStartTime = time;
private _peakSuppression = 0;

for "_i" from 1 to 10 do {
	_shooter forceWeaponFire [_weapon, _mode];
	sleep 0.25;
	private _curLvl = _target getVariable ["bcombat_suppression_level", 0];
	if (_curLvl > _peakSuppression) then {
		_peakSuppression = _curLvl;
	};
	if (
		count BCT_c9_incomingProx > 0
		&& { (_target getVariable ["bcombat_suppression_time", -999]) > _fireStartTime }
		&& { _peakSuppression > 0 }
	) exitWith {};
};

if !(
	count BCT_c9_incomingProx > 0
	&& { (_target getVariable ["bcombat_suppression_time", -999]) > _fireStartTime }
	&& { _peakSuppression > 0 }
) then {
	[{
		private _curLvl = _target getVariable ["bcombat_suppression_level", 0];
		if (_curLvl > _peakSuppression) then {
			_peakSuppression = _curLvl;
		};
		count BCT_c9_incomingProx > 0
			&& { (_target getVariable ["bcombat_suppression_time", -999]) > _fireStartTime }
			&& { _peakSuppression > 0 }
	}, 1.5, 0.05] call BCT_waitUntil;
};

removeMissionEventHandler ["EachFrame", _efId];

private _supTimeAfterBurst = _target getVariable ["bcombat_suppression_time", -999];
diag_log format [
	"[BCOMBAT_TEST] INFO test_bullet_sensor aimed=%1 shotsFired=%2 cause9Count=%3 preCauses=%4 allCauses=%5 hitCount=%6 peakSuppression=%7 suppressionTime=%8 fireStartTime=%9 minBulletDist=%10 fsmDanger=%11 beh=%12 weaponDir=%13 vel=%14 passes=%15",
	_aimed, BCT_c9_shotsFired, count BCT_c9_cause9Events, BCT_c9_preRevealCauses, BCT_c9_allCauses, BCT_c9_hitCount, _peakSuppression, _supTimeAfterBurst, _fireStartTime, BCT_c9_minBulletDist, getText (configOf _target >> "fsmDanger"), behaviour _target, _shooter weaponDirection _weapon, BCT_c9_lastBulletVel, BCT_c9_incomingProx
];

[BCT_c9_shotsFired > 0, format ["shooter should fire rounds (got %1)", BCT_c9_shotsFired]] call BCT_assertTrue;
[BCT_c9_hitCount, 0, "near-miss shots should not hit target"] call BCT_assertEqual;
[count BCT_c9_incomingProx > 0, format ["the Suppressed EH should deliver the near miss to bullet_incoming (causes=%1)", BCT_c9_allCauses]] call BCT_assertTrue;
[(BCT_c9_incomingProx findIf { _x < 0 }) < 0, format ["every pass should carry a measured distance, none from Cause 9 (passes=%1)", BCT_c9_incomingProx]] call BCT_assertTrue;
[_supTimeAfterBurst > _fireStartTime, format ["bcombat_suppression_time should update after fireStartTime (%1 > %2)", _supTimeAfterBurst, _fireStartTime]] call BCT_assertTrue;
[_peakSuppression > 0, format ["suppression level should elevate above 0 (peak=%1)", _peakSuppression]] call BCT_assertTrue;

// Policy Subtest A: a measured pass is not gated by bcombat_danger_max_distance (a round passing within metres
// is local whatever the shooter's distance).
_target setVariable ["bcombat_suppression_time", -999];
_target setVariable ["bcombat_suppression_level", 0];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_danger_max_distance = 5;
isNil { [_target, _shooter, getPosATL _shooter, 1] call bcombat_fnc_bullet_incoming; };
[(_target getVariable ["bcombat_suppression_level", 0]) > 0, "a measured pass should bypass bcombat_danger_max_distance"] call BCT_assertTrue;

// Policy Subtest B: Cause 9 is ignored, in detail range too (roadmap B1).
_target setVariable ["bcombat_suppression_time", -999];
_target setVariable ["bcombat_suppression_level", 0];
[_target, [[9, getPosATL _shooter, time + 5, _shooter]]] call bcombat_fnc_process_danger_queue;
sleep 0.4;
[_target getVariable ["bcombat_suppression_time", -999], -999, "Cause 9 should not open a bullet window"] call BCT_assertEqual;
[_target getVariable ["bcombat_suppression_level", 0], 0, "Cause 9 should not raise suppression"] call BCT_assertEqual;

// Policy Subtest C: a measured pass outside detail range does nothing.
bcombat_degradation_distance = 1250;
bcombat_player_positions_until = -1;
isNil { [_target, _shooter, getPosATL _shooter, 1] call bcombat_fnc_bullet_incoming; };
[_target getVariable ["bcombat_suppression_time", -999], -999, "a pass out of detail range should not open a bullet window"] call BCT_assertEqual;

// Policy Subtest D: a call without a measured distance does nothing.
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
isNil { [_target, _shooter, getPosATL _shooter] call bcombat_fnc_bullet_incoming; };
[_target getVariable ["bcombat_suppression_time", -999], -999, "a call without a pass distance should be ignored"] call BCT_assertEqual;
[_target getVariable ["bcombat_suppression_level", 0], 0, "a call without a pass distance should not raise suppression"] call BCT_assertEqual;

[isNil "bdetect_fnc_init", "bdetect_fnc_init should be nil after retiring bDetect"] call BCT_assertTrue;
[isNil "bdetect_enable", "bdetect_enable should be nil after retiring bDetect"] call BCT_assertTrue;
[isNil "bdetect_fnc_benchmark", "bdetect_fnc_benchmark should be nil after retiring bDetect"] call BCT_assertTrue;
[isNil "bcombat_ballistics_native_handler", "bcombat_ballistics_native_handler should be nil after retiring bDetect"] call BCT_assertTrue;

// Restore globals and clean up.
bcombat_fnc_process_danger_queue = BCT_c9_origProcessDangerQueue;
bcombat_fnc_bullet_incoming = BCT_c9_origIncoming;
BCT_c9_origIncoming = nil;
BCT_c9_incomingProx = nil;
bcombat_degradation_distance = _origDegradationDist;
bcombat_danger_max_distance = _origDangerMaxDist;
bcombat_player_positions_until = -1;

BCT_c9_origProcessDangerQueue = nil;
BCT_c9_target = nil;
BCT_c9_cause9Events = nil;
BCT_c9_allCauses = nil;
BCT_c9_preRevealCauses = nil;
BCT_c9_inBurst = nil;
BCT_c9_hitCount = nil;
BCT_c9_shotsFired = nil;
BCT_c9_bullets = nil;
BCT_c9_minBulletDist = nil;
BCT_c9_lastBulletVel = nil;

[[_target, _shooter]] call BCT_cleanup;
