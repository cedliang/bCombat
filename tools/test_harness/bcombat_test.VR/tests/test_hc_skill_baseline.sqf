// A soldier's normal aiming accuracy and spotting distance off the server and across owners.
//   The cases N1 to N5 and M1 to M4 of skill_baseline_fixture.sqf, run on the Headless Client for its own soldiers.
//   T1  soldiers written to in neighbouring frames up to the moment they go to the client: it starts from the same normal
//       skill, keeps it through a suppression of its own, and the server gets it back
//   T2  a mission changes the skill on the client in the middle of that suppression: the server takes the change over
//   T3  both hand-overs happen while the old owner writes a lowered skill on every frame: the new owner still holds the
//       normal skill after his own next write, so no late write of the old owner passed for a change by the mission
if !([{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 10, 0.2] call BCT_waitUntil) exitWith {
	["HC1 not connected"] call BCT_skip;
};
private _owner = owner HC1;
BCT_sbReply = nil;
[[], {
	BCT_sbReply = [[6000, 125, 0]] call compile preprocessFileLineNumbers "tests\skill_baseline_fixture.sqf";
	publicVariableServer "BCT_sbReply";
}] remoteExec ["spawn", _owner];
[[{ !isNil "BCT_sbReply" }, 90, 0.2] call BCT_waitUntil, "the client reported its cases"] call BCT_assertTrue;
if (!isNil "BCT_sbReply") then {
	[count BCT_sbReply > 20, format ["the client ran its cases (%1 checks)", count BCT_sbReply]] call BCT_assertTrue;
	{
		_x params ["_case", "_passed", "_detail"];
		[_passed, format ["client %1: %2", _case, _detail]] call BCT_assertTrue;
	} forEach BCT_sbReply;
};
BCT_sbReply = nil;

private _units = [];
for "_i" from 0 to 5 do {
	private _u = [west, [6000 + 12 * _i, 60, 0]] call BCT_spawnUnit;
	_u allowDamage false;
	(group _u) setCombatMode "BLUE";
	{ _u disableAI _x } forEach ["MOVE", "TARGET", "AUTOTARGET", "AUTOCOMBAT", "FSM"];
	_units pushBack _u;
};
{ [[_x] call BCT_waitUnitInit, "soldier initialized"] call BCT_assertTrue; } forEach _units;
{ _x setSkill ["aimingAccuracy", 0.62]; _x setSkill ["spotDistance", 0.74]; } forEach _units;
sleep 0.5;
isNil { { [_x, 0] call bcombat_fnc_suppression_apply_skills } forEach _units; };
private _normal = { params ["_u"]; [_u getVariable ["bcombat_skill_ac", -1], _u getVariable ["bcombat_skill_sd", -1]] };
private _isNear = { params ["_got", "_want", "_tol"]; abs ((_got select 0) - (_want select 0)) <= _tol && { abs ((_got select 1) - (_want select 1)) <= _tol } };
{ [[[_x] call _normal, [0.62, 0.74], 0.0001] call _isNear, format ["T1: normal before the hand-over %1", [_x] call _normal]] call BCT_assertTrue; } forEach _units;

BCT_sbMove = _units;
BCT_sbLeft = 6;
private _ef = addMissionEventHandler ["EachFrame", {
	if (BCT_sbLeft < 0) exitWith {};
	{ if (local _x) then { [_x, 1, 12, time + 1, time + 2, time + 3, objNull] call bcombat_fnc_fsm_trigger; }; } forEach BCT_sbMove;
	if (BCT_sbLeft == 0) then { { (group _x) setGroupOwner (owner HC1); } forEach BCT_sbMove; };
	BCT_sbLeft = BCT_sbLeft - 1;
}];
[[{ BCT_sbLeft < 0 && { _units findIf { local _x } < 0 } }, 10, 0.1] call BCT_waitUntil, "handed over"] call BCT_assertTrue;
removeMissionEventHandler ["EachFrame", _ef];

BCT_sbReply = nil;
[[_units], {
	params ["_units"];
	private _until = diag_tickTime + 10;
	waitUntil { _units findIf { !(local _x) || { !(_x getVariable ["bcombat_init_done", false]) } } < 0 || { diag_tickTime > _until } };
	private _normal = { _units apply { [_x getVariable ["bcombat_skill_ac", -1], _x getVariable ["bcombat_skill_sd", -1]] } };
	private _first = call _normal;
	sleep 1;
	isNil { { [_x, 0] call bcombat_fnc_suppression_apply_skills } forEach _units; };
	private _rested = call _normal;
	private _skill = _units apply { [_x skill "aimingAccuracy", _x skill "spotDistance"] };
	isNil { { [_x, 1, 40, time + 1, time + 2, time + 3, objNull] call bcombat_fnc_fsm_trigger; } forEach _units; };
	sleep 1.4;
	// The mission's change, on the last two soldiers.
	isNil { { _x setSkill ["aimingAccuracy", 0.45]; _x setSkill ["spotDistance", 0.88]; } forEach (_units select [4, 2]); };
	sleep 3;
	BCT_sbReply = [_first, _rested, _skill, call _normal];
	publicVariableServer "BCT_sbReply";
}] remoteExec ["spawn", _owner];
[[{ !isNil "BCT_sbReply" }, 30, 0.2] call BCT_waitUntil, "the client reported the hand-over"] call BCT_assertTrue;
if (!isNil "BCT_sbReply") then {
	BCT_sbReply params ["_first", "_rested", "_skill", "_after"];
	{ [[_x, [0.62, 0.74], 0.0001] call _isNear, format ["T1: normal on arrival at the client %1", _x]] call BCT_assertTrue; } forEach _first;
	{ [[_x, [0.62, 0.74], 0.0001] call _isNear, format ["T1, T3: normal a second and a write later %1", _x]] call BCT_assertTrue; } forEach _rested;
	{ [[_x, [0.62, 0.74], 0.0045] call _isNear, format ["T1: skill a second after arrival %1", _x]] call BCT_assertTrue; } forEach _skill;
	{
		private _want = [[0.62, 0.74], [0.45, 0.88]] select (_forEachIndex > 3);
		[[_x, _want, 0.0021] call _isNear, format ["%1: normal after a suppression on the client %2, expected %3", ["T1", "T2"] select (_forEachIndex > 3), _x, _want]] call BCT_assertTrue;
	} forEach _after;
};
BCT_sbReply = nil;

// The client writes on every frame until it loses them.
[[_units], {
	BCT_sbMove = _this select 0;
	BCT_sbWrites = 0;
	BCT_sbEf = addMissionEventHandler ["EachFrame", {
		{ if (local _x) then { [_x, 1, 12, time + 1, time + 2, time + 3, objNull] call bcombat_fnc_fsm_trigger; BCT_sbWrites = BCT_sbWrites + 1; }; } forEach BCT_sbMove;
	}];
}] remoteExec ["call", _owner];
sleep 0.5;
{ (group _x) setGroupOwner 2; } forEach _units;
[[{ _units findIf { !(local _x) || { !(_x getVariable ["bcombat_init_done", false]) } } < 0 }, 10, 0.1] call BCT_waitUntil, "handed back"] call BCT_assertTrue;
sleep 1;
BCT_sbReply = nil;
[[], {
	removeMissionEventHandler ["EachFrame", BCT_sbEf];
	BCT_sbReply = BCT_sbWrites;
	publicVariableServer "BCT_sbReply";
}] remoteExec ["call", _owner];
[{ !isNil "BCT_sbReply" }, 10, 0.1] call BCT_waitUntil;
[!isNil "BCT_sbReply" && { BCT_sbReply >= 30 }, format ["T3: the client wrote up to the hand-over, %1 times", if (isNil "BCT_sbReply") then { -1 } else { BCT_sbReply }]] call BCT_assertTrue;
BCT_sbReply = nil;
isNil { { [_x, 0] call bcombat_fnc_suppression_apply_skills } forEach _units; };
sleep 0.5;
{
	private _want = [[0.62, 0.74], [0.45, 0.88]] select (_forEachIndex > 3);
	private _case = ["T1", "T2"] select (_forEachIndex > 3);
	[[[_x] call _normal, _want, 0.0021] call _isNear, format ["%1, T3: normal back on the server %2, expected %3", _case, [_x] call _normal, _want]] call BCT_assertTrue;
	private _skill = [_x skill "aimingAccuracy", _x skill "spotDistance"];
	[[_skill, _want, 0.0045] call _isNear, format ["%1: skill back on the server %2, expected %3", _case, _skill, _want]] call BCT_assertTrue;
} forEach _units;
[_units] call BCT_cleanup;
BCT_sbMove = nil;
BCT_sbLeft = nil;
