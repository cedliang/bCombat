// Sixteen soldiers, one per arm, make the same move past a known shooter while its rounds follow them.
call compile preprocessFileLineNumbers "arms.sqf";
private _block = "block" in _case;
private _member = "member" in _case;
private _length = [14, 25] select ("far" in _case);
private _range = [40, 18] select ("near" in _case);
// Contact: the shooter turns hostile and fully known in the frame of the order. Otherwise 1.5 s earlier.
private _contact = "contact" in _case;
private _sign = [-1, 1] select (_rotation mod 2);
private _all = [];
private _lanes = [];
{
	private _arm = (_forEachIndex + (_rotation - 1) * 5) mod count MX_arms;
	private _start = [1000 + (_forEachIndex mod 4) * 1900, 1000 + floor (_forEachIndex / 4) * 1900, 0];
	private _goal = _start vectorAdd [_sign * _length, 0, 0];
	if (_block) then {
		private _wall = createVehicle ["Land_CncWall4_F", _start vectorAdd [_sign * 6, 0, 0], [], 0, "CAN_COLLIDE"];
		_wall setDir 90;
		_wall setPosATL (_start vectorAdd [_sign * 6, 0, 0]);
		_all pushBack _wall;
	};
	if ("maze" in _case) then {
		// Two more staggered walls, so the route turns three times.
		{
			private _wall = createVehicle ["Land_CncWall4_F", _start vectorAdd [_sign * (_x select 0), _x select 1, 0], [], 0, "CAN_COLLIDE"];
			_wall setDir 90;
			_wall setPosATL (_start vectorAdd [_sign * (_x select 0), _x select 1, 0]);
			_all pushBack _wall;
		} forEach [[3, -3.5], [9.5, -4], [9.5, 1.2]];
	};
	if ("cover" in _case) then {
		// The spot is worth having: a wall between it and the shooter.
		_all pushBack createVehicle ["Land_CncWall4_F", _goal vectorAdd [0, 1.45, 0], [], 0, "CAN_COLLIDE"];
	};
	private _u = [west, _start, "B_Soldier_F"] call BCT_spawnUnit;
	private _s = [east, _start vectorAdd [0, _range, 0], "O_Soldier_F"] call BCT_spawnUnit;
	_u setPosATL _start;
	_s setPosATL (_start vectorAdd [0, _range, 0]);
	if (_member) then {
		private _l = (group _u) createUnit ["B_Soldier_F", _start vectorAdd [0, -8, 0], [], 0, "CAN_COLLIDE"];
		(group _u) selectLeader _l;
		_l allowDamage false;
		{ _l disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"];
		_all pushBack _l;
	};
	_u setDir 0;
	_s setDir 180;
	{ _x allowDamage false; _x allowFleeing 0; _all pushBack _x } forEach [_u, _s];
	{ _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"];
	_u forceSpeed 0;
	_s setCaptive true;
	(group _u) setBehaviour (["AWARE", "COMBAT"] select ("ready" in _case));
	_lanes pushBack [_u, _s, _goal, _arm];
} forEach MX_arms;
sleep 2;
private _open = {
	{
		_x params ["_u", "_s", "_goal"];
		_s setCaptive false;
		if ("told" in _case) then { (group _u) setBehaviour "COMBAT" };
		(group _u) reveal [_s, 4];
		[_u, _s, time + _window] call MX_stream;
	} forEach _lanes;
};
private _mid = "mid" in _case;
if (!_contact && { !_mid }) then { isNil _open; sleep 1.5; };
isNil {
if (_contact) then { call _open };
{
	_x params ["_u", "_s", "_goal", "_arm"];
	_x pushBack ([_u, _goal] call MX_observe);
	_x pushBack (_u knowsAbout _s);
	_x pushBack (getSuppression _u);
	_x pushBack [behaviour _u, combatBehaviour _u, combatBehaviour group _u];
	[_u] call MX_base;
	[_u, _goal] call ((MX_arms select _arm) select 1);
} forEach _lanes;
};
if (_mid) then { sleep 1.8; isNil _open; };
sleep (_window - ([0, 1.8] select _mid));
{
	_x params ["_u", "_s", "_goal", "_arm", "_rec", "_known", "_supp", "_mode"];
	[_rec, [["arm", (MX_arms select _arm) select 0], ["known", _known], ["supp", _supp], ["mode", str _mode]]] call MX_result;
} forEach _lanes;
[_all] call BCT_cleanup;
true
