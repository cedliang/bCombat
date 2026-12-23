// Needs --hc. Can a write by a soldier's old owner arrive after the new owner has taken over and written his own?
// The old owner writes a different lowered skill on every frame until he loses the soldier. The new owner writes the
// normal skill once, when he gains him, and then watches every frame for four seconds. A lowered value read after that
// is a late write of the old owner. Both ways, with either machine slowed.
// In the "silent" rows bCombat is off on the new owner, so he writes nothing. They show whether the old owner's last
// writes reach the new one at all, and whether the value still moves after the hand-over.
private _hc = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 8, 0.25] call BCT_waitUntil;
if (!_hc) exitWith { ["HC1 not connected"] call BCT_skip };
private _owner = owner HC1;
private _units = [];
for "_i" from 0 to 11 do {
	private _u = (createGroup [west, true]) createUnit ["B_Soldier_F", [2000 + 10 * _i, 4000, 0], [], 0, "NONE"];
	_u allowDamage false;
	{ _u disableAI _x } forEach ["MOVE", "TARGET", "AUTOTARGET", "AUTOCOMBAT", "FSM"];
	_units pushBack _u;
};
{ [_x, 8] call BCT_waitUnitInit } forEach _units;

[[_units], {
	params ["_units"];
	BCT_hoU = _units;
	BCT_hoBurn = 0;
	BCT_hoOld = false;
	BCT_hoNew = false;
	BCT_hoN = 0;
	BCT_hoRows = [];
	BCT_hoLast = _units apply { -1 };
	addMissionEventHandler ["EachFrame", {
		if (BCT_hoBurn > 0) then { private _t = diag_tickTime + BCT_hoBurn; for "_i" from 0 to 1e6 do { if (diag_tickTime > _t) exitWith {} } };
		BCT_hoN = BCT_hoN + 1;
		{
			if (local _x) then {
				if (BCT_hoOld) then { [_x, 20 + ((BCT_hoN + _forEachIndex) % 40)] call bcombat_fnc_suppression_apply_skills; BCT_hoLast set [_forEachIndex, _x skill "aimingAccuracy"] };
				if (BCT_hoNew) then {
					private _r = BCT_hoRows select _forEachIndex;
					if (_r isEqualTo []) then { _r append [diag_tickTime, 0, 0, -1, -1, -1, -1, 0, 0] };
					_r params ["_since", "_reads", "_off", "_last"];
					private _ac = _x skill "aimingAccuracy";
					if (_reads > 0 && { abs (_ac - (_r select 6)) > 0.0045 }) then { _r set [7, (_r select 7) + 1]; _r set [8, diag_tickTime - _since]; };
					_r set [6, _ac];
					_r set [1, _reads + 1];
					if (_ac < 0.49) then { _r set [2, _off + 1]; _r set [3, diag_tickTime - _since]; };
					_r set [4, _x getVariable ["bcombat_skill_ac", -1]];
				};
			};
		} forEach BCT_hoU;
	}];
}] remoteExec ["call", 0];
sleep 2;

private _tell = {
	params ["_who", "_name", "_value"];
	[[_name, _value], { missionNamespace setVariable _this }] remoteExec ["call", _who];
};
{
	_x params ["_speed", "_server", "_client", ["_silent", false]];
	{
		_x params ["_way", "_from", "_to"];
		private _all = [];
		for "_round" from 1 to 3 do {
			{ if (groupOwner group _x != _from) then { (group _x) setGroupOwner _from; }; } forEach _units;
			[{ _units findIf { owner _x != _from } < 0 }, 10, 0.1] call BCT_waitUntil;
			sleep 4;
			// Every round starts from a clean normal skill, whatever the last one left behind.
			[[_units], {
				params ["_units"];
				{
					private _orig = +(_x getVariable "bcombat_skill_orig");
					_orig set [0, 0.5]; _orig set [3, 0.5];
					_x setVariable ["bcombat_skill_orig", _orig, true];
					_x setVariable ["bcombat_skill_applied", nil];
					_x setVariable ["bcombat_skill_ac", 0.5];
					_x setVariable ["bcombat_skill_sd", 0.5];
					[_x, 0] call bcombat_fnc_suppression_apply_skills;
				} forEach _units;
			}] remoteExec ["call", _from];
			sleep 1;
			[2, "BCT_hoBurn", _server] call _tell;
			[_owner, "BCT_hoBurn", _client] call _tell;
			[_to, "BCT_hoRows", _units apply { [] }] call _tell;
			[_to, "BCT_hoNew", true] call _tell;
			if (_silent) then { [_to, "bcombat_enable", false] call _tell; };
			[_from, "BCT_hoOld", true] call _tell;
			sleep 2;
			isNil { { (group _x) setGroupOwner _to } forEach _units };
			sleep 5;
			[_from, "BCT_hoOld", false] call _tell;
			[_to, "BCT_hoNew", false] call _tell;
			BCT_hoGot = nil;
			[[], {
				{ (BCT_hoRows select _forEachIndex) set [5, _x skill "aimingAccuracy"] } forEach BCT_hoU;
				BCT_hoGot = BCT_hoRows;
				publicVariableServer "BCT_hoGot";
			}] remoteExec ["call", _to];
			[{ !isNil "BCT_hoGot" }, 10, 0.1] call BCT_waitUntil;
			BCT_hoSent = nil;
			[[], { BCT_hoSent = BCT_hoLast; publicVariableServer "BCT_hoSent" }] remoteExec ["call", _from];
			[{ !isNil "BCT_hoSent" }, 10, 0.1] call BCT_waitUntil;
			if (!isNil "BCT_hoSent" && { !isNil "BCT_hoGot" }) then { { _x set [9, BCT_hoSent select _forEachIndex] } forEach BCT_hoGot; };
			[_to, "bcombat_enable", true] call _tell;
			[2, "BCT_hoBurn", 0] call _tell;
			[_owner, "BCT_hoBurn", 0] call _tell;
			if (!isNil "BCT_hoGot") then { _all append (BCT_hoGot select { count _x > 5 }) };
		};
		private _late = _all select { _x select 2 > 0 };
		private _lost = _all select { _x select 4 < 0.49 };
		private _stuck = _all select { _x select 5 < 0.49 };
		private _times = _late apply { _x select 3 };
		private _reads = 0;
		{ _reads = _reads + (_x select 1) } forEach _all;
		if (_silent) then {
			private _moved = _all select { _x select 7 > 0 };
			private _when = _moved apply { _x select 8 };
			diag_log text format ["[BCOMBAT_TEST] INFO handover silent %1 %2: soldiers %3, arrived with a lowered value %4, ended on the old owner's last value %5, value moved after the hand-over %6, last at up to %7 s, first six [last written, ended on, moves] %8",
				_way, _speed, count _all, { _x select 2 > 0 } count _all, { abs ((_x select 5) - (_x select 9)) <= 0.0045 } count _all, count _moved,
				if (_when isEqualTo []) then { 0 } else { (selectMax _when) toFixed 3 }, (_all select [0, 6]) apply { [(_x select 9) toFixed 3, (_x select 5) toFixed 3, _x select 7] }];
			continue;
		};
		diag_log text format ["[BCOMBAT_TEST] INFO handover %1 %2: soldiers %3, reads %4, late write seen %5, last seen after up to %6 s, normal skill lost %7, skill still low %8, lost values %9",
			_way, _speed, count _all, _reads, count _late, if (_times isEqualTo []) then { 0 } else { (selectMax _times) toFixed 3 }, count _lost, count _stuck, (_lost select [0, 6]) apply { (_x select 4) toFixed 3 }];
	} forEach [["server to client", 2, _owner], ["client to server", _owner, 2]];
} forEach [["both fast", 0, 0], ["server 10 fps", 0.1, 0], ["client 10 fps", 0, 0.1], ["both 10 fps", 0.1, 0.1],
	["both fast", 0, 0, true], ["both 10 fps", 0.1, 0.1, true]];
[_units] call BCT_cleanup;
