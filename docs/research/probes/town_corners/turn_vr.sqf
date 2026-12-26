// No fight. Exercise the complete trace on a clear turn round a
// raised house and a straight approach to a wall. Nothing in the
// observer chooses a destination or starts a brake.
bcombat_dev_body = false;
bcombat_dev_cover = false;
bcombat_allow_driven_movement = true;
bcombat_allow_steady_travel = true;
bcombat_degradation_distance = -1;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
call TC_start;
// The wire case at 3.93 m/s, rotated so the carried velocity is
// north. Test the projected legs only. Never run him into the fence.
private _foot = [5500,7850,0];
private _runner = [west,_foot] call BCT_spawnUnit;
_runner setPosATL _foot;
private _wire = createVehicle ["Land_Net_Fence_8m_F",_foot,[],0,"CAN_COLLIDE"];
_wire setVectorDir [1,0,0];
_wire setPosATL (_foot vectorAdd [0.69,0,0]);
private _thin = ([_runner,_foot,8] call bcombat_fnc_hop_boxes_collect) select { _x select 0 == _wire };
[count _thin,1,"fence beside the lane"] call BCT_assertEqual;
private _v = [0,3.93191,0];
private _to = (getPosASL _runner) vectorAdd [0,6,0];
[[_runner,_to,_thin,_v] call bcombat_fnc_hop_stride_clear,"straight projection clear"] call BCT_assertTrue;
[[_runner,_v,33.969,33.969,0.85,_thin] call ST_clear,"stride turns into the fence"] call BCT_assertFalse;
[[_runner,_v,-33.969,-33.969,0.85,_thin] call ST_clear,"turn away is free"] call BCT_assertTrue;
[[_runner,_wire]] call BCT_cleanup;
{
	_x params ["_home","_class","_points"];
	private _at = _home vectorAdd [0,0,0.1];
	private _object = createVehicle [_class,_at,[],0,"CAN_COLLIDE"];
	_object setVectorDir [0,1,0];
	_object setPosATL _at;
	private _path = _points apply { AGLToASL (_home vectorAdd _x) };
	private _start = ASLToAGL (_path select 0);
	private _end = ASLToAGL (_path select -1);
	private _u = [west,_start] call BCT_spawnUnit;
	_u setPosATL _start;
	_u setVectorDir (_start vectorFromTo (ASLToAGL (_path select 1)));
	(group _u) setCombatMode "BLUE";
	[[_u,8] call BCT_waitUnitInit,"soldier ready"] call BCT_assertTrue;
	private _request = createHashMap;
	if (count _path > 2) then {
		private _boxes = [_u,_home,24] call bcombat_fnc_hop_boxes_collect;
		for "_i" from 1 to (count _path - 1) do {
			[[_u,_path select (_i - 1),_path select _i,_boxes] call bcombat_fnc_route_lane_clear,
				"clear house leg"] call BCT_assertTrue;
		};
		_request = createHashMapFromArray [["points",_path],["boxes",_boxes]];
	};
	private _plan = [_u,_end,"upright",-1,true,false,_request] call bcombat_fnc_hop_probe;
	private _hop = [_u,_plan] call bcombat_fnc_hop_start;
	[{ _hop get "result" != "" },12,0.01] call BCT_waitUntil;
	[_hop get "result","arrived",_class + " released hop arrival"] call BCT_assertEqual;
	[[_u,_object]] call BCT_cleanup;
} forEach [
	[[5600,7850,0],"Land_i_House_Small_02_V1_F",[[-8,-6,0],[-8,8,0],[4,8,0]]],
	[[5650,7850,0],"Land_CncWall4_F",[[0,-9,0],[0,-1.3,0]]]
];
call TC_stop;
[HE_seq,2,"both traces complete"] call BCT_assertEqual;
true
