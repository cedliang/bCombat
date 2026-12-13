call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
private _all = [];
private _cases = [];
{
	private _base = [1800 + 3200*_forEachIndex,2030,0];
	private _pair = [_base] call BCT_screened;
	_all append _pair;
	_pair params ["_u","_e"];
	_u reveal [_e,4];
	_u doTarget _e;
	_cases pushBack [_u,_e,_base];
} forEach [0,1];
sleep 1;
(_cases select 0) params ["_ordered","","_start"];
private _move = _start vectorAdd [-55,0,0];
_ordered doMove _move;
[[{currentCommand _ordered == "MOVE" && {((expectedDestination _ordered) select 0) distance2D _move < 2}},3,0.03] call BCT_waitUntil,
	"competing order planned"] call BCT_assertTrue;
{
	_x params ["_u","_e"];
	[assignedTarget _u == _e && {_u findNearestEnemy _u == _e},"supplied assignment and nearest agree"] call BCT_assertTrue;
	[_u,_e] call bcombat_fnc_try_chase_target;
	diag_log text format ["assigned order %1 command=%2 plan=%3 issue=%4 raw=%5",_forEachIndex,currentCommand _u,expectedDestination _u,
		_u getVariable ["bcombat_debug_last_move",[]],_u targetKnowledge _e];
} forEach _cases;
call (BCT_evidenceSaved select 0);
sleep 3;
diag_log text format ["after sweep order %1 physical %2",expectedDestination _ordered,getPosATL _ordered vectorDiff _start];
[_all] call BCT_cleanup;
call BCT_endEvidence;
