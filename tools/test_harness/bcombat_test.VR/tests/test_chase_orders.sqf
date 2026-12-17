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
	[isNil {_u getVariable "bcombat_debug_last_move"},"scripted knowledge alone cannot launch pursuit"] call BCT_assertTrue;
	_u setVariable ["bcombat_last_sight",[_e,group _u,time,eyePos _e,1,false]];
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
[(_stop getVariable ["bcombat_debug_last_move",[]]) param [0,""],"chase","free observer issued"] call BCT_assertEqual;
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
// Replay the last guard, changing only the screened actor and current report.
// Suppress movement between cases by issuing and inspecting in one frame.
private _pair = [[3250,2770,0]] call BCT_screened;
_pair params ["_observer","_actor"];
_observer reveal [_actor,4];
_observer doTarget _actor;
[[{assignedTarget _observer == _actor && {_observer findNearestEnemy _observer == _actor}},4] call BCT_waitUntil,"replay assignment"] call BCT_assertTrue;
private _goal = [3250,2804,0];
private _point = ATLToASL _goal;
// Hold the remembered position fixed. A position watch (including clearing
// one) must not remove either a matching or a superseding assignment.
_observer enableAI "FIREWEAPON";
isNil {
	private _read = bcombat_fnc_get_target_knowledge;
	bcombat_fnc_get_target_knowledge = { [true,2,1,_point] };
	private _state = createHashMapFromArray [["enemy",_actor],["mode",2]];
	[_observer,_state,0] call bcombat_fnc_task_fire_engage;
	[assignedTarget _observer,_actor,"hidden fallback respects the current assignment"] call BCT_assertEqual;
	[[_observer,_actor,0.1] call bcombat_fnc_suppress,"matching assignment allows a safe remembered burst"] call BCT_assertTrue;
	[assignedTarget _observer,_actor,"hidden burst respects the current assignment"] call BCT_assertEqual;
	[_observer] call bcombat_fnc_lof_retire_suppress;
	[_observer,_ordered] call bcombat_fnc_lof_cancel_fire_order;
	[assignedTarget _observer,_actor,"old cleanup respects a replacement assignment"] call BCT_assertEqual;
	bcombat_fnc_get_target_knowledge = _read;
};
_observer disableAI "FIREWEAPON";
private _order = [_observer] call bcombat_fnc_order_snapshot;
isNil {
	private _stamp = time;
	private _slot = [_actor,group _observer,_stamp,_point,1,false];
	_observer setVariable ["bcombat_last_sight",_slot];
	{
		_actor setPosATL [3250,2770+_x,0];
		_observer reveal [_actor,4];
		[[_observer,_actor,_slot,time] call bcombat_fnc_chase_point,_goal,"no hidden range or boost feedback"] call BCT_assertEqual;
		[_observer,getPosATL _actor,_actor,_order,_stamp] call bcombat_fnc_move_team;
		[isNil {_observer getVariable "bcombat_debug_last_move"},"forged destination rejected"] call BCT_assertTrue;
	} forEach [90,75,110,60];
	[_observer,_goal,_actor,_order,_stamp-1] call bcombat_fnc_move_team;
	[_slot select 5,"stale dispatch cannot spend a newer observation"] call BCT_assertFalse;
	_observer setVariable ["bcombat_fire_time",time];
	[_observer,_goal,_actor,_order,_stamp] call bcombat_fnc_move_team;
	[_slot select 5,"a recent shot defers pursuit without spending the sight"] call BCT_assertFalse;
	_observer setVariable ["bcombat_fire_time",time-3.1];
	[[_observer,_actor] call bcombat_fnc_chase_allowed,"search can resume after a quiet interval"] call BCT_assertTrue;
	_observer setUnitCombatMode "GREEN";
	[_observer,_goal,_actor,_order,_stamp] call bcombat_fnc_move_team;
	[_slot select 5,"unit hold fire veto"] call BCT_assertFalse;
	_observer setUnitCombatMode "YELLOW";
	_observer doMove [3200,2770,0];
	[_observer,_goal,_actor,_order,_stamp] call bcombat_fnc_move_team;
	[isNil {_observer getVariable "bcombat_debug_last_move"},"replacement at dispatch"] call BCT_assertTrue;
};
// Successful last-guard replays, using independent observers so the previous
// order cannot contaminate the next trial. Different hidden reports, same XY.
{
	private _base = [1020+3200*(_forEachIndex mod 2),4530+2600*floor (_forEachIndex/2),0];
	private _lane = [_base,_x] call BCT_screened;
	_lane params ["_u","_e"];
	_u reveal [_e,4];
	_u doTarget _e;
	[[{assignedTarget _u == _e && {_u findNearestEnemy _u == _e}},4] call BCT_waitUntil,"matched fork assignment"] call BCT_assertTrue;
	private _fixed = _base vectorAdd [0,34,0];
	isNil {
		private _near = [_e,group _u,time-0.1,ATLToASL ((getPosATL _u) vectorAdd [0,2,0]),1,false];
		_u setVariable ["bcombat_last_sight",_near];
		[_u,_e] call bcombat_fnc_try_chase_target;
		[_near select 5,"visited sight retired"] call BCT_assertTrue;
		[isNil {_u getVariable "bcombat_debug_last_move"},"no move to visited point"] call BCT_assertTrue;
		private _sample = [_e,group _u,time,ATLToASL _fixed,1,false];
		_u setVariable ["bcombat_last_sight",_sample];
		[_u,_fixed,_e,[_u] call bcombat_fnc_order_snapshot,time] call bcombat_fnc_move_team;
		[_sample select 5,"actual dispatch spends new observation"] call BCT_assertTrue;
		private _origin = _u getVariable ["bcombat_search_move",createHashMap];
		[_origin getOrDefault ["issuer",""],"chase","pursuit records the actual issuer"] call BCT_assertEqual;
		[_origin getOrDefault ["source",objNull],_e,"same observed target"] call BCT_assertEqual;
		[_origin getOrDefault ["observed",-1],_sample select 2,"preserve original sight time"] call BCT_assertEqual;
		[_origin getOrDefault ["point",[]],_fixed,"preserve the issued point"] call BCT_assertEqual;
		[(_u getVariable ["bcombat_debug_last_move",[]]) param [0,""],"chase","fixed destination issued"] call BCT_assertEqual;
	};
	[[{((expectedDestination _u) select 0) distance2D _fixed < 2},3] call BCT_waitUntil,"engine plans the remembered point"] call BCT_assertTrue;
	[_lane] call BCT_cleanup;
} forEach [55,110,75,90];
[_all + [_fresh] + _pair] call BCT_cleanup;
call BCT_endEvidence;
