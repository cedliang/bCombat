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
	private _ob = createVehicle [_c, _origin vectorAdd _o, [], 0, "CAN_COLLIDE"];
	_ob setDir _d;
	_ob setPosATL (_origin vectorAdd _o);
	BTFP_objs pushBack _ob;
} forEach [
	["Land_BagFence_Long_F", [-82, 42, 0], 5], ["Land_HBarrier_3_F", [-58, 48, 0], -8],
	["Land_Stone_4m_F", [-26, 44, 0], 10], ["Land_BagFence_Long_F", [2, 46, 0], 0],
	["Land_HBarrier_3_F", [30, 44, 0], 6], ["Land_CncWall4_F", [64, 48, 0], -5],
	["Land_BagFence_Long_F", [86, 42, 0], 12], ["Land_Stone_8m_F", [-92, 94, 0], 12],
	["Land_CncWall4_F", [-66, 98, 0], 0], ["Land_HBarrier_3_F", [-48, 102, 0], 8],
	["Land_HBarrier_5_F", [-16, 92, 0], 0], ["Land_BagFence_Long_F", [0, 90, 0], 0],
	["Land_HBarrier_5_F", [16, 92, 0], 0], ["Land_CncWall4_F", [48, 98, 0], 0],
	["Land_HBarrier_3_F", [60, 96, 0], -6], ["Land_Wall_IndCnc_4_F", [80, 104, 0], 4],
	["Land_i_Stone_Shed_V1_F", [-108, 108, 0], 0], ["Land_Cargo20_military_green_F", [104, 106, 0], 15],
	["Land_HBarrier_3_F", [-86, 146, 0], -6], ["Land_Wall_IndCnc_4_F", [-64, 152, 0], 0],
	["Land_BagFence_Long_F", [-44, 148, 0], 12], ["Land_i_Stone_Shed_V1_F", [-22, 158, 0], 90],
	["Land_CncBarrier_F", [-4, 146, 0], 0], ["Land_HBarrier_3_F", [14, 150, 0], -5],
	["Land_CncWall4_F", [42, 152, 0], 0], ["Land_HBarrier_3_F", [54, 150, 0], 6],
	["Land_Wall_IndCnc_4_F", [74, 148, 0], -8], ["Land_Stone_8m_F", [96, 154, 0], 10],
	["Land_Stone_8m_F", [-92, 214, 0], 5], ["Land_HBarrier_5_F", [-66, 218, 0], 0],
	["Land_CncWall4_F", [-42, 222, 0], 0], ["Land_HBarrier_3_F", [-18, 216, 0], -4],
	["Land_BagFence_Long_F", [2, 218, 0], 0], ["Land_HBarrier_5_F", [26, 218, 0], 4],
	["Land_Wall_IndCnc_4_F", [54, 222, 0], 0], ["Land_HBarrier_3_F", [76, 216, 0], -8],
	["Land_i_Stone_Shed_V1_F", [98, 220, 0], 0], ["Land_Cargo20_military_green_F", [-8, 238, 0], 90]
];
private _s1 = [_atkSide, _origin vectorAdd [-68, 12, 0], 0, "YELLOW", "WEDGE", "AWARE"] call _spawnSq;
private _s2 = [_atkSide, _origin vectorAdd [56, 12, 0], 0, "RED", "WEDGE", "AWARE"] call _spawnSq;
private _s3 = [_atkSide, _origin vectorAdd [0, 8, 0], 0, "YELLOW", "LINE", "AWARE"] call _spawnSq;
private _s4 = [_defSide, _origin vectorAdd [-6, 158, 0], 180, "YELLOW", "LINE", "COMBAT"] call _spawnSq;
private _s5 = [_defSide, _origin vectorAdd [0, 226, 0], 180, "YELLOW", "LINE", "COMBAT"] call _spawnSq;
private _s6 = [_defSide, _origin vectorAdd [78, 248, 0], 180, "RED", "WEDGE", "AWARE"] call _spawnSq;
BTFP_squads = [
	["A1_AssaultL", _s1 select 0, _s1 select 1, true],
	["A2_AssaultR", _s2 select 0, _s2 select 1, true],
	["A3_Support", _s3 select 0, _s3 select 1, true],
	["D1_Screen", _s4 select 0, _s4 select 1, false],
	["D2_Anchor", _s5 select 0, _s5 select 1, false],
	["D3_Counter", _s6 select 0, _s6 select 1, false]
];
(_s1 select 0) addWaypoint [_origin vectorAdd [-68, 178, 0], 0];
(_s2 select 0) addWaypoint [_origin vectorAdd [56, 178, 0], 0];
(_s3 select 0) addWaypoint [_origin vectorAdd [0, 86, 0], 0];
sleep 40;
(_s6 select 0) addWaypoint [_origin vectorAdd [-28, 168, 0], 0];
sleep 20;
(_s4 select 0) addWaypoint [_origin vectorAdd [-64, 198, 0], 0];
sleep 10;
(_s3 select 0) addWaypoint [_origin vectorAdd [0, 174, 0], 0];
sleep 80;
hint "150 s Broken Ground observation complete. Use Reset to replay.";
