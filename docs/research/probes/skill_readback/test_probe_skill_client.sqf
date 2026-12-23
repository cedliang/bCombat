// Needs --hc. bCombat's normal skill on the machine that owns the soldier.
//   A  Is the second application of a setSkill local to the client? The echo pattern again, with the server's frames
//      stretched to 0.25 s, longer than the frames the pattern watches.
//   B  Twelve soldiers on the server and twelve on the client, each suppressed once by a script and left to recover.
//      Nobody else writes a skill, so any change of the normal skill is bCombat's own doing.
//   C  Twelve soldiers written to on every frame up to their transfer: does an old owner's write reach the new owner
//      after he has taken over?
private _hc = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 8, 0.25] call BCT_waitUntil;
if (!_hc) exitWith { ["HC1 not connected"] call BCT_skip };
private _owner = owner HC1;
private _say = { diag_log text ("[BCOMBAT_TEST] INFO " + _this) };

// A
BCT_seHC = nil;
private _slow = addMissionEventHandler ["EachFrame", { private _t = diag_tickTime + 0.25; for "_i" from 0 to 1e6 do { if (diag_tickTime > _t) exitWith {} } }];
[[], {
	BCT_seHC = [[2000, 3000, 0], 6, ["one write", "frames 0 1"]] call compile preprocessFileLineNumbers "tests\skill_echo.sqf";
	publicVariableServer "BCT_seHC";
}] remoteExec ["spawn", _owner];
private _f0 = diag_frameNo;
private _t0 = diag_tickTime;
[[{ !isNil "BCT_seHC" }, 90, 0.5] call BCT_waitUntil, "the client reported A"] call BCT_assertTrue;
format ["slow server fps=%1", ((diag_frameNo - _f0) / (diag_tickTime - _t0)) toFixed 1] call _say;
removeMissionEventHandler ["EachFrame", _slow];
if (!isNil "BCT_seHC") then {
	format ["echo client fps=%1", (BCT_seHC select 0) toFixed 1] call _say;
	{ format ["echo client %1", _x] call _say } forEach (BCT_seHC select 1);
};

// B
BCT_skRecover = {
	params ["_base"];
	private _units = [];
	for "_i" from 0 to 11 do {
		private _u = (createGroup [west, true]) createUnit ["B_Soldier_F", _base vectorAdd [10 * _i, 0, 0], [], 0, "NONE"];
		_u allowDamage false;
		{ _u disableAI _x } forEach ["MOVE", "TARGET", "AUTOTARGET", "AUTOCOMBAT", "FSM"];
		_units pushBack _u;
	};
	private _until = diag_tickTime + 10;
	waitUntil { _units findIf { !(_x getVariable ["bcombat_init_done", false]) } < 0 || { diag_tickTime > _until } };
	sleep 4;
	private _row = { _units apply { [_x getVariable ["bcombat_suppression_level", -1], (_x skill "aimingAccuracy") toFixed 3,
		(_x getVariable ["bcombat_skill_ac", -1]) toFixed 3, (_x getVariable ["bcombat_skill_sd", -1]) toFixed 3] } };
	private _rows = [["before", call _row]];
	// 5, 10, 15 ... 60 points, about what one to a dozen close rounds add.
	isNil { { [_x, 1, 5 * (_forEachIndex + 1), time + 1, time + 2, time + 3, objNull] call bcombat_fnc_fsm_trigger } forEach _units };
	{ sleep _x; _rows pushBack [format ["+%1 s", _x], call _row] } forEach [1, 2, 7, 20];
	isNil { { [_x] call bcombat_fnc_suppression_end } forEach _units };
	sleep 1;
	_rows pushBack ["ended", call _row];
	{ deleteVehicle _x } forEach _units;
	_rows
};
{ format ["recover server %1", _x] call _say } forEach ([[2000, 2000, 0]] call BCT_skRecover);
BCT_skRows = nil;
[[BCT_skRecover], { BCT_skRows = [[2000, 3000, 0]] call (_this select 0); publicVariableServer "BCT_skRows" }] remoteExec ["spawn", _owner];
[[{ !isNil "BCT_skRows" }, 90, 0.5] call BCT_waitUntil, "the client reported B"] call BCT_assertTrue;
if (!isNil "BCT_skRows") then { { format ["recover client %1", _x] call _say } forEach BCT_skRows };

// C
BCT_skMove = [];
for "_i" from 0 to 11 do {
	private _u = (createGroup [west, true]) createUnit ["B_Soldier_F", [2000 + 10 * _i, 4000, 0], [], 0, "NONE"];
	_u allowDamage false;
	{ _u disableAI _x } forEach ["MOVE", "TARGET", "AUTOTARGET", "AUTOCOMBAT", "FSM"];
	BCT_skMove pushBack _u;
};
{ [_x, 8] call BCT_waitUnitInit } forEach BCT_skMove;
sleep 1;
BCT_skTrace = nil;
[[BCT_skMove], {
	params ["_units"];
	BCT_skT = _units apply { [] };
	BCT_skU = _units;
	private _ef = addMissionEventHandler ["EachFrame", {
		{
			private _t = BCT_skT select _forEachIndex;
			if (local _x && { count _t < 60 }) then { _t pushBack [(_x skill "aimingAccuracy") toFixed 3, (_x getVariable ["bcombat_skill_ac", -1]) toFixed 3] };
		} forEach BCT_skU;
	}];
	sleep 14;
	removeMissionEventHandler ["EachFrame", _ef];
	BCT_skTrace = BCT_skT apply {
		// Only the frames where something changed.
		private _out = [];
		private _last = [];
		{ if !(_x isEqualTo _last) then { _out pushBack ([_forEachIndex] + _x); _last = _x } } forEach _x;
		_out
	};
	BCT_skEnd = _units apply { [(_x skill "aimingAccuracy") toFixed 3, (_x getVariable ["bcombat_skill_ac", -1]) toFixed 3] };
	publicVariableServer "BCT_skEnd";
	publicVariableServer "BCT_skTrace";
}] remoteExec ["spawn", _owner];
sleep 1;
BCT_skN = 0;
private _busy = addMissionEventHandler ["EachFrame", {
	BCT_skN = BCT_skN + 1;
	{ if (local _x) then { [_x, 20 + (BCT_skN % 40)] call bcombat_fnc_suppression_apply_skills } } forEach BCT_skMove;
}];
sleep 0.5;
isNil { { group _x setGroupOwner (owner HC1) } forEach BCT_skMove };
sleep 3;
removeMissionEventHandler ["EachFrame", _busy];
[[{ !isNil "BCT_skTrace" }, 30, 0.5] call BCT_waitUntil, "the client reported C"] call BCT_assertTrue;
if (!isNil "BCT_skTrace") then {
	{ format ["transfer %1 end=%2 frames=%3", _forEachIndex, BCT_skEnd select _forEachIndex, _x] call _say } forEach BCT_skTrace;
};
{ deleteVehicle _x } forEach BCT_skMove;
