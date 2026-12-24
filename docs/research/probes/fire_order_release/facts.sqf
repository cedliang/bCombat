// Two questions of fact. When does the group event CombatModeChanged fire, and with what? And who can see the kept
// helper object? Every line is what the engine answered.
private _say = { diag_log text format (["[FO] FACT " + (_this select 0)] + (_this select [1, 99])); };
private _g = createGroup [west, true];
private _a = _g createUnit ["B_Soldier_F", [2000, 2000, 0], [], 0, "CAN_COLLIDE"];
private _b = _g createUnit ["B_Soldier_F", [2005, 1995, 0], [], 0, "CAN_COLLIDE"];
_g selectLeader _a;
_g setCombatMode "YELLOW";
sleep 2;
FO_events = [];
_g addEventHandler ["CombatModeChanged", { FO_events pushBack [diag_frameNo, _this]; }];
private _try = {
	params ["_what", "_code"];
	FO_events = [];
	private _inside = -1;
	private _frame = -1;
	isNil { _frame = diag_frameNo; call _code; _inside = count FO_events; };
	sleep 1.5;
	["event after %1: fired inside the command=%2, events=%3, frames later=%4", _what, _inside, FO_events apply { _x select 1 }, FO_events apply { (_x select 0) - _frame }] call _say;
};
["group BLUE", { _g setCombatMode "BLUE" }] call _try;
["group BLUE again", { _g setCombatMode "BLUE" }] call _try;
["group YELLOW", { _g setCombatMode "YELLOW" }] call _try;
["setCombatMode on the member", { _b setCombatMode "GREEN" }] call _try;
["back, group YELLOW", { _g setCombatMode "YELLOW" }] call _try;
["member's own BLUE", { _b setUnitCombatMode "BLUE" }] call _try;
["member's own YELLOW", { _b setUnitCombatMode "YELLOW" }] call _try;
["leader's own BLUE", { _a setUnitCombatMode "BLUE" }] call _try;
["leader's own YELLOW", { _a setUnitCombatMode "YELLOW" }] call _try;
["group behaviour COMBAT", { _g setBehaviour "COMBAT" }] call _try;
["group behaviour STEALTH", { _g setBehaviour "STEALTH" }] call _try;
["waypoint with BLUE", { private _w = _g addWaypoint [[2030, 2000, 0], 0]; _w setWaypointCombatMode "BLUE"; }] call _try;
sleep 3;
["after the waypoint became active: mode=%1 events=%2", combatMode _g, FO_events] call _say;

// The scans, first without the helper and then with each class of it. The control is a normal object 20 m from a soldier.
private _triggers = [];
{
	private _by = _x;
	{
		private _t = createTrigger ["EmptyDetector", _x, false];
		_t setTriggerArea [20000, 20000, 0, true, -1];
		_t setTriggerActivation [_by, "PRESENT", true];
		_t setTriggerInterval 0;
		_t setTriggerStatements ["this", "", ""];
		_triggers pushBack [_by, _t];
	} forEach [[4000, 4000, 0]];
} forEach ["ANY", "ANYPLAYER", "WEST", "EAST", "GUER", "CIV", "LOGIC", "WEST SEIZED", "ALPHA"];
private _cur = (createGroup [sideLogic, true]) createUnit ["ModuleCurator_F", [2000, 2000, 0], [], 0, "NONE"];
private _scan = {
	params ["_h"];
	private _hits = [];
	{
		_x params ["_name", "_list"];
		if (_h in _list) then { _hits pushBack _name; };
	} forEach ([
		["allUnits", allUnits], ["allDead", allDead], ["vehicles", vehicles], ["agents", agents apply { agent _x }], ["allUnitsUAV", allUnitsUAV],
		["entities ''", entities ""], ["entities All", entities "All"], ["entities [[],[],true,false]", entities [[], [], true, false]], ["entities [[],[],false,false]", entities [[], [], false, false]],
		["allMissionObjects ''", allMissionObjects ""], ["allMissionObjects All", allMissionObjects "All"], ["allMissionObjects Static", allMissionObjects "Static"],
		["allMissionObjects Thing", allMissionObjects "Thing"], ["allMissionObjects EmptyDetector", allMissionObjects "EmptyDetector"], ["allMissionObjects Building", allMissionObjects "Building"],
		["allMissionObjects AllVehicles", allMissionObjects "AllVehicles"], ["allMissionObjects Man", allMissionObjects "Man"], ["allSimpleObjects", allSimpleObjects []],
		["allCurators' objects", curatorEditableObjects _cur],
		["nearestObjects 1 km round a soldier", nearestObjects [_a, [], 1000]], ["nearestObjects 1 km All", nearestObjects [_a, ["All"], 1000]], ["nearEntities 1 km", _a nearEntities 1000],
		["nearestObjects at the map corner, 2 km", nearestObjects [[0, 0, 0], [], 2000]], ["nearObjects at the map corner, 2 km", [0, 0, 0] nearObjects 2000],
		["nearestObjects at the helper", nearestObjects [getPosATL _h, [], 200]], ["nearSupplies", nearestObjects [_a, ["ReammoBox_F"], 1000]],
		["units west", units west], ["units civilian", units civilian], ["targets", _a targets []], ["nearTargets", (_a nearTargets 20000) apply { _x select 4 }]
	] + (_triggers apply { ["trigger " + (_x select 0), list (_x select 1)] }));
	_hits
};
{
	_x params ["_class", "_at"];
	private _h = createVehicleLocal [_class, [0, 0, 0], [], 0, "CAN_COLLIDE"];
	_h enableSimulation false; _h hideObject true; _h setPosASL _at;
	sleep 1.5;
	_b doFire _h; _b doTarget objNull;
	sleep 1.5;
	["scan %1 at %2: null=%3 local=%4 netId=%5 side=%6 sideNumber=%7 simulation=%8 hidden=%9 type=%10 pos=%11 knowsAbout=%12 found by=%13", _class, _at, isNull _h, local _h, netId _h,
		side _h, getNumber (configFile >> "CfgVehicles" >> _class >> "side"), simulationEnabled _h, isObjectHidden _h, getText (configFile >> "CfgVehicles" >> _class >> "simulation"), getPosASL _h, (west knowsAbout _h), [_h] call _scan] call _say;
	["scan %1 kinds: %2", _class, ["AllVehicles", "Man", "Thing", "Static", "Building", "House", "Logic", "HeliH", "NonStrategic"] select { _h isKindOf _x }] call _say;
	deleteVehicle _h;
} forEach [["Land_HelipadEmpty_F", [-5000, -5000, 0]], ["Land_InvisibleBarrier_F", [-5000, -5000, 0]], ["Sign_Sphere10cm_F", [-5000, -5000, 0]], ["Land_ClutterCutter_small_F", [-5000, -5000, 0]],
	["Land_PenBlack_F", [-5000, -5000, 0]], ["Land_Can_V1_F", [-5000, -5000, 0]], ["Land_HelipadEmpty_F", [2010, 2010, 0]]];
{ deleteVehicle (_x select 1) } forEach _triggers;
{ deleteVehicle _x } forEach [_a, _b, _cur];
true
