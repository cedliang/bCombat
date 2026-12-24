// The asker belongs to the headless client, which plans his route, as it does for every soldier it owns. What does
// the server see of the carrier: presence triggers by side on the asker's spot (counting anyone but the men placed
// there) and on the destination, EntityCreated, extended init handlers, men within 4 m of either spot, and whether a
// carrier there is hidden? An enemy rifleman of the server watches the spot from 25 m: does he come to know a carrier,
// list him among his targets or turn to him? The asker, a squadmate 0.8 m east of him on the headless client and a
// soldier of the server 0.8 m west, all captive so that the enemy holds his fire, are watched for being pushed aside.
// Run with --fps.
//   cp         calculatePath ["man", "CARELESS"], as on master
//   cp:<class> calculatePath with that exact class
//   virt       createAgent VirtualMan_F, hidden on the headless client, undamageable, setDestination LEADER PLANNED
//   none       no request: the control for displacement and for the enemy's turning
// Cases: wall (a wall across a 14 m way), long (a 20 m barrier, 40 m way). --param "arm,arm|n".
private _say = { diag_log text format ["[TRACE] %1", _this] };
if (!_hc) exitWith { ["needs --fps or --hc"] call _say; false };
private _arms = ["cp", "virt"];
private _n = 10;
if (_param != "") then {
	(_param splitString "|") params [["_list", ""], ["_count", ""]];
	if (_list != "") then { _arms = _list splitString "," };
	if (_count != "") then { _n = parseNumber _count };
};
private _p = [3000, 3000, 0];
private _dest = _p vectorAdd [0, 14, 0];
switch (_case) do {
	case "wall": { (createVehicle ["Land_CncWall4_F", _p vectorAdd [0, 6, 0], [], 0, "CAN_COLLIDE"]) setDir 0; };
	case "long": {
		_dest = _p vectorAdd [0, 40, 0];
		{ (createVehicle ["Land_CncWall4_F", _p vectorAdd [_x, 20, 0], [], 0, "CAN_COLLIDE"]) setDir 0; } forEach [-8, -4, 0, 4, 8];
	};
};
MX_u = objNull;
MX_mate = objNull;
MX_win = "";
MX_seen = createHashMap;
MX_note = {
	params ["_key", "_what"];
	if (MX_win == "") exitWith {};
	private _r = MX_seen getOrDefault [MX_win, createHashMap, true];
	_r set [_key, (_r getOrDefault [_key, 0]) + 1];
	if (_what != "") then { (_r getOrDefault ["types", [], true]) pushBackUnique _what };
};
MX_max = {
	params ["_key", "_v"];
	if (MX_win == "") exitWith {};
	private _r = MX_seen getOrDefault [MX_win, createHashMap, true];
	_r set [_key, (_r getOrDefault [_key, 0]) max _v];
};

// The soldier of the server beside the spot, and the enemy watching it.
MX_nb = [west, _p vectorAdd [-0.8, 0, 0]] call BCT_spawnUnit;
MX_nb setPosATL (_p vectorAdd [-0.8, 0, 0]);
MX_nb setDir 0;
MX_enemy = [east, _p vectorAdd [0, -25, 0]] call BCT_spawnUnit;
MX_enemy setPosATL (_p vectorAdd [0, -25, 0]);
MX_enemy setDir 0;
{ _x disableAI "MOVE"; _x allowDamage false; } forEach [MX_nb, MX_enemy];
MX_nb setCaptive true;
MX_enemy addEventHandler ["FiredMan", { ["shots", ""] call MX_note }];
[[MX_nb] call BCT_waitUnitInit, "neighbour initialised"] call BCT_assertTrue;
[[MX_enemy] call BCT_waitUnitInit, "enemy initialised"] call BCT_assertTrue;
publicVariable "MX_nb";
MX_known = [MX_nb];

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
		_t setTriggerStatements [["this", "this && { ({ !(_x in MX_known) } count thisList) > 0 }"] select (_where == "s"),
			format ["['%1', ''] call MX_note", _name], ""];
		_trigs pushBack _t;
	} forEach [["ANY", 0], ["CIV", 0], ["WEST", 0], ["LOGIC", 0], ["ANY", -1], ["CIV", -1], ["WEST", -1], ["LOGIC", -1]];
} forEach [[_p, "s"], [_dest, "d"]];
addMissionEventHandler ["EntityCreated", { params ["_e"]; if (_e isKindOf "CAManBase") then { ["created", typeOf _e] call MX_note } }];
{ ["All", _x, compile format ["if ((_this select 0) isKindOf 'CAManBase') then { ['%1', ''] call MX_note }", _x], true, [], true] call CBA_fnc_addClassEventHandler } forEach ["Init", "InitPost"];
MX_from = _p;
MX_dest = _dest;
MX_nb0 = getPosASL MX_nb;
MX_dir0 = getDir MX_enemy;
private _pfh = [{
	if (MX_win == "") exitWith {};
	private _s = (MX_from nearEntities [["CAManBase"], 4]) select { !(_x in MX_known) };
	private _d = MX_dest nearEntities [["CAManBase"], 4];
	if (_s isNotEqualTo []) then { ["nearStart", typeOf (_s select 0)] call MX_note };
	if (_d isNotEqualTo []) then { ["nearDest", typeOf (_d select 0)] call MX_note };
	private _targets = MX_enemy targets [false, 100];
	{
		if !(isObjectHidden _x) then { ["unhidden", ""] call MX_note };
		["ka", MX_enemy knowsAbout _x] call MX_max;
		if (_x in _targets) then { ["target", ""] call MX_note };
		if (getAttackTarget MX_enemy == _x || { assignedTarget MX_enemy == _x }) then { ["attack", ""] call MX_note };
	} forEach _s;
	["nbMoved", (getPosASL MX_nb) distance2D MX_nb0] call MX_max;
	private _turn = abs ((getDir MX_enemy) - MX_dir0);
	["turn", _turn min (360 - _turn)] call MX_max;
	["kaAsker", MX_enemy knowsAbout MX_u] call MX_max;
}, 0] call CBA_fnc_addPerFrameHandler;

// On the headless client.
MX_hcRun = {
	params ["_arms", "_n", "_p", "_dest"];
	private _grp = createGroup [west, true];
	private _u = _grp createUnit ["B_Soldier_F", _p, [], 0, "CAN_COLLIDE"];
	private _m = _grp createUnit ["B_Soldier_F", _p vectorAdd [0.8, 0, 0], [], 0, "CAN_COLLIDE"];
	_u setPosATL _p;
	_m setPosATL (_p vectorAdd [0.8, 0, 0]);
	{ _x setDir 0; _x disableAI "MOVE"; _x allowDamage false; _x setCaptive true; } forEach [_u, _m];
	MX_u = _u;
	MX_mate = _m;
	{ publicVariable _x } forEach ["MX_u", "MX_mate"];
	waitUntil { sleep 0.1; _u getVariable ["bcombat_init_done", false] && { _m getVariable ["bcombat_init_done", false] } };
	sleep 2;
	{
		private _arm = _x;
		for "_i" from 1 to _n do {
			MX_win = format ["%1-%2", _arm, _i];
			publicVariable "MX_win";
			sleep 0.3;
			private _from = getPosASL _u;
			private _to = AGLToASL _dest;
			private _u0 = getPosASL _u;
			private _m0 = getPosASL _m;
			MX_req = createHashMapFromArray [["f0", diag_frameNo], ["t0", time], ["ansF", -1], ["n", 0], ["endD", -1], ["calls", 0], ["ms", 0], ["c", objNull], ["type", ""], ["hidden", ""]];
			if (_arm != "none") then {
				isNil {
					private _t = diag_tickTime;
					private _c = switch (true) do {
						case (_arm == "cp"): { calculatePath ["man", "CARELESS", ASLToATL _from, ASLToATL _to] };
						case (_arm select [0, 3] == "cp:"): { calculatePath [_arm select [3], "CARELESS", ASLToATL _from, ASLToATL _to] };
						default {
							private _a = createAgent ["VirtualMan_F", ASLToATL _from, [], 0, "CAN_COLLIDE"];
							_a setPosASL _from;
							hideObject _a;
							_a allowDamage false;
							_a setBehaviour "CARELESS";
							_a
						};
					};
					_c addEventHandler ["PathCalculated", {
						params ["_c", "_path"];
						MX_req set ["calls", (MX_req get "calls") + 1];
						if (count _path < 2 || { (MX_req get "ansF") >= 0 }) exitWith {};
						MX_req set ["ansF", diag_frameNo - (MX_req get "f0")];
						MX_req set ["n", count _path];
						MX_req set ["endD", (_path select -1) distance2D (MX_req get "to")];
						deleteVehicle _c;
					}];
					if (_arm == "virt") then { _c setDestination [ASLToATL _to, "LEADER PLANNED", true]; };
					MX_req set ["ms", (diag_tickTime - _t) * 1000];
					MX_req set ["to", _to];
					MX_req set ["c", _c];
					MX_req set ["type", typeOf _c];
					MX_req set ["hidden", isObjectHidden _c];
					[{ params ["_c", "_t", "_f"]; isNull _c || { time >= _t && { diag_frameNo >= _f } } }, { deleteVehicle (_this select 0) },
						[_c, time + 0.15, diag_frameNo + 5]] call CBA_fnc_waitUntilAndExecute;
				};
			};
			// Pushed aside: the largest distance from where he stood, in the request's 1.1 s.
			private _du = 0;
			private _dm = 0;
			private _end = time + 1.1;
			while { time < _end } do {
				_du = _du max ((getPosASL _u) distance2D _u0);
				_dm = _dm max ((getPosASL _m) distance2D _m0);
				sleep 0.001;
			};
			diag_log text ("[ROW] " + toJSON [["arm", _arm], ["i", _i], ["where", "hc"], ["fps", round diag_fps], ["ms", MX_req get "ms"], ["calls", MX_req get "calls"],
				["ansF", MX_req get "ansF"], ["n", MX_req get "n"], ["endD", (round ((MX_req get "endD") * 100)) / 100], ["left", !isNull (MX_req get "c")],
				["type", MX_req get "type"], ["hidden", MX_req get "hidden"], ["askerMoved", (round (_du * 1000)) / 1000], ["mateMoved", (round (_dm * 1000)) / 1000]]);
			_u setPosASL _u0;
			_m setPosASL _m0;
		};
	} forEach _arms;
	MX_win = "";
	publicVariable "MX_win";
	sleep 1;
	MX_hcDone = true;
	publicVariable "MX_hcDone";
	deleteVehicle _u;
	deleteVehicle _m;
};
publicVariable "MX_hcRun";
MX_hcDone = false;
[[_arms, _n, _p, _dest], { _this spawn MX_hcRun }] remoteExec ["call", owner HC1];
[[{ !isNull MX_u && { !isNull MX_mate } }, 30, 0.1] call BCT_waitUntil, "headless client soldiers"] call BCT_assertTrue;
MX_known = [MX_nb, MX_u, MX_mate];
// The neighbour is put back between requests, as the headless client puts back its two.
private _lastWin = "";
private _deadline = time + 40 + (count _arms) * _n * 1.8;
waitUntil {
	if (MX_win != _lastWin) then {
		_lastWin = MX_win;
		MX_nb setPosASL MX_nb0;
		MX_dir0 = getDir MX_enemy;
	};
	sleep 0.01;
	MX_hcDone || { time > _deadline }
};
[MX_hcDone, "headless client finished"] call BCT_assertTrue;
[_pfh] call CBA_fnc_removePerFrameHandler;
{
	private _k = _x;
	private _r = _y;
	diag_log text ("[SRV] " + toJSON [_k, (keys _r) apply { [_x, _r get _x] }]);
} forEach MX_seen;
{ deleteVehicle _x } forEach _trigs + [MX_nb, MX_enemy];
true
