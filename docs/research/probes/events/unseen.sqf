// Independent negative controls for the time read before a group callback.
// The only opening is the nearest screen in front of the group.
private _reverse = _case == "unseenReverse";
private _owners = [clientOwner, _peer];
if (_reverse) then { reverse _owners };
{
	if (_broken) exitWith {};
	private _pair = _forEachIndex + 1;
	private _id = _x;
	private _base = [[2000, 3300, 0], [6000, 4900, 0]] select _forEachIndex;
	private _born = time;
	private _g = createGroup [west, true];
	private _marks = [-8, 8] apply { _base vectorAdd [_x, 0, 0] };
	private _look = _base vectorAdd [0, 34, 1.55];
	private _units = _marks apply {
		private _u = _g createUnit ["B_Soldier_F", _x, [], 0, "NONE"];
		_u disableAI "MOVE";
		_u disableAI "FIREWEAPON";
		_u
	};
	_g setCombatMode "BLUE";
	sleep 1;
	if (_id == _peer) then { _g setGroupOwner _id };
	private _ok = [{ groupOwner _g == _id && { _units findIf { owner _x != _id } < 0 } }, 15, 0.05] call BCT_waitUntil;
	[_ok, "unseen observer ownership"] call BCT_assertTrue;
	if (!_ok) exitWith { _broken = true };
	// Assignment normally gives the HC group several extra seconds before
	// the subjects exist. Vary just that interval in the dedicated group.
	if (_case == "unseenAged" && { _id == clientOwner }) then { sleep 9 };
	private _ids = _units apply { netId _x };
	[_id, "place", [_ids, _marks, _look, _pair, false]] call _rpc;
	sleep 1;
	[_id, "place", [_ids, _marks, _look, _pair, true]] call _rpc;
	if (_broken) exitWith {};
	private _offsets = [34, -34, 80, -80, 300, -300, 750, -750, 1500, -1500];
	if (_reverse) then { reverse _offsets };
	private _built = time;
	private _walls = _offsets apply {
		private _wall = createVehicle ["Land_CncWall4_F", _base vectorAdd [0, _x - 2 * (_x / abs _x), 0], [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		_wall
	};
	sleep 1;
	private _spots = _offsets apply { _base vectorAdd [0, _x, 0] };
	private _spawned = time;
	private _actors = _spots apply {
		private _u = [east, _x] call BCT_spawnUnit;
		_u disableAI "ALL";
		_u setUnitPos "UP";
		_u setPosATL _x;
		(group _u) setCombatMode "BLUE";
		_u
	};
	private _subjects = _actors apply { netId _x };
	private _wallIds = _walls apply { netId _x };
	["field", _pair, _id, _ids, _subjects, _offsets, _wallIds] call BCR_log;
	["times", _pair, _born, _built, _spawned, time] call BCR_log;
	sleep ([1, 0.05] select (_case == "unseenEarly"));
	{ [_x, "attach", [_pair, _ids, _subjects, _x == _id, _marks, _spots, _wallIds]] call _rpc } forEach _both;
	if (_broken) exitWith {};
	["check"] call _execute;
	["mark", [1]] call _execute;
	sleep 2;
	["check"] call _execute;
	sleep _window;
	["check"] call _execute;
	["mark", [2]] call _execute;
	deleteVehicle (_walls select (_offsets find 34));
	sleep _window;
	["check"] call _execute;
	["mark", [-1]] call _execute;
	sleep 1;
	["check"] call _execute;
	["detach"] call _execute;
	call _collect;
	[_units + _actors + _walls] call BCT_cleanup;
	sleep 0.5;
} forEach _owners;
