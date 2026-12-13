// Independently cross the affected unit's role, the group owner and site.
// Drive one administrative state transition per fresh group, no combat scene.
private _plans = [[clientOwner, false], [_peer, false], [clientOwner, true], [_peer, true]];
if (_case == "lossReverse") then { reverse _plans };
{
	if (_broken) exitWith {};
	_x params ["_id", "_leader"];
	private _pair = _forEachIndex + 1;
	private _base = [[1090, 1260, 0], [7100, 5400, 0]] select (_forEachIndex mod 2);
	private _g = createGroup [west, true];
	private _units = [-5, 0, 5] apply {
		private _u = _g createUnit ["B_Soldier_F", _base vectorAdd [_x, 0, 0], [], 0, "NONE"];
		_u disableAI "MOVE";
		_u disableAI "FIREWEAPON";
		_u
	};
	_g setCombatMode "BLUE";
	sleep 1;
	if (_id == _peer) then { _g setGroupOwner _id };
	private _ok = [{ groupOwner _g == _id && { _units findIf { owner _x != _id } < 0 }
		&& { leader _g in _units } }, 15, 0.05] call BCT_waitUntil;
	[_ok, "group owner and leader before simulated loss"] call BCT_assertTrue;
	if (!_ok) exitWith { _broken = true };
	sleep 0.8;
	private _index = _units find (leader _g);
	if (!_leader) then { _index = (_index + 1) mod 3 };
	private _ids = _units apply { netId _x };
	["loss", _pair, _id, _ids, _index, _leader, _base] call BCR_log;
	{ [_x, "attach", [_pair, _ids, _index, _x == _id, _leader]] call _rpc } forEach _both;
	sleep 0.7;
	["check"] call _execute;
	["mark", [1]] call _execute;
	[_id, "act"] call _rpc;
	sleep _window;
	["check"] call _execute;
	["mark", [-1]] call _execute;
	sleep 1;
	["check"] call _execute;
	["detach"] call _execute;
	call _collect;
	[_units] call BCT_cleanup;
	sleep 0.3;
} forEach _plans;
