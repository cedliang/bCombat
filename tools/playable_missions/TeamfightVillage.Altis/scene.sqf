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

BTFP_camOrigin = [25690, 21270, 0];
private _s1 = [_atkSide, [25596, 21244, 0], 45, "YELLOW", "COLUMN", "AWARE", true] call _spawnSq;
private _s2 = [_atkSide, [25668, 21172, 0], 45, "RED", "COLUMN", "AWARE", true] call _spawnSq;
private _s3 = [_atkSide, [25626, 21202, 0], 45, "YELLOW", "WEDGE", "AWARE", true] call _spawnSq;
private _s4 = [_defSide, [25714, 21276, 0], 225, "YELLOW", "LINE", "COMBAT", true] call _spawnSq;
private _s5 = [_defSide, [25748, 21346, 0], 225, "YELLOW", "LINE", "COMBAT", true] call _spawnSq;
private _s6 = [_defSide, [25812, 21338, 0], 225, "RED", "COLUMN", "AWARE", true] call _spawnSq;
BTFP_squads = [
	["A1_SofiaN", _s1 select 0, _s1 select 1, true],
	["A2_SofiaS", _s2 select 0, _s2 select 1, true],
	["A3_SofiaC", _s3 select 0, _s3 select 1, true],
	["D1_SofiaOuter", _s4 select 0, _s4 select 1, false],
	["D2_SofiaCore", _s5 select 0, _s5 select 1, false],
	["D3_SofiaRes", _s6 select 0, _s6 select 1, false]
];
(_s1 select 0) addWaypoint [[25736, 21384, 0], 0];
(_s2 select 0) addWaypoint [[25808, 21312, 0], 0];
(_s3 select 0) addWaypoint [[25768, 21348, 0], 0];
sleep 50;
(_s6 select 0) addWaypoint [[25710, 21310, 0], 0];
sleep 100;
hint "150 s Altis Sofia Village observation complete. Use Reset to replay.";
