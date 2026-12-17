[-1] call compile preprocessFileLineNumbers "tests\opening_fixture.sqf";

// The fire task owns its pending plan even before the first scheduled
// statement. Losing mission eligibility there must retire the plan.
private _u = [west,[1300,5300,0]] call BCT_spawnUnit;
private _e = [east,[1300,5380,0]] call BCT_spawnUnit;
{ _x disableAI "PATH"; _x allowDamage false; (group _x) setCombatMode "BLUE"; } forEach [_u,_e];
[[_u,8] call BCT_waitUnitInit,"pending look actor initialised"] call BCT_assertTrue;
private _handle = scriptNull;
isNil {
	(group _u) setCombatMode "YELLOW";
	_u setUnitCombatMode "YELLOW";
	private _plan = ["Up","Middle",ATLToASL [1300,5380,1.5],[_u] call bcombat_fnc_order_snapshot,group _u call bcombat_fnc_group_get_waypoint];
	[[_u,"bcombat_fnc_task_fire",bcombat_task_prio_initiative,[_e,1,_plan]] call bcombat_fnc_task_set,"pending look admitted"] call BCT_assertTrue;
	_handle = (_u getVariable ["bcombat_task",[]]) param [0,scriptNull];
	_u setCaptive true;
};
[[{ scriptDone _handle },3] call BCT_waitUntil,"ineligible pending look ends"] call BCT_assertTrue;
[isNil { _u getVariable "bcombat_fire_state" } && { isNil { _u getVariable "bcombat_peek_stance" } },
	"cancelled startup retires the pending look"] call BCT_assertTrue;
[[_u,_e]] call BCT_cleanup;
