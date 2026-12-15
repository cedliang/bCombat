// Inspect the group event at the join command and after the next frame.
// Keep a second member in each group, including through the leader swap.
private _a = [west,[2450,2510,0]] call BCT_spawnUnit;
private _b = (group _a) createUnit ["B_Soldier_F",[2454,2505,0],[],0,"NONE"];
private _c = [west,[2490,2510,0]] call BCT_spawnUnit;
private _people = [_a,_b,_c];
{ [[_x] call BCT_waitUnitInit,"membership actor ready"] call BCT_assertTrue; } forEach _people;
private _one = group _a;
private _two = group _c;
CP_members = _people;
CP_groups = [_one,_two];
CP_left = [];
private _hooks = CP_groups apply {
	_x addEventHandler ["UnitLeft",{
		diag_log format ["[BCOMBAT_TEST] INFO unit left args %1 types %2",_this,_this apply {typeName _x}];
		if (count _this >= 2 && { (_this select 0) isEqualType grpNull } && { (_this select 1) isEqualType objNull }) then {
			_this params ["_group","_leaver"];
			CP_left pushBack [CP_groups find _group,CP_members find _leaver,diag_frameNo,local _group,local _leaver,
				CP_groups find group _leaver,(units _group) apply {CP_members find _x}];
		};
	}]
};
private _change = {
	params ["_u","_g"];
	private _n = count CP_left;
	private _old = group _u;
	private _frame = diag_frameNo;
	[_u] joinSilent _g;
	private _now = count CP_left;
	diag_log format ["[BCOMBAT_TEST] INFO membership at return %1",[_frame,diag_frameNo,_n,_now,CP_left select [_n]]];
	[_now,_n+1,"one departure before join returned"] call BCT_assertEqual;
	[group _u,_g,"actual membership changed"] call BCT_assertEqual;
	private _last = CP_left param [_n,[]];
	[_last select [0,5],[CP_groups find _old,CP_members find _u,_frame,true,true],"synchronous old group and departing member"] call BCT_assertEqual;
};
isNil { [_b,_two] call _change; };
sleep 0.30;
isNil {
	[_b,_one] call _change;
	[_b,_two] call _change;
	[_b,_one] call _change;
};
sleep 0.30;
[leader _one,_a,"nominal leader retained"] call BCT_assertEqual;
isNil { [_a,_two] call _change; };
sleep 0.30;
isNil { [_a,_one] call _change; };
sleep 0.30;
diag_log format ["[BCOMBAT_TEST] INFO membership final %1", CP_left];
[count CP_left,6,"six changes and no deferred duplicates"] call BCT_assertEqual;
{ _x removeEventHandler ["UnitLeft",_hooks select _forEachIndex]; } forEach CP_groups;
CP_left = nil;
CP_members = nil;
CP_groups = nil;
[_people] call BCT_cleanup;
