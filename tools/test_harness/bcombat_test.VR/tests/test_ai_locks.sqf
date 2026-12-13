// bCombat respects disableAI "HEARING" and the group-level ignoreTarget.
private _base = [8200, 8200, 0];
private _listener = [east, _base] call BCT_spawnUnit;
private _shooter = [west, _base vectorAdd [0, 120, 0]] call BCT_spawnUnit;
private _units = [_listener, _shooter];
{ _x allowDamage false; _x disableAI "MOVE"; _x disableAI "FIREWEAPON"; } forEach _units;
[_listener] call BCT_waitUnitInit;
[_shooter] call BCT_waitUnitInit;

// 1. HEARING: a deaf leader gets nothing from a gunshot alert; a hearing one does.
private _savedHearing = bcombat_fnc_hearing_leader;
private _savedInvestigate = bcombat_allow_investigate;
bcombat_allow_investigate = false;
BCT_locksHeard = [];
bcombat_fnc_hearing_leader = { BCT_locksHeard pushBack (_this select 0); 0 };

_listener disableAI "HEARING";
[_shooter, objNull, getPosATL _shooter, 300] call bcombat_fnc_soundalert;
[_listener in BCT_locksHeard, "a leader with HEARING disabled should not react to a gunshot alert"] call BCT_assertFalse;

_listener enableAI "HEARING";
[_shooter, objNull, getPosATL _shooter, 300] call bcombat_fnc_soundalert;
[_listener in BCT_locksHeard, "a leader with HEARING enabled should react to a gunshot alert"] call BCT_assertTrue;

bcombat_fnc_hearing_leader = _savedHearing;
bcombat_allow_investigate = _savedInvestigate;

// 2. ignoreTarget: no fire or throw task, no standalone suppression and no reveal at an ignored target.
// FIREWEAPON back on, so the ignore order is the only reason left to refuse.
_listener enableAI "FIREWEAPON";
_listener reveal [_shooter, 4];
sleep 0.5;
[[_listener, _shooter] call bcombat_fnc_is_target_ignored, "a revealed target should not read as ignored"] call BCT_assertFalse;

(group _listener) ignoreTarget [_shooter, true];
sleep 0.5;
[[_listener, _shooter] call bcombat_fnc_is_target_ignored, "ignoreTarget should read as ignored"] call BCT_assertTrue;
[
	[_listener, "bcombat_fnc_task_fire", bcombat_task_prio_hit_return_fire, [_shooter, 2]] call bcombat_fnc_task_set,
	"task_set should refuse a fire task at an ignored target"
] call BCT_assertFalse;
[
	[_listener, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_shooter, "frag", ""]] call bcombat_fnc_task_set,
	"task_set should refuse a throw at an ignored target"
] call BCT_assertFalse;
[[_listener, _shooter, 5] call bcombat_fnc_suppress, "suppress should refuse an ignored target"] call BCT_assertFalse;

[[_listener,_shooter] call bcombat_fnc_suppress_burst_owned,"ignore retires an already admitted burst"] call BCT_assertFalse;

private _savedAllowReveal = bcombat_allow_reveal;
bcombat_allow_reveal = true;
[_listener, _shooter] call bcombat_fnc_reveal;
sleep 0.5;
[_listener knowsAbout _shooter, 0, "reveal should leave an ignored target unknown"] call BCT_assertEqual;
bcombat_allow_reveal = _savedAllowReveal;

// Lifting the order lets the soldier engage again.
(group _listener) ignoreTarget [_shooter, false];
_listener reveal [_shooter, 4];
sleep 0.5;
[[_listener, _shooter] call bcombat_fnc_is_target_ignored, "a lifted ignoreTarget should no longer read as ignored"] call BCT_assertFalse;
[
	[_listener, "bcombat_fnc_task_fire", bcombat_task_prio_hit_return_fire, [_shooter, 2]] call bcombat_fnc_task_set,
	"task_set should accept a fire task once the target is no longer ignored"
] call BCT_assertTrue;
[_listener] call bcombat_fnc_task_clear;

// Inject ignore after acceptance but before the scheduled issuer runs.
call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
private _pair = [[3550,2670,0]] call BCT_screened;
_pair params ["_observer","_subject"];
_observer enableAI "FIREWEAPON";
{
	_x params ["_fn","_priority","_args"];
	private _admitted = false;
	isNil {
		(group _observer) ignoreTarget [_subject,false];
		_admitted = [_observer,_fn,_priority,_args] call bcombat_fnc_task_set;
		(group _observer) ignoreTarget [_subject,true];
	};
	[_admitted,format ["%1 accepted before veto",_fn]] call BCT_assertTrue;
	[[{!([_observer] call bcombat_fnc_has_task)},1.5,0.02] call BCT_waitUntil,"late veto releases promptly"] call BCT_assertTrue;
	[isNil {_observer getVariable "bcombat_debug_last_move"},"no ignored peek"] call BCT_assertTrue;
	[isNil {_observer getVariable "bcombat_throw_override"},"no ignored throw"] call BCT_assertTrue;
	[getForcedSpeed _observer,-1,"no retained speed hold"] call BCT_assertEqual;
	[_observer] call bcombat_fnc_task_clear;
} forEach [
	["bcombat_fnc_task_peek",bcombat_task_prio_initiative,[_observer getPos [4,90],_subject,"Middle",eyePos _subject]],
	["bcombat_fnc_task_throw",bcombat_task_prio_throw,[_subject,"frag",""]],
	["bcombat_fnc_task_fire",bcombat_task_prio_hit_return_fire,[_subject,2]]
];
call BCT_endEvidence;
[_units + _pair] call BCT_cleanup;
