// The soldier's normal skill on the machine that runs this file and owns the soldiers. test_skill_baseline runs it on the
// server, test_hc_skill_baseline on a Headless Client. Returns one row per check: [case, passed, detail].
//
//   N1  three danger events in three neighbouring frames: the normal skill stays
//   N2  a maintenance pass, an event and another event in neighbouring frames, and two events in one frame before a third
//   N3  a scheduled caller that the busy scheduler cuts off at any statement, while events arrive every frame
//   N4  suppressed once and left to recover: the normal skill stays at every level on the way, and full skill returns
//   N5  N1, then a Zeus takeover and release: full skill during the takeover, normal skill unchanged after a new event
//   M1  a mission lowers aim and raises spotting on a calm soldier: both become normal
//   M2  the same in the middle of a suppression, between two recovery steps: both become normal, and he recovers to them
//   M3  a mission raises aim and lowers spotting in the middle of a suppression
//   M4  N1 after M2: the mission's skill stays normal
//
// "Normal" is what bCombat restores (bcombat_skill_ac, bcombat_skill_sd) and publishes for the next owner
// (bcombat_skill_orig). A client's skill comes back from the server rounded to a step of 1/254, so a mission's value may be
// adopted up to 0.002 off there.
params [["_base", [0, 0, 0]]];

private _rows = [];
private _check = { params ["_case", "_passed", ["_detail", ""]]; _rows pushBack [_case, _passed, _detail]; };
private _frames = { params ["_n"]; private _f = diag_frameNo + _n; waitUntil { diag_frameNo >= _f }; };
// Long enough for the engine to hand every write back.
private _settle = { if (isServer) then { [5] call _frames } else { sleep 0.6 } };

BCT_sbUnits = [];
private _spawn = {
	private _u = (createGroup [west, true]) createUnit ["B_Soldier_F", _base vectorAdd [12 * count BCT_sbUnits, 0, 0], [], 0, "NONE"];
	_u allowDamage false;
	(group _u) setCombatMode "BLUE";
	{ _u disableAI _x } forEach ["MOVE", "TARGET", "AUTOTARGET", "AUTOCOMBAT", "FSM"];
	// The mission's own skill, set before bCombat first looks at him.
	_u setSkill ["aimingAccuracy", 0.62];
	_u setSkill ["spotDistance", 0.74];
	BCT_sbUnits pushBack _u;
	_u
};
private _names = ["N1", "N2", "N2b", "N3", "N4a", "N4b", "N4c", "N4d", "N5", "M1", "M2", "M3"];
private _soldiers = createHashMap;
{ _soldiers set [_x, call _spawn]; } forEach _names;
private _deadline = diag_tickTime + 10;
waitUntil { BCT_sbUnits findIf { !(_x getVariable ["bcombat_init_done", false]) } < 0 || { diag_tickTime > _deadline } };
call _settle;
// The fixture starts from a normal skill bCombat holds exactly, whatever the engine did with the writes above.
isNil {
	{
		_x setVariable ["bcombat_skill_applied", nil];
		_x setVariable ["bcombat_skill_ac", 0.62];
		_x setVariable ["bcombat_skill_sd", 0.74];
		private _orig = +(_x getVariable "bcombat_skill_orig");
		_orig set [bcombat_skill_subskills find "aimingAccuracy", 0.62];
		_orig set [bcombat_skill_subskills find "spotDistance", 0.74];
		_x setVariable ["bcombat_skill_orig", _orig, true];
		[_x, 0] call bcombat_fnc_suppression_apply_skills;
	} forEach BCT_sbUnits;
};
call _settle;

private _normal = {
	params ["_u"];
	private _orig = _u getVariable ["bcombat_skill_orig", []];
	[_u getVariable ["bcombat_skill_ac", -1], _u getVariable ["bcombat_skill_sd", -1],
		_orig param [bcombat_skill_subskills find "aimingAccuracy", -1], _orig param [bcombat_skill_subskills find "spotDistance", -1]]
};
private _isNormal = {
	params ["_case", "_u", "_ac", "_sd", ["_tol", 0.0001]];
	private _got = [_u] call _normal;
	private _off = false;
	{ if (abs (_x - ([_ac, _sd] select (_forEachIndex mod 2))) > _tol) then { _off = true }; } forEach _got;
	[_case, !_off, format ["normal skill %1, expected %2", _got, [_ac, _sd]]] call _check;
};
private _hasSkill = {
	params ["_case", "_u", "_ac", "_sd"];
	private _tol = [0.0045, 0.001] select isServer;
	private _got = [_u skill "aimingAccuracy", _u skill "spotDistance"];
	[_case, abs ((_got select 0) - _ac) <= _tol && { abs ((_got select 1) - _sd) <= _tol }, format ["skill %1, expected %2", _got, [_ac, _sd]]] call _check;
};

// One step per frame, outside the scheduler, as rounds and hits arrive.
BCT_sbPlan = [];
private _ef = addMissionEventHandler ["EachFrame", { if (BCT_sbPlan isNotEqualTo []) then { call (BCT_sbPlan deleteAt 0) }; }];
private _play = { params ["_plan"]; BCT_sbPlan = +_plan; waitUntil { BCT_sbPlan isEqualTo [] }; };
BCT_sbEvent = { params ["_u", "_penalty"]; [_u, 1, _penalty, time + 1, time + 2, time + 3, objNull] call bcombat_fnc_fsm_trigger; };
private _end = { params ["_u"]; isNil { [_u] call bcombat_fnc_suppression_end; }; call _settle; };

private _u = _soldiers get "N1";
BCT_sbU = _u;
private _burst = [{ [BCT_sbU, 15] call BCT_sbEvent }, { [BCT_sbU, 15] call BCT_sbEvent }, { [BCT_sbU, 15] call BCT_sbEvent }];
[_burst] call _play;
["N1", (_u getVariable ["bcombat_suppression_level", 0]) > 35, format ["level %1 after three events", _u getVariable ["bcombat_suppression_level", 0]]] call _check;
call _settle;
["N1", _u, 0.62, 0.74] call _isNormal;
[_u] call _end;
["N1 recovered", _u, 0.62, 0.74] call _hasSkill;

_u = _soldiers get "N2";
BCT_sbU = _u;
[[
	{ [BCT_sbU, 20] call BCT_sbEvent },
	{ [BCT_sbU, BCT_sbU getVariable ["bcombat_suppression_level", 0]] call bcombat_fnc_suppression_apply_skills },
	{ [BCT_sbU, 15] call BCT_sbEvent },
	{ [BCT_sbU, 15] call BCT_sbEvent }
]] call _play;
call _settle;
["N2", _u, 0.62, 0.74] call _isNormal;
[_u] call _end;
["N2 recovered", _u, 0.62, 0.74] call _hasSkill;

_u = _soldiers get "N2b";
BCT_sbU = _u;
[[
	{ [BCT_sbU, 10] call BCT_sbEvent; [BCT_sbU, 20] call BCT_sbEvent },
	{ [BCT_sbU, 15] call BCT_sbEvent; [BCT_sbU, 10] call BCT_sbEvent },
	{ [BCT_sbU, 15] call BCT_sbEvent }
]] call _play;
call _settle;
["N2 two in a frame", _u, 0.62, 0.74] call _isNormal;

// The scheduler has a few milliseconds a frame. Twelve scripts that never rest use them up, and the caller does a random
// amount of idle work before each call, so its slice ends anywhere.
_u = _soldiers get "N3";
BCT_sbU = _u;
BCT_sbBusy = true;
private _scripts = [[] spawn {
	while { BCT_sbBusy } do {
		for "_i" from 0 to random 3000 do {};
		[BCT_sbU, 10 + random 60] call bcombat_fnc_suppression_apply_skills;
		private _f = diag_frameNo;
		waitUntil { diag_frameNo > _f };
	};
}];
for "_i" from 1 to 12 do {
	_scripts pushBack ([] spawn { while { BCT_sbBusy } do {}; });
};
private _storm = addMissionEventHandler ["EachFrame", { [BCT_sbU, 10 + random 60] call bcombat_fnc_suppression_apply_skills; }];
private _until = diag_tickTime + 2;
waitUntil { diag_tickTime > _until };
BCT_sbBusy = false;
removeMissionEventHandler ["EachFrame", _storm];
waitUntil { _scripts findIf { !scriptDone _x } < 0 };
call _settle;
["N3", _u, 0.62, 0.74] call _isNormal;
[_u] call _end;
["N3 recovered", _u, 0.62, 0.74] call _hasSkill;

private _recovering = ["N4a", "N4b", "N4c", "N4d"] apply { _soldiers get _x };
isNil { { [_x, [10, 25, 45, 80] select _forEachIndex] call BCT_sbEvent } forEach _recovering; };
_until = time + 6;
private _lost = [];
while { time < _until } do {
	{
		if (abs ((_x getVariable ["bcombat_skill_ac", -1]) - 0.62) > 0.0001 || { abs ((_x getVariable ["bcombat_skill_sd", -1]) - 0.74) > 0.0001 }) then {
			_lost pushBackUnique _forEachIndex;
		};
	} forEach _recovering;
	sleep 0.1;
};
["N4", _lost isEqualTo [], format ["%1 of 4 lost it; normal skill now %2", count _lost, _recovering apply { [_x] call _normal }]] call _check;
private _level = (_recovering select 3) getVariable ["bcombat_suppression_level", 0];
["N4", _level > 60 && { _level < 80 }, format ["the hardest hit is part way back, level %1 of 80", _level]] call _check;
{ [_x] call _end; ["N4 recovered", _x, 0.62, 0.74] call _hasSkill; } forEach _recovering;

_u = _soldiers get "N5";
BCT_sbU = _u;
[_burst] call _play;
_u setVariable ["bis_fnc_moduleremotecontrol_owner", _u];
_until = diag_tickTime + 4;
waitUntil { !([_u] call bcombat_fnc_suppression_is_active) || { diag_tickTime > _until } };
call _settle;
["N5 takeover", _u, 0.62, 0.74] call _hasSkill;
_u setVariable ["bis_fnc_moduleremotecontrol_owner", nil];
[_burst] call _play;
call _settle;
["N5 release", _u, 0.62, 0.74] call _isNormal;
[_u] call _end;
["N5 recovered", _u, 0.62, 0.74] call _hasSkill;

private _mission = {
	params ["_u", "_ac", "_sd"];
	isNil { _u setSkill ["aimingAccuracy", _ac]; _u setSkill ["spotDistance", _sd]; };
};
private _adopted = [0.0021, 0.0001] select isServer;

_u = _soldiers get "M1";
[_u, 0.3, 0.9] call _mission;
sleep 0.5;
isNil { [_u, 0] call bcombat_fnc_suppression_apply_skills; };
["M1", _u, 0.3, 0.9, _adopted] call _isNormal;
call _settle;
["M1", _u, 0.3, 0.9] call _hasSkill;

{
	_x params ["_name", "_ac", "_sd"];
	private _u = _soldiers get _name;
	BCT_sbU = _u;
	[[{ [BCT_sbU, 40] call BCT_sbEvent }]] call _play;
	// Just after a recovery step the next one is a second off, so the change stands on its own.
	private _level = _u getVariable ["bcombat_suppression_level", 0];
	private _until = diag_tickTime + 4;
	waitUntil { (_u getVariable ["bcombat_suppression_level", 0]) < _level || { diag_tickTime > _until } };
	sleep 0.3;
	[_u, _ac, _sd] call _mission;
	sleep 2.5;
	private _now = _u getVariable ["bcombat_suppression_level", 0];
	[_name, _now > 0 && { _now < _level }, format ["still suppressed when the change is taken up, level %1 of %2", _now, _level]] call _check;
	[_name, _u, _ac, _sd, _adopted] call _isNormal;
	[_name, (_u skill "aimingAccuracy") < _ac - 0.02 && { (_u skill "spotDistance") < _sd - 0.02 }, format ["still lowered from the new normal: %1 of %2",
		[_u skill "aimingAccuracy", _u skill "spotDistance"], [_ac, _sd]]] call _check;
	[_u] call _end;
	[_name + " recovered", _u, _ac, _sd] call _hasSkill;
} forEach [["M2", 0.45, 0.88], ["M3", 0.83, 0.52]];

_u = _soldiers get "M2";
BCT_sbU = _u;
[_burst] call _play;
call _settle;
["M4", _u, 0.45, 0.88, _adopted] call _isNormal;
[_u] call _end;
["M4 recovered", _u, 0.45, 0.88] call _hasSkill;

removeMissionEventHandler ["EachFrame", _ef];
{ private _g = group _x; deleteVehicle _x; deleteGroup _g; } forEach BCT_sbUnits;
{ missionNamespace setVariable [_x, nil]; } forEach ["BCT_sbUnits", "BCT_sbPlan", "BCT_sbEvent", "BCT_sbU", "BCT_sbBusy"];
_rows
