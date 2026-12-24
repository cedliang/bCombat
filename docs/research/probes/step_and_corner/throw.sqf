// A side question the arms scene raised: with bCombat loaded, a soldier behind the end of a wall throws a grenade that bursts by him.
// The throw is bCombat's own task (the K rows of arms.sqf). The wall there is 2.4 m high and 1.3 m in front of him.
// bCombat asks two lines before a throw, from the thrower's eye and from the enemy's up to a point half way at half the distance
// above them (bcombat_fnc_throw_envelope). Does such a line see the wall in front of him? One soldier SC_standoff metres behind each
// of SC_walls, once behind its middle and once 0.35 m inside its end, the enemy 40 m beyond; both ways along the line, and by the two
// commands.
//   W class where | height m of the top over the ground | lineIntersects from him, from the point to him | surfaces met from him, from the point | what the mod's own
//     check answers (true: he may throw), only with bCombat loaded
if (isNil "SC_walls") then { SC_walls = ["Land_Wall_IndCnc_4_F", "Land_CncWall4_F", "Land_City_8m_F", "Land_Stone_8m_F", "Land_Mil_WallBig_4m_F", "Land_Wall_Tin_4", "Land_HBarrierWall4_F", "Land_VR_Block_05_F", "Land_Cargo20_grey_F"]; };
if (isNil "SC_standoff") then { SC_standoff = 1.3; };
private _cells = [];
{ private _class = _x; { _cells pushBack [_class, _x]; } forEach ["middle", "end"]; } forEach SC_walls;
{
	_x params ["_class", "_where"];
	private _at = [1000 + 60 * _forEachIndex, 1000, 0];
	private _u = [_at, 0, "kneel"] call SC_soldier;
	private _e = [_at vectorAdd [0, 40, 0], 180, "stand", "BLUE", "O_Soldier_F", east] call SC_soldier;
	{ _e disableAI _x; } forEach ["TARGET", "AUTOTARGET", "PATH"];
	{ _u disableAI _x; } forEach ["TARGET", "AUTOTARGET", "PATH"];
	SC_units append [_u, _e];
	private _w = createVehicle [_class, _at vectorAdd [0, 6, 0], [], 0, "CAN_COLLIDE"];
	(boundingBoxReal [_w, "Geometry"]) params ["_mn", "_mx"];
	private _across = ((_mx select 0) - (_mn select 0)) >= ((_mx select 1) - (_mn select 1));
	_w setDir ([90, 0] select _across);
	private _half = [((_mx select 0) - (_mn select 0)) / 2, ((_mx select 1) - (_mn select 1)) / 2] select _across;
	private _long = [((_mx select 1) - (_mn select 1)) / 2, ((_mx select 0) - (_mn select 0)) / 2] select _across;
	_w setPosATL (_at vectorAdd [[0, 0.35 - _long] select (_where == "end"), SC_standoff + _half, 0]);
	SC_things pushBack _w;
	sleep 3;
	private _p1 = getPosASL _u;
	_p1 set [2, (eyePos _u) select 2];
	private _p2 = eyePos _e;
	private _d = _u distance _e;
	private _pm = ((_p1 vectorAdd _p2) vectorMultiply 0.5) vectorAdd [0, 0, _d / 2];
	private _met = { params ["_a", "_b"]; ((lineIntersectsSurfaces [_a, _b, _u, _e, true, 3, "GEOM", "FIRE"]) apply { typeOf (_x select 2) }) joinString "," };
	["W %1 %8 | %2 | %3 %4 | [%5] [%6] | %7", _class, ((_w modelToWorld [0, 0, _mx select 2]) select 2) toFixed 1, lineIntersects [_p1, _pm, _u, _e], lineIntersects [_pm, _p1, _u, _e], [_p1, _pm] call _met, [_pm, _p1] call _met,
		if (SC_mod) then { [_u, _e, [5, 60, 5], 5, _d, getPosASL _e, getPosATL _e, eyePos _e] call bcombat_fnc_throw_envelope } else { "-" }, _where] call SC_log;
} forEach _cells;
[SC_units] call BCT_cleanup;
true
