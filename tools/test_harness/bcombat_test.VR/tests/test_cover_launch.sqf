// A replacement order in the scheduler gap wins even before its destination settles.
private _units = [];
{
	private _base = [1530,2600+80*_forEachIndex,0];
	private _u = [west,_base] call BCT_spawnUnit;
	_units pushBack _u;
	[[_u] call BCT_waitUnitInit, "launch fixture"] call BCT_assertTrue;
	private _east = _base vectorAdd [19,0,0];
	isNil {
		private _ok = [_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,[[_east,objNull,0],objNull,"incoming fire"]] call bcombat_fnc_task_set;
		[_ok,"accepted before replacement"] call BCT_assertTrue;
		[_u,_east,25] call bcombat_fnc_cover_blacklist_add;
		switch (_x) do {
			case "west": {
				_u doMove (_base vectorAdd [-50,0,0]);
				private _before = [_u] call bcombat_fnc_order_snapshot;
				_before set [3,[_east,"DoNotPlan"]];
				[[_u,_before,true] call bcombat_fnc_order_intact,"same MOVE string cannot hide a different destination"] call BCT_assertFalse;
			};
			case "stop": { doStop _u; };
			case "lock": { _u disableAI "PATH"; };
		};
	};
} forEach ["west","stop","lock","control"];
_units params ["_west","_stop","_lock","_control"];
[{ (getPosATL _west select 0) < 1527 && { (getPosATL _control select 0) > 1533 } },10,0.1] call BCT_waitUntil;
[(getPosATL _west select 0) < 1527,"mission Move progresses west"] call BCT_assertTrue;
[(getPosATL _control select 0) > 1533,"unchanged order progresses east"] call BCT_assertTrue;
[currentCommand _stop,"STOP","keep mission STOP"] call BCT_assertEqual;
[_lock checkAIFeature "PATH","keep PATH lock"] call BCT_assertFalse;
{
	[[_x,"move"] call bcombat_fnc_owner_holds,"no movement claim"] call BCT_assertFalse;
	[[_x,"moving"] call BCT_ownerEntries,[],"no cover command"] call BCT_assertEqual;
	[(group _x) getVariable ["bcombat_cover_blacklist",[]],[],"released reservation"] call BCT_assertEqual;
	[_x getVariable ["bcombat_stance",""],"","travel stance released"] call BCT_assertEqual;
} forEach [_west,_stop,_lock];
[_units] call BCT_cleanup;
