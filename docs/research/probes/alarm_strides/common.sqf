// Shared fixtures for the alarm-strides probes: squads on a MOVE route, a silent opponent who stays known behind a
// ring of walls (so Arma's alarm stays up), synthetic rounds and a JSON row writer.

// Nine places 2 km apart, so neither sight nor gunfire carries between them.
AS_cell = {
	params ["_i"];
	[1500 + 2000 * (_i mod 3), 1500 + 2000 * (floor (_i / 3) mod 3), 0]
};

// A squad facing north, damage off, with one MOVE waypoint 500 m ahead. _order is the behaviour it is ordered into,
// like a mission's init or bCombat's escalation: AWARE or COMBAT.
AS_squad = {
	params ["_pos", ["_n", 6], ["_order", "AWARE"]];
	private _g = createGroup [west, true];
	for "_k" from 0 to (_n - 1) do {
		private _p = _pos vectorAdd [[0, 5, -5, 10, -10, 15] select (_k mod 6), -5 * _k, 0];
		private _u = _g createUnit ["B_Soldier_F", _p, [], 0, "NONE"];
		_u setPosATL _p;
		_u setDir 0;
		_u allowDamage false;
		_u setSkill 0.5;
	};
	_g setBehaviour _order;
	_g setCombatMode "YELLOW";
	private _wp = _g addWaypoint [_pos vectorAdd [0, 500, 0], 0];
	_wp setWaypointType "MOVE";
	_g
};

// An opponent who never fires or moves on his own.
AS_enemy = {
	params ["_pos"];
	private _g = createGroup [east, true];
	private _s = _g createUnit ["O_Soldier_F", _pos, [], 0, "NONE"];
	_s setPosATL _pos;
	_s setDir 180;
	_s allowDamage false;
	{ _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET"];
	_g setCombatMode "BLUE";
	_s
};

// A closed ring of stone walls round a hiding place. A prone man inside is out of everyone's sight.
AS_ring = {
	params ["_c"];
	private _walls = [];
	{
		_x params ["_dx", "_dy", "_dir"];
		private _w = createVehicle ["Land_Stone_8m_F", _c vectorAdd [_dx, _dy, 0], [], 0, "CAN_COLLIDE"];
		_w setDir _dir;
		_walls pushBack _w;
	} forEach [[0, 3, 0], [0, -3, 0], [3, 0, 90], [-3, 0, 90]];
	_walls
};

// Parking for an opponent who is alive but far from everyone.
AS_park = {
	params ["_i"];
	[300 + 30 * _i, 7800, 0]
};

// A round from the direction of _from that passes 1.5 m beside _u, or into him when _hit.
AS_round = {
	params ["_u", "_s", "_from", ["_hit", false]];
	private _body = (getPosASL _u) vectorAdd [0, 0, 1.1];
	private _line = vectorNormalized (_body vectorDiff _from);
	private _side = vectorNormalized (_line vectorCrossProduct [0, 0, 1]);
	private _aim = if (_hit) then { _body } else { _body vectorAdd (_side vectorMultiply (1.5 * selectRandom [-1, 1])) };
	private _way = vectorNormalized (_aim vectorDiff _from);
	private _b = createVehicle ["B_762x51_Ball", [0, 0, 1000], [], 0, "CAN_COLLIDE"];
	_b setPosASL (_from vectorAdd (_way vectorMultiply 1.5));
	_b setVectorDir _way;
	_b setVelocity (_way vectorMultiply 800);
	_b setShotParents [_s, _s];
};

AS_behCode = {
	["CARELESS", "SAFE", "AWARE", "COMBAT", "STEALTH"] find _this
};

AS_pathLen = {
	private _len = 0;
	for "_k" from 1 to (count _this - 1) do { _len = _len + ((_this select (_k - 1)) distance2D (_this select _k)) };
	_len
};

AS_r = { if (isNil "_this") then { -1 } else { (round (_this * 100)) / 100 } };
