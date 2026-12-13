// Legacy reads combine the two clocks only for readers that already did so.
private _pos = [5550,4440,-2];
private _now = 100;
{
	_x params ["_group","_unit"];
	private _known = _group || _unit;
	{
		_x params ["_s","_d","_age"];
		private _raw = [_group,_unit,_s,_d,east,3,+_pos,false];
		private _before = +_raw;
		[[_raw,_now] call bcombat_fnc_knowledge_from_raw,[_known,_age,[1000,3] select _known,_pos],"legacy fields"] call BCT_assertEqual;
		[_raw,_before,"read-only projection"] call BCT_assertEqual;
	} forEach [[-1,-1,-1],[-1,0,-1],[0,0,100],[99,98,1],[40,99,1],[90,0,10],[88,0,12],[40,0,60],[101,0,0],[-1,102,0]];
} forEach [[false,false],[true,false],[false,true],[true,true]];
private _u = [west,[5550,4380,0]] call BCT_spawnUnit;
{
	_x params ["_age","_error","_ok"];
	private _k = [true,_age,_error,+_pos];
	private _result = [_u,_k] call bcombat_fnc_anchor_from_knowledge;
	[_result select 0,_ok,"anchor age and precision"] call BCT_assertEqual;
	[_k select 3,_pos,"height correction must not move source"] call BCT_assertEqual;
} forEach [[-1,0,true],[60,14,true],[60.1,1,false],[2,15,true],[2,75,false]];
[[10,0,50] call bcombat_fnc_precise_fix,"ten seconds ends a precise fix"] call BCT_assertFalse;
[[9.99,10,50] call bcombat_fnc_precise_fix,"inclusive range error"] call BCT_assertTrue;
[[objNull,_u] call bcombat_fnc_get_target_knowledge,[false,-1,1000,[]],"null observer"] call BCT_assertEqual;
private _raw = [true,true,99,100,east,1,+_pos,false];
private _fix = [_u,_raw,_now] call bcombat_fnc_sight_fix;
[_fix,[99,_pos,1],"inclusive one second, danger does not date the point"] call BCT_assertEqual;
(_fix select 1) set [2,100];
[_raw select 6,_pos,"independent snapshot"] call BCT_assertEqual;
{
	_x params ["_field","_value"];
	private _bad = +_raw;
	_bad set [_field,_value];
	[[_u,_bad,_now] call bcombat_fnc_sight_fix,[],format ["invalid observation %1",_bad]] call BCT_assertEqual;
} forEach [[1,false],[2,-1],[2,0],[2,98.9],[2,101],[4,west],[4,sideUnknown],[5,-1],[5,1000],
	[6,[]],[6,[0,0,0]],[6,[0,1]],[6,[1,2,"bad"]],[7,true]];
{ [[_u,_x,_now] call bcombat_fnc_sight_fix,[],"malformed or missing ignore flag"] call BCT_assertEqual } forEach [[],_raw select [0,7]];
_raw set [2,100];
_raw set [0,false];
[[_u,_raw,_now] call bcombat_fnc_sight_fix,[100,_pos,1],"new sight does not require group report"] call BCT_assertEqual;
[[_u]] call BCT_cleanup;
