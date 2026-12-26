// Lanes for the corner routine. A lane has its own frame: its origin is the foot of the edge he fights from, x runs along
// the face he hides behind towards the open side, y from him towards that face. With _mirror -1 the open side is on his
// left. Kinds:
//   "corner"  the outer corner of a house: a block 5 m by 10 m and 4 m high fills x < 0, y > 0
//   "crate"   the same with a container, 3 m long and 2.6 m high, where he would come out
//   "jog"     two such blocks in a row, the second set back by 0.3 m: a step in a wall, narrower than a man
//   "wall"    the end of a free-standing wall, 6 m long and 2.4 m high
//   "open"    nothing
// Returns [build, place]:
//   [kind, origin, mirror] call build -> the things put there. place: [origin, mirror, x, y] -> ASL on the ground.
//   [origin, range] call screen -> walls 8 m high round a lane, so that its men see and hear no other lane's as well as may be.
private _put = {
	params ["_class", "_at", ["_dir", 0]];
	private _thing = createVehicle [_class, _at, [], 0, "CAN_COLLIDE"];
	_thing setDir _dir;
	_thing setPosATL _at;
	_thing enableSimulationGlobal false;
	_thing
};
BCT_cornerPut = _put;
BCT_cornerBuild = {
	params ["_kind", "_origin", ["_mirror", 1]];
	(switch (_kind) do {
		case "corner": { [["Land_VR_Block_05_F", -2.5, 5]] };
		case "crate": { [["Land_VR_Block_05_F", -2.5, 5], ["Land_Cargo10_grey_F", 1.58, -1.3]] };
		case "jog": { [["Land_VR_Block_05_F", -2.5, 5], ["Land_VR_Block_05_F", 2.5, 5.3]] };
		case "wall": { [["Land_Wall_IndCnc_4_F", -3, 0.13]] };
		default { [] };
	}) apply {
		_x params ["_class", "_lx", "_ly"];
		[_class, [(_origin select 0) + _mirror * _lx, (_origin select 1) + _ly, 0]] call BCT_cornerPut
	}
};
BCT_cornerAt = {
	params ["_origin", "_mirror", "_lx", "_ly"];
	private _at = [(_origin select 0) + _mirror * _lx, (_origin select 1) + _ly, 0];
	_at set [2, getTerrainHeightASL _at];
	_at
};
// A place in the lane's frame.
BCT_cornerRel = {
	params ["_origin", "_mirror", "_pos"];
	[((_pos select 0) - (_origin select 0)) * _mirror, (_pos select 1) - (_origin select 1)]
};
BCT_cornerScreen = {
	params ["_origin", "_range"];
	private _walls = [[0, -16, 90], [0, _range + 12, 90]];
	for "_i" from 0 to ((ceil ((_range + 40) / 20)) - 1) do { { _walls pushBack [_x, -10 + 20 * _i, 0]; } forEach [-15, 15]; };
	_walls apply { ["Land_VR_Block_01_F", _origin vectorAdd [_x select 0, _x select 1, 0], _x select 2] call BCT_cornerPut }
};
