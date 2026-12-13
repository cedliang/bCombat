call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
bcombat_allow_investigate = false;
private _all = [];
private _cases = [];
{
	private _base = [1100 + 3200*_forEachIndex,3130,0];
	private _pair = [_base,_x] call BCT_screened;
	_all append _pair;
	_pair params ["_u","_e"];
	_u disableAI "MOVE";
	_u setSkill 1;
	(group _u) setCombatMode "BLUE";
	[_e,objNull,_base vectorAdd [0,60,0],150,1,"gunshot"] call bcombat_fnc_soundalert;
	private _alert = _u getVariable ["bcombat_alert",[]];
	diag_log text format ["equal sound range=%1 alert=%2 knowledge=%3",_x,_alert,_u targetKnowledge _e];
	[_alert param [0,0],10,"same sound gain"] call BCT_assertEqual;
	[_alert param [3,[]],[],"unseen sound has no actor anchor"] call BCT_assertEqual;
	[(_u targetKnowledge _e) select 0,"no knowledge granted by anonymous sound"] call BCT_assertFalse;
	[_u,_e] call bcombat_fnc_reveal;
	[(_u targetKnowledge _e) select 1,"screened danger cannot confirm contact"] call BCT_assertFalse;
	_e setPosATL (_base vectorAdd [0,75,0]);
	_u reveal [_e,4];
	_cases pushBack [_u,_e,_base];
} forEach [52,68];
sleep 2;
{
	_x params ["_u","_e","_base"];
	_e setPosATL (_base vectorAdd [0,[70,90] select _forEachIndex,0]);
	[_u,_e] call bcombat_fnc_try_cqb_radar;
	diag_log text format ["screen %1 lock=%2 candidates=%3 raw=%4",_forEachIndex,_u getVariable ["bcombat_cqb_lock",false],
		[_u,75] call bcombat_fnc_targets,_u targetKnowledge _e];
} forEach _cases;
sleep 1;
{
	_x params ["_u","_e","_base"];
	[[_u,_e] call bcombat_fnc_is_visible,"hidden pair"] call BCT_assertFalse;
	[isNull assignedTarget _u,"screened actor remains unassigned"] call BCT_assertTrue;
	_e setPosATL (_base vectorAdd [0,12,0]);
	[[{[_u,_e] call bcombat_fnc_is_visible && {(_u targetKnowledge _e) select 2 > 0}},8] call BCT_waitUntil,
		"new opening gives personal sight"] call BCT_assertTrue;
} forEach _cases;
[_all] call BCT_cleanup;
call BCT_endEvidence;
