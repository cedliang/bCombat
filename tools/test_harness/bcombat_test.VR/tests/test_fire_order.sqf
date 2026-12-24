// bCombat's own fire task must leave nothing behind that outranks a hold-fire order. Each lane has a rifleman and a
// passive, invulnerable enemy in plain view at 100 m. The real task runs until he has fired. Then:
//   A  his group is told to hold fire (BLUE) while the task still runs
//   B  only he is told to hold fire. His leader and his group stay YELLOW
//   C  the task has ended, and hold fire comes a second later
//   D  the mission locks FIREWEAPON, gives hold fire, and lifts the lock again
//   E  a squadmate blocks his lane, the task ends, and the line-of-fire watch gives up six seconds later and hands
//      him his weapon back. Then comes hold fire, and the squadmate steps out of the lane
//   F  hold fire, and in the same breath the mission's own doFire at the same enemy. bCombat must leave it alone
//   G  the same with the mission's own doFire at another enemy
// F and G must fire on, the others must not fire at all.
private _safety = bcombat_allow_lof_safety;
bcombat_allow_lof_safety = true;
private _all = [];
private _lanes = [];
{
	_x params ["_label", "_squad"];
	private _at = [1500 + 450 * _forEachIndex, 7560, 0];
	private _grp = createGroup [west, true];
	private _leader = objNull;
	if (_squad) then {
		_leader = _grp createUnit ["B_Soldier_F", _at vectorAdd [6, -4, 0], [], 0, "CAN_COLLIDE"];
		removeAllWeapons _leader;
		_leader disableAI "ALL";
		_all pushBack _leader;
	};
	private _unit = _grp createUnit ["B_Soldier_F", _at, [], 0, "CAN_COLLIDE"];
	if (_squad) then { _grp selectLeader _leader; };
	private _enemies = [[0, 100, 0], [30, 100, 0]] select [0, [1, 2] select (_label == "G")] apply {
		private _e = [east, _at vectorAdd _x] call BCT_spawnUnit;
		removeAllWeapons _e;
		_e disableAI "ALL";
		_e setUnitPos "UP";
		_e allowDamage false;
		_e
	};
	_unit allowDamage false;
	{ _unit disableAI _x } forEach ["PATH", "AUTOCOMBAT"];
	_unit setUnitPos "UP";
	_unit setDir 0;
	_grp setBehaviour "AWARE";
	_grp setCombatMode "BLUE";
	_unit setVariable ["BCT_shots", 0];
	_unit addEventHandler ["FiredMan", { params ["_u"]; _u setVariable ["BCT_shots", (_u getVariable "BCT_shots") + 1]; }];
	_all append ([_unit] + _enemies);
	_lanes pushBack [_label, _unit, _enemies];
} forEach [["A", false], ["B", true], ["C", false], ["D", false], ["E", false], ["F", false], ["G", false]];

{ [[_x select 1] call BCT_waitUnitInit, format ["%1: rifleman should initialize", _x select 0]] call BCT_assertTrue; } forEach _lanes;

private _hold = {
	params ["_label", "_unit"];
	if (_label == "B") then { _unit setUnitCombatMode "BLUE"; } else { (group _unit) setCombatMode "BLUE"; };
};
private _task = {
	params ["_unit", "_enemy"];
	[_unit, "bcombat_fnc_task_fire", bcombat_task_prio_hit_return_fire, [_enemy, 2]] call bcombat_fnc_task_set
};
{
	_x params ["_label", "_unit", "_enemies"];
	(group _unit) setCombatMode "YELLOW";
	(group _unit) reveal [_enemies select 0, 4];
	[_unit, _enemies select 0] call _task;
} forEach _lanes;

// Every lane is played in its own script, so that a slow start of one does not eat the time of another.
private _scripts = _lanes apply {
	[_x, _hold, _task] spawn {
		params ["_lane", "_hold", "_task"];
		_lane params ["_label", "_unit", "_enemies"];
		private _enemy = _enemies select 0;
		private _until = diag_tickTime + 12;
		waitUntil {
			sleep 0.05;
			if !([_unit] call bcombat_fnc_has_task) then { [_unit, _enemy] call _task; };
			(_unit getVariable "BCT_shots") >= 2 || { diag_tickTime > _until }
		};
		_unit setVariable ["BCT_before", _unit getVariable "BCT_shots"];
		// His task runs at the moment that counts.
		if !([_unit] call bcombat_fnc_has_task) then { [_unit, _enemy] call _task; };
		private _friend = objNull;
		if (_label == "E") then {
			// The line-of-fire watch holds his fire only during a direct engagement, at an enemy he still sees past the friend.
			[{
				if !([_unit] call bcombat_fnc_has_task) then { [_unit, _enemy] call _task; };
				private _state = _unit getVariable ["bcombat_fire_state", createHashMap];
				_state set ["engageUntil", time + 5];
				_state getOrDefault ["directActive", false]
			}, 3, 0.05] call BCT_waitUntil;
			_friend = (createGroup [west, true]) createUnit ["B_Soldier_F", (getPosATL _unit) vectorAdd [0.35, 3, 0], [], 0, "CAN_COLLIDE"];
			_friend disableAI "ALL";
			_friend allowDamage false;
			_friend setUnitPos "UP";
			_unit setVariable ["BCT_friend", _friend];
			_unit setVariable ["BCT_blocked", [{ _unit getVariable ["bcombat_lof_blocked", false] }, 2, 0.05] call BCT_waitUntil];
		};
		if (_label in ["C", "E"]) then {
			// A new task of bCombat's own would open fire again before hold fire comes. Allow none.
			private _quiet = time + 1;
			private _latest = time + 9;
			waitUntil {
				if ([_unit] call bcombat_fnc_has_task) then { [_unit] call bcombat_fnc_task_clear; };
				sleep 0.05;
				(time > _quiet && { _unit checkAIFeature "FIREWEAPON" }) || { time > _latest }
			};
		};
		if (_label == "D") then { _unit disableAI "FIREWEAPON"; sleep 0.5; };
		isNil {
			[_label, _unit] call _hold;
			if (_label in ["F", "G"]) then { _unit doFire (_enemies select -1); };
		};
		// The round he is already squeezing off.
		sleep 1;
		if (_label == "D") then { sleep 1.5; _unit enableAI "FIREWEAPON"; };
		if (_label == "E") then { _friend setPosATL [(getPosATL _unit select 0) + 60, (getPosATL _unit select 1) - 60, 0]; };
		_unit setVariable ["BCT_atHold", _unit getVariable "BCT_shots"];
		private _end = time + 9;
		waitUntil { [_label, _unit] call _hold; sleep 0.2; time > _end };
		_unit setVariable ["BCT_after", (_unit getVariable "BCT_shots") - (_unit getVariable "BCT_atHold")];
	}
};
[{ _scripts findIf { !scriptDone _x } < 0 }, 45, 0.2] call BCT_waitUntil;

{
	_x params ["_label", "_unit"];
	private _after = _unit getVariable ["BCT_after", -1];
	[(_unit getVariable ["BCT_before", 0]) >= 2, format ["%1: he should fire while he may", _label]] call BCT_assertTrue;
	if (_label in ["F", "G"]) then {
		[_after >= 3, format ["%1: the mission's own order to fire should stand, rounds=%2", _label, _after]] call BCT_assertTrue;
	} else {
		[_after, 0, format ["%1: rounds fired after hold fire", _label]] call BCT_assertEqual;
		[_unit checkAIFeature "FIREWEAPON", format ["%1: FIREWEAPON should be back on", _label]] call BCT_assertTrue;
	};
	if (_label == "E") then {
		[_unit getVariable ["BCT_blocked", false], "E: the squadmate should block the lane"] call BCT_assertTrue;
		_all pushBack (_unit getVariable ["BCT_friend", objNull]);
	};
} forEach _lanes;
{ terminate _x } forEach _scripts;
[_all] call BCT_cleanup;
bcombat_allow_lof_safety = _safety;
