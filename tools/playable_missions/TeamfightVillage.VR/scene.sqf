params [["_orient", "w"]];
private _atkSide = if (_orient == "w") then { west } else { east };
private _defSide = if (_orient == "w") then { east } else { west };
private _wCls = ["B_Soldier_SL_F","B_Soldier_TL_F","B_Soldier_AR_F","B_Soldier_GL_F","B_soldier_M_F","B_medic_F","B_Soldier_F","B_Soldier_F"];
private _eCls = ["O_Soldier_SL_F","O_Soldier_TL_F","O_Soldier_AR_F","O_Soldier_GL_F","O_soldier_M_F","O_medic_F","O_Soldier_F","O_Soldier_F"];
private _spawnSq = {
	params ["_side", "_cp", "_dir", "_cm", "_form", "_beh", ["_safe", false]];
	private _cls = if (_side == west) then { _wCls } else { _eCls };
	private _g = createGroup [_side, true];
	private _us = [];
	private _fwd = [sin _dir, cos _dir, 0];
	private _rgt = [cos _dir, -(sin _dir), 0];
	for "_i" from 0 to 7 do {
		private _row = floor (_i / 2);
		private _col = ([-1, 1] select (_i mod 2)) * (1.8 + 0.6 * _row);
		private _pos = (_cp vectorAdd (_rgt vectorMultiply _col)) vectorAdd (_fwd vectorMultiply (-2.6 * _row));
		_pos set [2, 0];
		if (_safe) then {
			private _sp = _pos findEmptyPosition [0, 12, "B_Soldier_F"];
			if (_sp isNotEqualTo [] && { !(surfaceIsWater _sp) }) then { _pos = [_sp select 0, _sp select 1, 0]; };
		};
		private _u = _g createUnit [_cls select _i, _pos, [], 0, "NONE"];
		_u setPosATL _pos;
		_u setDir _dir;
		_u allowDamage true;
		_u allowFleeing 0;
		_us pushBack _u;
	};
	_g setBehaviour _beh;
	_g setCombatMode _cm;
	_g setFormation _form;
	_g setSpeedMode "NORMAL";
	[_g, _us]
};

private _origin = [3000, 3000, 0];
BTFP_camOrigin = _origin vectorAdd [0, 110, 0];
{
	_x params ["_c", "_o", "_d"];
	// These two houses can hardly be entered when they stand exactly on level ground. See BTF_raisedHouses in the benchmark's layouts.
	if (_c in ["Land_i_House_Small_01_V1_F", "Land_i_House_Big_01_V1_F"]) then { _o = _o vectorAdd [0, 0, 0.1] };
	private _ob = createVehicle [_c, _origin vectorAdd _o, [], 0, "CAN_COLLIDE"];
	_ob setDir _d;
	_ob setPosATL (_origin vectorAdd _o);
	BTFP_objs pushBack _ob;
} forEach [
	["Land_Stone_8m_F", [-64, 44, 0], 0], ["Land_BagFence_Long_F", [-34, 48, 0], 5],
	["Land_HBarrier_3_F", [0, 44, 0], 0], ["Land_BagFence_Long_F", [36, 48, 0], -5],
	["Land_Stone_8m_F", [66, 44, 0], 0],
	["Land_i_Stone_HouseSmall_V1_F", [-74, 92, 0], 0], ["Land_Wall_IndCnc_4_F", [-56, 86, 0], 0],
	["Land_HBarrier_3_F", [-38, 94, 0], 0], ["Land_i_House_Small_01_V1_F", [-24, 96, 0], 0],
	["Land_BagFence_Long_F", [-2, 88, 0], 0], ["Land_i_House_Small_01_V1_F", [24, 96, 0], 180],
	["Land_CncWall4_F", [40, 88, 0], 0], ["Land_HBarrier_3_F", [58, 94, 0], 0],
	["Land_i_Stone_HouseSmall_V1_F", [76, 92, 0], 180],
	["Land_i_House_Big_01_V1_F", [-76, 146, 0], 90], ["Land_Stone_8m_F", [-54, 142, 0], 90],
	["Land_CncWall4_F", [-36, 148, 0], 0], ["Land_i_Stone_Shed_V1_F", [-22, 148, 0], 0],
	["Land_HBarrier_5_F", [0, 144, 0], 0], ["Land_i_Stone_Shed_V1_F", [22, 148, 0], 180],
	["Land_Wall_IndCnc_4_F", [36, 148, 0], 0], ["Land_Stone_8m_F", [56, 142, 0], 90],
	["Land_i_House_Big_01_V1_F", [76, 146, 0], 270],
	["Land_i_House_Small_01_V1_F", [-72, 202, 0], 0], ["Land_HBarrier_3_F", [-48, 196, 0], 0],
	["Land_i_House_Big_01_V1_F", [-22, 204, 0], 0], ["Land_CncWall4_F", [-4, 194, 0], 0],
	["Land_BagFence_Long_F", [8, 196, 0], 0], ["Land_i_House_Big_01_V1_F", [24, 204, 0], 180],
	["Land_HBarrier_3_F", [48, 196, 0], 0], ["Land_i_House_Small_01_V1_F", [74, 202, 0], 180]
];
private _s1 = [_atkSide, _origin vectorAdd [-48, 14, 0], 0, "YELLOW", "COLUMN", "AWARE"] call _spawnSq;
private _s2 = [_atkSide, _origin vectorAdd [48, 14, 0], 0, "RED", "COLUMN", "AWARE"] call _spawnSq;
private _s3 = [_atkSide, _origin vectorAdd [0, 12, 0], 0, "YELLOW", "WEDGE", "AWARE"] call _spawnSq;
private _s4 = [_defSide, _origin vectorAdd [0, 118, 0], 180, "YELLOW", "LINE", "COMBAT"] call _spawnSq;
private _s5 = [_defSide, _origin vectorAdd [-44, 174, 0], 180, "YELLOW", "LINE", "COMBAT"] call _spawnSq;
private _s6 = [_defSide, _origin vectorAdd [48, 222, 0], 180, "RED", "COLUMN", "AWARE"] call _spawnSq;
BTFP_squads = [
	["A1_StreetW", _s1 select 0, _s1 select 1, true],
	["A2_StreetE", _s2 select 0, _s2 select 1, true],
	["A3_Center", _s3 select 0, _s3 select 1, true],
	["D1_Perimeter", _s4 select 0, _s4 select 1, false],
	["D2_Square", _s5 select 0, _s5 select 1, false],
	["D3_Reserve", _s6 select 0, _s6 select 1, false]
];
(_s1 select 0) addWaypoint [_origin vectorAdd [-48, 210, 0], 0];
(_s2 select 0) addWaypoint [_origin vectorAdd [48, 210, 0], 0];
(_s3 select 0) addWaypoint [_origin vectorAdd [0, 206, 0], 0];
sleep 50;
(_s6 select 0) addWaypoint [_origin vectorAdd [0, 148, 0], 0];
sleep 100;
hint "150 s VR Village observation complete. Use Reset to replay.";
