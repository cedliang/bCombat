// Shared fixtures for the combat-alarm probes: squads, a silent opponent, ways to hide him and a sampler.

// Nine places 2 km apart, so neither sight nor gunfire carries between them.
CA_cell = {
	params ["_i"];
	[1500 + 2000 * (_i mod 3), 1500 + 2000 * (floor (_i / 3) mod 3), 0]
};

// A squad facing north, damage off. Behaviour by script, like a mission's init.
CA_squad = {
	params ["_pos", ["_n", 4], ["_beh", "AWARE"], ["_skill", 0.5]];
	private _g = createGroup [west, true];
	for "_k" from 0 to (_n - 1) do {
		private _u = _g createUnit ["B_Soldier_F", _pos vectorAdd [-3 * _k, -2 * _k, 0], [], 0, "NONE"];
		_u setDir 0;
		_u allowDamage false;
		_u setSkill _skill;
	};
	_g setBehaviour _beh;
	_g
};

// An opponent who never fires on his own: his rounds are the probe's to make.
CA_enemy = {
	params ["_pos"];
	private _g = createGroup [east, true];
	private _s = _g createUnit ["O_Soldier_F", _pos, [], 0, "NONE"];
	_s setDir 180;
	_s allowDamage false;
	// BLUE keeps him from firing by himself. FIREWEAPON stays on, or forceWeaponFire would do nothing.
	{ _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET"];
	_g setCombatMode "BLUE";
	_s setVariable ["CA_fired", 0];
	_s addEventHandler ["FiredMan", { (_this select 0) setVariable ["CA_fired", ((_this select 0) getVariable ["CA_fired", 0]) + 1] }];
	_s
};

// A tall stone screen 3 m in front of a hiding place, between it and the squad.
CA_screen = {
	params ["_hidePos", "_towards"];
	private _dir = _hidePos getDir _towards;
	private _walls = [];
	{
		private _p = (_hidePos getPos [3, _dir]) getPos [_x, _dir + 90];
		private _w = createVehicle ["Land_Stone_8m_F", _p, [], 0, "CAN_COLLIDE"];
		_w setDir _dir;
		_walls pushBack _w;
	} forEach [-8, 0, 8];
	_walls
};

// Parking for an opponent who is alive but far from everyone.
CA_park = {
	params ["_i"];
	[300 + 30 * _i, 7800, 0]
};

CA_hide = {
	params ["_s", "_how", "_i", "_hidePos"];
	switch (_how) do {
		case "far": { _s setPosATL ([_i] call CA_park) };
		case "wall": { _s setPosATL _hidePos };
		case "delete": { deleteVehicle _s };
		case "dead": { _s allowDamage true; _s setDamage 1 };
	};
};

// A round from _s that passes 1.5 m beside _u, or into him when _hit.
CA_round = {
	params ["_u", "_s", ["_hit", false], ["_from", []]];
	if (_from isEqualTo []) then { _from = (getPosASL _s) vectorAdd [0, 0, 1.4] };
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

// A burst fired by _s away from the squad, so it can be heard and nothing passes near.
CA_report = {
	params ["_s", "_awayFrom"];
	_s setDir (_awayFrom getDir _s);
	_s forceWeaponFire [primaryWeapon _s, "Single"];
};

// The group's state, sampled every quarter second until _stop is true or _cap seconds pass.
// Records each change of [group behaviour, leader's order, leader's behaviour] with its time.
CA_sample = {
	params ["_g", "_s", "_t0"];
	private _rec = createHashMapFromArray [["g", _g], ["s", _s], ["t0", _t0], ["log", []], ["last", []], ["up", []], ["down", []]];
	_rec set ["h", [{
		params ["_rec", "_h"];
		private _g = _rec get "g";
		if ("stop" in _rec || { isNull _g } || { units _g isEqualTo [] }) exitWith { [_h] call CBA_fnc_removePerFrameHandler };
		private _l = leader _g;
		private _now = time - (_rec get "t0");
		private _state = [combatBehaviour _g, combatBehaviour _l, behaviour _l];
		if (_state isNotEqualTo (_rec get "last")) then {
			private _s = _rec get "s";
			private _ka = if (isNull _s) then { -1 } else { (_l knowsAbout _s) toFixed 2 };
			(_rec get "log") pushBack [_now toFixed 2, _state, _ka];
			if ((_state select 0) == "COMBAT" && { ((_rec get "last") param [0, ""]) != "COMBAT" }) then { (_rec get "up") pushBack _now };
			if ((_state select 0) != "COMBAT" && { ((_rec get "last") param [0, ""]) == "COMBAT" }) then { (_rec get "down") pushBack _now };
			_rec set ["last", _state];
		};
	}, 0.25, _rec] call CBA_fnc_addPerFrameHandler];
	_rec
};

// Rounds off for a row.
CA_r = { if (isNil "_this") then { -1 } else { (round (_this * 100)) / 100 } };
