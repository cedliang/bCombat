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
[isNil {_ordered getVariable "bcombat_debug_last_move"},"chase must yield to mission Move"] call BCT_assertTrue;
call (BCT_evidenceSaved select 0);
sleep 3;
diag_log text format ["after sweep order %1 physical %2",expectedDestination _ordered,getPosATL _ordered vectorDiff _start];
[isNil {_ordered getVariable "bcombat_debug_last_move"},"sweep must preserve Move"] call BCT_assertTrue;
[((expectedDestination _ordered) select 0) distance2D _move < 2,"west order survives sweep"] call BCT_assertTrue;
private _stop = (_cases select 1) select 0;
doStop _stop;
[[{ currentCommand _stop == "STOP" },3] call BCT_waitUntil,"stop delivered"] call BCT_assertTrue;
[[_stop] call bcombat_fnc_can_search,"no voluntary search under STOP"] call BCT_assertFalse;
// This Move is still unplanned, with a different (or sentinel) point readable.
private _fresh = [west,[3750,2070,0]] call BCT_spawnUnit;
[_fresh] call BCT_waitUnitInit;
(group _fresh) setBehaviour "COMBAT";
private _south = _fresh getPos [42,180];
isNil {
	_fresh doMove _south;
	[_fresh] call bcombat_fnc_unstuck_unit;
};
[[{ currentCommand _fresh == "MOVE" && {((expectedDestination _fresh) select 0) distance2D _south < 2}
	&& {_fresh distance2D _south < 41} },8] call BCT_waitUntil,"fresh order should progress through recovery check"] call BCT_assertTrue;
[_all + [_fresh]] call BCT_cleanup;
call BCT_endEvidence;
