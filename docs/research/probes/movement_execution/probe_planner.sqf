// Which carrier plans a soldier's route without showing a mission a man who is not there? Every arm plans the same
// way from the asker's own spot, six times, 1.1 s apart, and a carrier is deleted on its answer as lib/route.sqf does
// (or after 0.15 s and five frames without one). Every frame the probe writes down where the carrier stands and who
// can see him: presence triggers by side on the asker's spot (counting anyone but him) and on the destination, the
// lists a mission reads, extended init handlers, EntityCreated, and the headless client's own view of the spot.
//   cp        calculatePath ["man", "CARELESS"], as lib/route.sqf
//   cplogic   the same, joined to a side LOGIC group in the frame of the request
//   cpnosim   the same, simulation switched off in the frame of the request
//   own       createAgent of the asker's class, hidden, undamageable, CARELESS, setDestination LEADER PLANNED
//   ownmove   the same with moveTo
//   virt      createAgent VirtualMan_F with setDestination
//   local     createVehicleLocal of the asker's class with setDestination
//   dog       createAgent Fin_random_F with moveTo
//   self      the asker's own setDestination, MOVE off
//   selfmove  the same with MOVE on
//   keepown   one agent of the asker's class for all requests, parked between them with simulation off
//   keepvirt  the same with VirtualMan_F
//   virtshow  VirtualMan_F left unhidden and kept until the next request: does anyone see, shoot or hit him?
//   cp:<class> calculatePath ["<class>", "CARELESS"], an exact class instead of the "man" preset; cp:own is the asker's
// --param "arm,arm|n|keep" picks the arms and the number of requests of each. With keep a carrier is not deleted on its
// answer or after 0.15 s but at the end of the request's 1.1 s, so that every callback and where he goes are seen.
// Cases: wall (a wall across a 14 m way), long (a 20 m barrier, 40 m way), clutter (30 m through a field of objects),
// enemy (no asker: an enemy rifleman 25 m off watches the spot, and the kept carriers park in his view).
private _say = { diag_log text format ["[TRACE] %1", _this] };
private _arms = ["cp", "cplogic", "cpnosim", "own", "ownmove", "virt", "local", "dog", "self", "selfmove", "keepown", "keepvirt"];
private _n = 6;
MX_keepAll = false;
if (_param != "") then {
	(_param splitString "|") params [["_list", ""], ["_count", ""], ["_mode", ""]];
	if (_list != "") then { _arms = _list splitString "," };
	if (_count != "") then { _n = parseNumber _count };
	MX_keepAll = _mode == "keep";
};
private _enemyCase = _case == "enemy";
if (_enemyCase) then { _arms = _arms - ["self", "selfmove"] };
private _p = [3000, 3000, 0];
private _dest = _p vectorAdd [0, 14, 0];

// What the engine's config says about the candidate classes.
{
	private _c = configFile >> "CfgVehicles" >> _x;
	[_x, isClass _c, getNumber (_c >> "side"), getText (_c >> "simulation"), getNumber (_c >> "scope"), getText (_c >> "model"), _x isKindOf "CAManBase", _x isKindOf "Animal"] call _say;
} forEach ["C_man_1", "B_Soldier_F", "VirtualMan_F", "VirtualCurator_F", "VirtualSpectator_F", "Fin_random_F", "Rabbit_F"];
["men of side LOGIC", ("getNumber (_x >> 'side') == 7 && { configName _x isKindOf 'CAManBase' } && { getNumber (_x >> 'scope') > 0 }" configClasses (configFile >> "CfgVehicles")) apply { configName _x }] call _say;

switch (_case) do {
	case "wall": { (createVehicle ["Land_CncWall4_F", _p vectorAdd [0, 6, 0], [], 0, "CAN_COLLIDE"]) setDir 0; };
	case "long": {
		_dest = _p vectorAdd [0, 40, 0];
		{ (createVehicle ["Land_CncWall4_F", _p vectorAdd [_x, 20, 0], [], 0, "CAN_COLLIDE"]) setDir 0; } forEach [-8, -4, 0, 4, 8];
	};
	case "clutter": {
		_dest = _p vectorAdd [0, 30, 0];
		private _kinds = ["Land_CncWall4_F", "Land_HBarrier_5_F", "Land_i_Shed_Ind_F", "Land_Cargo_House_V1_F", "Land_BagFence_Long_F", "Land_i_House_Small_01_V1_F", "Land_Wall_IndCnc_4_F", "Land_Cargo20_military_green_F"];
		for "_k" from 0 to 35 do {
			private _at = _p vectorAdd [-14 + (_k mod 6) * 5.6 + ((_k * 7) mod 3) - 1, 4 + floor (_k / 6) * 4.2, 0];
			if (_at distance2D _p > 3 && { _at distance2D _dest > 3 }) then {
				private _o = createVehicle [_kinds select (_k mod count _kinds), _at, [], 0, "CAN_COLLIDE"];
				_o setDir ((_k * 37) mod 180);
			};
		};
	};
};

// Triggers. On the asker's spot only someone other than him counts; on the destination anyone.
MX_trig = [];
MX_u = objNull;
private _trigs = [];
{
	_x params ["_at", "_where"];
	{
		_x params ["_who", "_interval"];
		private _t = createTrigger ["EmptyDetector", _at, false];
		_t setTriggerArea [6, 6, 0, false];
		_t setTriggerActivation [_who, "PRESENT", true];
		if (_interval >= 0) then { _t setTriggerInterval _interval; };
		private _name = format ["%1%2%3", _who, ["D", "0"] select (_interval >= 0), _where];
		_t setTriggerStatements [["this", "this && { ({ _x != MX_u } count thisList) > 0 }"] select (_where == "s"),
			format ["MX_trig pushBack ['%1', diag_frameNo, thisList apply { typeOf _x }]", _name], ""];
		_trigs pushBack _t;
	} forEach [["ANY", 0], ["CIV", 0], ["WEST", 0], ["LOGIC", 0], ["ANY", -1], ["CIV", -1], ["WEST", -1], ["LOGIC", -1]];
} forEach [[_p, "s"], [_dest, "d"]];
// Where the kept carriers wait: in view of the enemy in that case, else 400 m off.
MX_park = if (_enemyCase) then { _p vectorAdd [8, 0, 0] } else { _p vectorAdd [400, 0, 0] };
{
	private _t = createTrigger ["EmptyDetector", MX_park, false];
	_t setTriggerArea [6, 6, 0, false];
	_t setTriggerActivation [_x, "PRESENT", true];
	_t setTriggerStatements ["this", format ["MX_trig pushBack ['%1Dp', diag_frameNo, thisList apply { typeOf _x }]", _x], ""];
	_trigs pushBack _t;
} forEach ["ANY", "WEST", "LOGIC"];

MX_created = [];
addMissionEventHandler ["EntityCreated", { params ["_e"]; if (_e isKindOf "CAManBase" || { _e isKindOf "Animal" }) then { MX_created pushBack [typeOf _e, diag_frameNo] } }];
MX_inits = [];
{
	private _ev = _x;
	["All", _ev, compile format ["if ((_this select 0) isKindOf 'CAManBase' || { (_this select 0) isKindOf 'Animal' }) then { MX_inits pushBack [typeOf (_this select 0), diag_frameNo, '%1'] }", _ev], true, [], true] call CBA_fnc_addClassEventHandler;
} forEach ["Init", "InitPost"];
MX_logicGrp = createGroup [sideLogic, true];

private _enemy = objNull;
private _enemyShots = 0;
if (_enemyCase) then {
	_enemy = [east, _p vectorAdd [0, -25, 0]] call BCT_spawnUnit;
	_enemy setPosATL (_p vectorAdd [0, -25, 0]);
	_enemy setDir 0;
	_enemy disableAI "MOVE";
	_enemy allowDamage false;
	_enemy addEventHandler ["FiredMan", { MX_shots = MX_shots + 1 }];
} else {
	MX_u = [west, _p] call BCT_spawnUnit;
	MX_u setPosATL _p;
	MX_u setDir 0;
	MX_u disableAI "MOVE";
	MX_u allowDamage false;
	[[MX_u] call BCT_waitUnitInit, "asker initialised"] call BCT_assertTrue;
};
MX_shots = 0;
MX_enemy = _enemy;
MX_from = _p;
MX_dest = _dest;
MX_win = "";
{ publicVariable _x } forEach ["MX_u", "MX_from", "MX_dest", "MX_park", "MX_win"];

// The headless client's view of the two spots, written down against the request the server names in MX_win.
MX_hcSetup = {
	MX_hc = createHashMap;
	MX_hcInits = createHashMap;
	{
		["All", _x, { if ((_this select 0) isKindOf "CAManBase" || { (_this select 0) isKindOf "Animal" }) then { MX_hcInits set [MX_win, (MX_hcInits getOrDefault [MX_win, 0]) + 1] } }, true, [], true] call CBA_fnc_addClassEventHandler;
	} forEach ["Init", "InitPost"];
	addMissionEventHandler ["EntityCreated", { params ["_e"]; if (_e isKindOf "CAManBase" || { _e isKindOf "Animal" }) then {
		(MX_hc getOrDefault [MX_win, [0, 0, 0, 0, []], true]) params ["_ec", "_s", "_d", "_h", "_types"];
		(MX_hc get MX_win) set [0, _ec + 1];
		_types pushBackUnique typeOf _e;
	} }];
	addMissionEventHandler ["EachFrame", {
		if (MX_win == "") exitWith {};
		private _r = MX_hc getOrDefault [MX_win, [0, 0, 0, 0, []], true];
		private _s = (MX_from nearEntities [["CAManBase", "Animal"], 4]) select { _x != MX_u };
		private _d = (MX_dest nearEntities [["CAManBase", "Animal"], 4]);
		if (_s isNotEqualTo []) then { _r set [1, (_r select 1) + 1]; };
		if (_d isNotEqualTo []) then { _r set [2, (_r select 2) + 1]; };
		{ if !(isObjectHidden _x) then { _r set [3, (_r select 3) + 1]; }; (_r select 4) pushBackUnique typeOf _x; } forEach (_s + _d);
	}];
};
MX_hcReport = {
	{ diag_log text format ["[HCROW] %1", toJSON [_x, _y + [MX_hcInits getOrDefault [_x, 0]]]] } forEach MX_hc;
};
if (_hc) then {
	{ publicVariable _x } forEach ["MX_hcSetup", "MX_hcReport"];
	[[], { call MX_hcSetup }] remoteExec ["call", owner HC1];
};

// Carriers. Each returns the object that plans; the request record is on it as MX_req.
MX_onPath = {
	params ["_c", "_path"];
	private _r = _c getVariable ["MX_req", createHashMap];
	if (_r isEqualTo createHashMap) exitWith {};
	_r set ["calls", (_r get "calls") + 1];
	// Every callback: frame, points, how far its last point and the carrier are from the destination.
	(_r get "callLog") pushBack [diag_frameNo - (_r get "f0"), count _path, if (_path isEqualTo []) then { -1 } else { round ((_path select -1) distance2D (_r get "to")) },
		(round (((getPosASL _c) distance2D (_r get "to")) * 10)) / 10];
	if ((_r get "ansF") >= 0 || { count _path < 2 }) exitWith {};
	_r set ["ansF", diag_frameNo - (_r get "f0")];
	_r set ["ansT", time - (_r get "t0")];
	_r set ["path", _path];
	_r set ["atAnswer", (getPosATL _c) distance2D (_r get "to")];
	if (MX_keepAll) exitWith {};
	_c setVariable ["MX_req", nil];
	_r call MX_release;
};
MX_release = {
	private _r = _this;
	private _c = _r get "c";
	if (isNull _c) exitWith {};
	switch (true) do {
		case ((_r get "arm") in ["self", "selfmove", "virtshow"]): {};
		case ((_r get "arm") in ["keepown", "keepvirt"]): {
			_c setPosATL MX_park;
			_c enableSimulation false;
		};
		default { deleteVehicle _c; };
	};
	_r set ["released", diag_frameNo - (_r get "f0")];
};
MX_keep = createHashMap;
MX_make = {
	params ["_arm", "_from", "_to"];
	private _carrier = objNull;
	private _agentOf = {
		params ["_type", ["_hide", true]];
		private _a = createAgent [_type, ASLToATL _from, [], 0, "CAN_COLLIDE"];
		_a setPosASL _from;
		if (_hide) then { hideObjectGlobal _a; };
		_a allowDamage false;
		if (_a isKindOf "CAManBase") then { _a setBehaviour "CARELESS"; };
		_a
	};
	if (_arm select [0, 3] == "cp:") then {
		private _class = _arm select [3];
		if (_class == "own") then { _class = typeOf ([MX_u, MX_enemy] select isNull MX_u) };
		_carrier = calculatePath [_class, "CARELESS", ASLToATL _from, ASLToATL _to];
	};
	switch (_arm) do {
		case "cp"; case "cplogic"; case "cpnosim": {
			_carrier = calculatePath ["man", "CARELESS", ASLToATL _from, ASLToATL _to];
			if (_arm == "cplogic") then { [_carrier] joinSilent MX_logicGrp; };
			if (_arm == "cpnosim") then { _carrier enableSimulation false; };
		};
		case "own"; case "ownmove": {
			_carrier = [typeOf ([MX_u, MX_enemy] select isNull MX_u)] call _agentOf;
		};
		case "virt": { _carrier = ["VirtualMan_F"] call _agentOf; };
		case "virtshow": { _carrier = ["VirtualMan_F", false] call _agentOf; };
		case "dog": { _carrier = ["Fin_random_F"] call _agentOf; };
		case "local": {
			_carrier = createVehicleLocal [typeOf ([MX_u, MX_enemy] select isNull MX_u), ASLToATL _from, [], 0, "CAN_COLLIDE"];
			_carrier setPosASL _from;
			_carrier allowDamage false;
		};
		case "self"; case "selfmove": {
			_carrier = MX_u;
			if (_arm == "selfmove") then { MX_u enableAI "MOVE"; };
		};
		case "keepown"; case "keepvirt": {
			_carrier = MX_keep getOrDefault [_arm, objNull];
			if (isNull _carrier) then {
				_carrier = [[typeOf ([MX_u, MX_enemy] select isNull MX_u), "VirtualMan_F"] select (_arm == "keepvirt")] call _agentOf;
				MX_keep set [_arm, _carrier];
				_carrier addEventHandler ["PathCalculated", { _this call MX_onPath }];
			};
			_carrier enableSimulation true;
			_carrier setPosASL _from;
		};
	};
	if (isNull _carrier) exitWith { objNull };
	if !(_arm in ["keepown", "keepvirt", "self", "selfmove"]) then { _carrier addEventHandler ["PathCalculated", { _this call MX_onPath }]; };
	if !(_arm in ["cp", "cplogic", "cpnosim"] || { _arm select [0, 3] == "cp:" }) then {
		if (_arm in ["ownmove", "dog"]) then { _carrier moveTo (ASLToATL _to) } else { _carrier setDestination [ASLToATL _to, "LEADER PLANNED", true] };
	};
	_carrier
};
if (!isNull MX_u) then { MX_u addEventHandler ["PathCalculated", { if ((MX_u getVariable ["MX_req", createHashMap]) isNotEqualTo createHashMap) then { _this call MX_onPath } }]; };

// Every frame of a request: where the carrier stands and who lists him.
MX_cur = createHashMap;
MX_ka = 0;
private _pfh = [{
	private _r = MX_cur;
	if (_r isEqualTo createHashMap) exitWith {};
	private _c = _r get "c";
	if (!isNull MX_enemy) then {
		{ if (!isNull _x) then { MX_ka = MX_ka max (MX_enemy knowsAbout _x) } } forEach (values MX_keep);
		if (!isNull _c) then { _r set ["ka", (_r getOrDefault ["ka", 0]) max (MX_enemy knowsAbout _c)] };
	};
	if (isNull _c || { _c == MX_u }) exitWith {};
	_r set ["frames", (_r get "frames") + 1];
	private _at = getPosASL _c;
	private _key = switch (true) do {
		case (_at distance2D (_r get "from") < 1): { "atStart" };
		case (_at distance2D (_r get "to") < 2.5): { "atDest" };
		default { "elsewhere" };
	};
	_r set [_key, (_r get _key) + 1];
	{
		_x params ["_name", "_code"];
		if (call _code) then { _r set [_name, 1]; };
	} forEach [
		["allUnits", { _c in allUnits }], ["unitsSide", { _c in units west || { _c in units east } }], ["unitsCiv", { _c in units civilian }],
		["agents", { _c in (agents apply { agent _x }) }], ["entities", { _c in entities "CAManBase" }],
		["near", { _c in ((_r get "from") nearEntities [["CAManBase", "Animal"], 4]) || { _c in ((_r get "to") nearEntities [["CAManBase", "Animal"], 4]) } }]
	];
	if ((_r get "arm") == "virtshow" && { (_r getOrDefault ["rays", -1]) < 0 }) then {
		private _chest = _at vectorAdd [0, 0, 1.2];
		private _hits = 0;
		{
			private _o = _chest vectorAdd [5 * sin _x, 5 * cos _x, 0];
			if ((lineIntersectsSurfaces [_o, _chest vectorAdd [-0.5 * sin _x, -0.5 * cos _x, 0], objNull, objNull, true, -1, "FIRE", "GEOM"]) findIf { (_x select 2) == _c || { (_x select 3) == _c } } >= 0) then { _hits = _hits + 1 };
			if ((lineIntersectsSurfaces [_o, _chest vectorAdd [-0.5 * sin _x, -0.5 * cos _x, 0], objNull, objNull, true, -1, "VIEW", "GEOM"]) findIf { (_x select 2) == _c || { (_x select 3) == _c } } >= 0) then { _hits = _hits + 10 };
		} forEach [0, 90, 180, 270];
		_r set ["rays", _hits];
		_r set ["boxes", str ([_c, "Geometry"] call { params ["_c", "_l"]; (boundingBoxReal [_c, _l]) select 2 }) + "/" + str ((boundingBoxReal [_c, "FireGeometry"]) select 2)];
	};
	if ((_r get "side") == "") then {
		_r set ["side", str side _c];
		_r set ["type", typeOf _c];
		_r set ["model", (getModelInfo _c) select 0];
		_r set ["hidden", isObjectHidden _c];
		_r set ["local", local _c];
		_r set ["sim", simulationEnabled _c];
		_r set ["mission", _c in allMissionObjects "CAManBase"];
		_r set ["grp", str group _c];
		_r set ["bc", !isNil { _c getVariable "bcombat_initialized" }];
	};
}, 0] call CBA_fnc_addPerFrameHandler;

sleep 1;
private _rows = [];
private _t00 = time;
private _f00 = diag_frameNo;
{
	private _arm = _x;
	for "_i" from 1 to _n do {
		private _from = AGLToASL _p;
		private _to = AGLToASL _dest;
		if (!isNull MX_u) then { MX_u setPosASL _from; MX_u setDir 0; };
		MX_win = format ["%1-%2", _arm, _i];
		publicVariable "MX_win";
		sleep 0.1;
		private _e0 = count MX_created;
		private _s0 = MX_shots;
		private _i0 = count MX_inits;
		isNil {
			private _r = createHashMapFromArray [["arm", _arm], ["i", _i], ["from", _from], ["to", _to], ["f0", diag_frameNo], ["t0", time], ["calls", 0], ["callLog", []], ["frames", 0],
				["atStart", 0], ["atDest", 0], ["elsewhere", 0], ["side", ""], ["ansF", -1], ["ansT", -1], ["path", []], ["released", -1]];
			private _t = diag_tickTime;
			private _c = [_arm, _from, _to] call MX_make;
			_r set ["ms", (diag_tickTime - _t) * 1000];
			_r set ["c", _c];
			if (!isNull _c) then {
				_c setVariable ["MX_req", _r];
				if !(_arm in ["self", "selfmove", "virtshow"] || { MX_keepAll }) then {
					[{ params ["_r", "_t", "_f"]; ((_r get "ansF") >= 0) || { time >= _t && { diag_frameNo >= _f } } }, {
						params ["_r"];
						if ((_r get "ansF") < 0) then { (_r get "c") setVariable ["MX_req", nil]; _r call MX_release; };
					}, [_r, time + 0.15, diag_frameNo + 5]] call CBA_fnc_waitUntilAndExecute;
				};
			};
			MX_cur = _r;
		};
		sleep 1.1;
		private _r = MX_cur;
		MX_cur = createHashMap;
		if (_arm in ["self", "selfmove"]) then {
			MX_u setVariable ["MX_req", nil];
			doStop MX_u;
			MX_u disableAI "MOVE";
			_r set ["moved", (getPosASL MX_u) distance2D _from];
			MX_u setPosASL _from;
		};
		private _left = !isNull (_r get "c") && { !((_arm in ["self", "selfmove", "keepown", "keepvirt"])) };
		if (_left || { _arm == "virtshow" }) then { deleteVehicle (_r get "c"); };
		private _path = _r get "path";
		private _len = 0;
		for "_k" from 1 to count _path - 1 do { _len = _len + ((_path select (_k - 1)) distance2D (_path select _k)); };
		_r set ["left", _left];
		_r set ["len", _len];
		_r set ["n", count _path];
		_r set ["endD", if (_path isEqualTo []) then { -1 } else { (_path select -1) distance2D _to }];
		_r set ["startD", if (_path isEqualTo []) then { -1 } else { (_path select 0) distance2D _from }];
		_r set ["ec", (count MX_created) - _e0];
		_r set ["init", ((MX_inits select [_i0]) apply { (_x select 0) + " " + (_x select 2) }) joinString ";"];
		_r set ["fNext", diag_frameNo];
		_r set ["shots", MX_shots - _s0];
		_rows pushBack _r;
	};
} forEach _arms;
MX_win = "";
publicVariable "MX_win";
[_pfh] call CBA_fnc_removePerFrameHandler;
sleep 0.5;
private _fps = (diag_frameNo - _f00) / ((time - _t00) max 0.01);
private _r2 = { (round (_this * 1000)) / 1000 };
{
	private _r = _x;
	private _f = _r get "f0";
	private _next = _r get "fNext";
	private _hits = (MX_trig select { (_x select 1) >= _f && { (_x select 1) < _next } }) apply { _x select 0 };
	private _flags = ["allUnits", "unitsSide", "unitsCiv", "agents", "entities", "near"] select { _r getOrDefault [_x, 0] > 0 };
	[["arm", _r get "arm"], ["i", _r get "i"], ["fps", round _fps], ["ms", (_r get "ms") call _r2], ["calls", _r get "calls"], ["ansF", _r get "ansF"], ["ansT", (_r get "ansT") call _r2],
		["n", _r get "n"], ["len", (_r get "len") call _r2], ["endD", (_r get "endD") call _r2], ["startD", (_r get "startD") call _r2], ["atAnswer", (_r getOrDefault ["atAnswer", -1]) call _r2],
		["frames", _r get "frames"], ["atStart", _r get "atStart"], ["atDest", _r get "atDest"], ["elsewhere", _r get "elsewhere"], ["released", _r get "released"], ["left", _r get "left"],
		["side", _r get "side"], ["type", _r get "type"], ["model", _r getOrDefault ["model", ""]], ["callLog", str (_r get "callLog")], ["hidden", _r getOrDefault ["hidden", ""]], ["local", _r getOrDefault ["local", ""]], ["sim", _r getOrDefault ["sim", ""]],
		["grp", _r getOrDefault ["grp", ""]], ["mission", _r getOrDefault ["mission", ""]], ["bc", _r getOrDefault ["bc", ""]], ["lists", _flags joinString " "],
		["ec", _r get "ec"], ["init", _r get "init"], ["trig", (_hits arrayIntersect _hits) joinString " "], ["moved", (_r getOrDefault ["moved", -1]) call _r2],
		["ka", (_r getOrDefault ["ka", -1]) call _r2], ["shots", _r get "shots"], ["rays", _r getOrDefault ["rays", -1]], ["geo", _r getOrDefault ["boxes", ""]]] call MX_row;
	["path", _r get "arm", _r get "i", ((_r get "path") select [0, 14]) apply { [round ((_x select 0) - (_p select 0)), round ((_x select 1) - (_p select 1))] }] call _say;
} forEach _rows;
["park triggers", MX_trig select { "Dp" in (_x select 0) }] call _say;
["enemy", MX_ka, MX_shots] call _say;
["kept", MX_keep apply { [_x, isNull _y, if (isNull _y) then { [] } else { getPosATL _y }] }] call _say;
if (_hc) then {
	[[], { call MX_hcReport }] remoteExec ["call", owner HC1];
	sleep 2;
};
{ deleteVehicle _x } forEach ((values MX_keep) + _trigs);
true
