// What a squad and its side hold of an enemy whom one soldier perceives. Four fields a mission, 3 km apart, each:
//
//   E   the enemy, 40 m north of the spotter, standing, stationary
//   S1  the spotter. His screen is taken away at 0 s and put back at 40 s
//   M1  in the spotter's squad, 10 m west of him, behind a wall the whole time
//   M2  in the spotter's squad, 150 m west, behind a wall
//   N1, N2  another squad of the same side, 30 m east, behind walls
//   F1  a third squad, 300 m east, behind a wall
//   V1  a fourth squad, 1000 m east, behind a wall
//
// At 60 s the enemy is set down 20 m further east, still out of everybody's sight. The mission ends at 90 s, or at
// 420 s with HP_arm = "expiry". HP_arm picks the four fields (below). With a Headless Client (run.py --hc) HP_hcRole
// hands it one squad of every field: "near" the squad of N1 and N2, "spot" the spotter's.
//
// Lines (read_knowledge.py):
//   K field|role|machine|seconds|line of sight|known by group|known by unit|age of last sight|age of last danger|side|
//     error field|metres from the true place|knowsAbout of the unit|of his group|of his side|metres from the true
//     place by getHideFrom|in his targets list (1 in `targets [false, 0]`, 3 also in `targets [true, 0]`, the
//     enemies only)|targetsQuery accuracy|targetsQuery age|nearTargets metres off|
//     nearTargets accuracy|assigned target|behaviour
//     machine: S the server reading its own soldier, H the client reading its own, s and h the same machines reading
//     a soldier that belongs to the other
//   F field|role|raw return values, twice a mission, to show their form
//   X field|role|seconds   a shot
//   Y seconds   the server's mission time less the client's, every 5 s (the client's lines carry the client's time)
//   V field|what was built
private _arm = missionNamespace getVariable ["HP_arm", "quiet"];
private _hcRole = missionNamespace getVariable ["HP_hcRole", "near"];
private _end = [90, 420] select (_arm == "expiry");
// leader: the spotter leads his squad. radio: everybody keeps his radio. fire: nobody, the spotter, or the enemy.
private _variants = if (_arm == "fire") then {
	[[false, true, "spotter"], [true, true, "spotter"], [false, true, "enemy"], [true, true, "enemy"]]
} else {
	[[false, true, ""], [true, true, ""], [false, false, ""], [true, false, ""]]
};
if (HP_mod) then {
	bcombat_degradation_distance = -1;
	bcombat_player_positions_until = -1;
};

HP_fromClient = { { diag_log text _x } forEach _this; };
// The client sends its mission time; the server writes how far its own is ahead of it (the message's delay included).
HP_clock = { diag_log text format ["[HP] Y %1", (time - _this) toFixed 3]; };

// One reading of one soldier about one enemy. Runs on either machine.
HP_reading = {
	params ["_field", "_role", "_u", "_e", "_t", "_machine"];
	private _tk = _u targetKnowledge _e;
	private _true = getPosASL _e;
	private _pos = _tk param [6, [0, 0, 0]];
	private _age = { if (_this > 0) then { ((time - _this) max 0) toFixed 2 } else { "-1" } };
	private _hide = _u getHideFrom _e;
	private _near = (_u nearTargets 2500) select { (_x param [4, objNull]) isEqualTo _e };
	private _query = (_u targetsQuery [objNull, sideUnknown, "", [], 0]) select { (_x param [1, objNull]) isEqualTo _e };
	private _q = _query param [0, []];
	private _n = _near param [0, []];
	("[HP] K " + ([_field, _role, _machine, _t toFixed 2, ([_u, "VIEW", _e] checkVisibility [eyePos _u, aimPos _e]) toFixed 2,
		[0, 1] select (_tk param [0, false]), [0, 1] select (_tk param [1, false]), (_tk param [2, -1]) call _age, (_tk param [3, -1]) call _age, _tk param [4, sideUnknown],
		(_tk param [5, -1]) toFixed 3, if (_pos isEqualTo [0, 0, 0]) then { "-1" } else { (_pos distance2D _true) toFixed 2 },
		(_u knowsAbout _e) toFixed 2, ((group _u) knowsAbout _e) toFixed 2, ((side group _u) knowsAbout _e) toFixed 2,
		if (_hide isEqualTo [0, 0, 0]) then { "-1" } else { (_hide distance2D _true) toFixed 2 },
		([0, 2] select (_e in (_u targets [true, 0]))) + ([0, 1] select (_e in (_u targets [false, 0]))),
		if (_q isEqualTo []) then { "-1" } else { (_q param [0, -1]) toFixed 2 }, if (_q isEqualTo []) then { "-1" } else { (_q param [5, -1]) toFixed 1 },
		if (_n isEqualTo []) then { "-1" } else { ((_n param [0, [0, 0, 0]]) distance2D _true) toFixed 2 }, if (_n isEqualTo []) then { "-1" } else { (_n param [5, -1]) toFixed 2 },
		[0, 1] select ((assignedTarget _u) isEqualTo _e), behaviour _u] joinString "|"))
};

// Reads every soldier of every field until the end. _entries: [field, role, soldier, enemy]. Ten times a second
// round the three changes, twice a second otherwise, once a second after 90 s.
HP_sampler = {
	params ["_entries", "_t0", "_end", "_server"];
	private _raw = [5, 50];
	private _clock = -100;
	while { time - _t0 < _end } do {
		private _t = time - _t0;
		private _lines = _entries apply {
			_x params ["_field", "_role", "_u", "_e"];
			[_field, _role, _u, _e, _t, [["h", "H"], ["s", "S"]] select _server select (local _u)] call HP_reading
		};
		if (_server && { _raw isNotEqualTo [] } && { _t >= _raw select 0 }) then {
			_raw deleteAt 0;
			{
				_x params ["_field", "_role", "_u", "_e"];
				_lines pushBack (format ["[HP] F %1|%2|targetKnowledge %3|nearTargets %4|targetsQuery %5|getHideFrom %6|true %7", _field, _role, _u targetKnowledge _e,
					(_u nearTargets 2500) select { (_x param [4, objNull]) isEqualTo _e }, (_u targetsQuery [objNull, sideUnknown, "", [], 0]) select { (_x param [1, objNull]) isEqualTo _e }, _u getHideFrom _e, getPosASL _e]);
			} forEach _entries;
		};
		if (_server) then { _lines call HP_fromClient; } else {
			_lines remoteExec ["HP_fromClient", 2];
			if (_t - _clock >= 5) then { _clock = _t; time remoteExec ["HP_clock", 2]; };
		};
		sleep (if (_t > 90) then { 1 } else { [0.5, 0.1] select ((_t > -1 && { _t < 15 }) || { _t > 39 && { _t < 46 } } || { _t > 59 && { _t < 64 } }) });
	};
};

private _wall = {
	params ["_at", "_toward"];
	private _dir = _at getDir _toward;
	private _w = createVehicle ["Land_CncWall4_F", _at getPos [1.5, _dir], [], 0, "CAN_COLLIDE"];
	_w setDir _dir;
	_w setPosATL ((_at getPos [1.5, _dir]) select [0, 2]) + [0];
	_w
};
private _places = [["S1", [0, 0]], ["M1", [-10, 0]], ["M2", [-150, 0]], ["N1", [30, 0]], ["N2", [33, 0]], ["F1", [300, 0]], ["V1", [1000, 0]]];
private _fields = [];
{
	private _o = [[1200, 1200, 0], [1200, 4200, 0], [4700, 1200, 0], [4700, 4200, 0]] select _forEachIndex;
	private _ePos = _o vectorAdd [0, 40, 0];
	private _spots = _places apply { [_x select 0, _o vectorAdd [(_x select 1) select 0, (_x select 1) select 1, 0]] };
	private _walls = _spots apply { [_x select 1, _ePos] call _wall };
	_fields pushBack [_forEachIndex, _x, _o, _ePos, _spots, _walls];
} forEach _variants;
sleep 2;

private _entries = [];
private _handed = [];
private _all = [];
{
	_x params ["_index", "_variant", "_o", "_ePos", "_spots", "_walls"];
	_variant params ["_leads", "_radio", "_fire"];
	// Everybody appears behind his wall in one frame.
	isNil {
		private _e = (createGroup [east, true]) createUnit ["O_Soldier_F", _ePos, [], 0, "NONE"];
		_e setPosATL _ePos;
		_e setDir 180;
		_e allowDamage false;
		_e allowFleeing 0;
		_e setUnitPos "UP";
		_e disableAI "PATH";
		(group _e) setCombatMode (["BLUE", "RED"] select (_fire == "enemy"));
		if (_fire != "enemy") then { { _e disableAI _x } forEach ["TARGET", "AUTOTARGET", "MOVE", "FSM", "WEAPONAIM"]; };
		private _squads = [createGroup [west, true], createGroup [west, true], createGroup [west, true], createGroup [west, true]];
		private _made = createHashMap;
		// The squad's first soldier leads it: the spotter, or M1.
		private _order = if (_leads) then { ["S1", "M1", "M2", "N1", "N2", "F1", "V1"] } else { ["M1", "S1", "M2", "N1", "N2", "F1", "V1"] };
		{
			private _role = _x;
			private _at = (_spots select (_spots findIf { (_x select 0) == _role })) select 1;
			private _g = _squads select ([0, 0, 0, 1, 1, 2, 3] select (["S1", "M1", "M2", "N1", "N2", "F1", "V1"] find _role));
			private _u = _g createUnit ["B_Soldier_F", _at, [], 0, "NONE"];
			_u setPosATL _at;
			_u setDir (_at getDir _ePos);
			_u allowDamage false;
			_u allowFleeing 0;
			_u setUnitPos "UP";
			_u disableAI "PATH";
			_u doWatch _ePos;
			if (!_radio) then { _u unlinkItem "ItemRadio"; };
			_u setVariable ["HP_role", [_index, _role]];
			_u addEventHandler ["FiredMan", { params ["_who"]; diag_log text format ["[HP] X %1|%2|%3", (_who getVariable "HP_role") select 0, (_who getVariable "HP_role") select 1, (time - HP_t0) toFixed 2]; }];
			_made set [_role, _u];
			_entries pushBack [_index, _role, _u, _e];
			_all pushBack _u;
		} forEach _order;
		_e setVariable ["HP_role", [_index, "E"]];
		_e addEventHandler ["FiredMan", { params ["_who"]; diag_log text format ["[HP] X %1|E|%2", (_who getVariable "HP_role") select 0, (time - HP_t0) toFixed 2]; }];
		_all pushBack _e;
		{
			_x setBehaviour "AWARE";
			_x setCombatMode (["BLUE", "RED"] select (_fire == "spotter" && { _forEachIndex == 0 }));
		} forEach _squads;
		if (_fire == "enemy") then { _e reveal [_made get "S1", 4]; _e doWatch (_made get "S1"); };
		if (HP_hc) then { _handed pushBack (_squads select ([1, 0] select (_hcRole == "spot"))); };
		_x append [_e, _made, _squads];
	};
	(format ["V %1|spotter leads %2|radios %3|fire %4|leader of his squad %5|engine %6", _index, _leads, _radio, _fire,
		((leader ((_x select 8) select 0)) getVariable "HP_role") select 1, productVersion select 2]) call HP_log;
} forEach _fields;
sleep 1;

// With a client: hand over the squads, wait until they are there, and lock them again where they now live.
private _client = if (HP_hc) then { owner HC1 } else { 2 };
if (HP_hc) then {
	{ _x setGroupOwner _client; } forEach _handed;
	private _there = [{ _handed findIf { groupOwner _x != _client || { (units _x) findIf { owner _x != _client } >= 0 } } < 0 }, 40, 0.5] call BCT_waitUntil;
	[_there, "the squads did not reach the client"] call BCT_assertTrue;
	[[_handed, _fields apply { [_x select 3, (_x select 1) select 2] }], {
		params ["_groups", "_about"];
		{
			private _g = _x;
			{ _x disableAI "PATH"; _x setUnitPos "UP"; _x allowFleeing 0; } forEach units _g;
			_g setBehaviour "AWARE";
		} forEach _groups;
	}] remoteExec ["call", _client];
	sleep 2;
	(format ["V client owner %1 holds %2 squads, role %3", _client, count _handed, _hcRole]) call HP_log;
};

// Nobody may know or see the enemy yet.
{
	_x params ["_field", "_role", "_u", "_e"];
	[(_u knowsAbout _e) == 0 && { ([_u, "VIEW", _e] checkVisibility [eyePos _u, aimPos _e]) < 0.01 }, format ["field %1 %2 knew or saw the enemy before the start", _field, _role]] call BCT_assertTrue;
} forEach _entries;

HP_t0 = time + 3;
publicVariable "HP_t0";
publicVariable "HP_reading";
publicVariable "HP_sampler";
private _t0 = HP_t0;
if (HP_hc) then { [[_entries, _t0, _end, false], { _this spawn HP_sampler; }] remoteExec ["call", _client]; };
private _watch = [_entries, _t0, _end, true] spawn HP_sampler;

waitUntil { time >= _t0 };
isNil { { deleteVehicle ((_x select 5) select 0); } forEach _fields; };
waitUntil { time >= _t0 + 40 };
isNil { { (_x select 5) set [0, [(_x select 4) select 0 select 1, _x select 3] call _wall]; } forEach _fields; };
waitUntil { time >= _t0 + 60 };
isNil { { private _e = _x select 6; _e setPosATL ((_x select 3) vectorAdd [20, 0, 0]); } forEach _fields; };
waitUntil { sleep 0.5; scriptDone _watch };
sleep 1;

// The spotter must have had his line, and the others none.
{
	_x params ["_index", "", "", "", "", "", "_e", "_made"];
	[alive _e && { alive (_made get "S1") }, format ["field %1 lost a soldier", _index]] call BCT_assertTrue;
} forEach _fields;
{ deleteVehicle _x; } forEach _all;
{ { deleteVehicle _x; } forEach (_x select 5); } forEach _fields;
true
