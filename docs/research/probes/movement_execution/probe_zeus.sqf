// Would Zeus or a mod meet a route planner? A soldier of the server asks the same way round a wall again and again, as
// lib/route.sqf does, with each carrier deleted on its answer or after 0.15 s and five frames. Two curators get the usual
// automatic additions: one as Zeus Enhanced's "auto add objects" does (an InitPost handler on AllVehicles that adds the
// object in the next frame), one as a mission script that adds allMissionObjects "CAManBase" (here on every frame, the
// worst case of a periodic loop). Handlers registered as ACE registers its own count their calls: CAManBase Init and
// InitPost, with and without VirtualMan_F excluded, and a mission EntityCreated handler.
//   cp         calculatePath ["man", "CARELESS"], as on master
//   cp:<class> calculatePath with that exact class
//   virt       createAgent VirtualMan_F, as on the branch
//   virtlate   the same, but kept for the full 0.15 s and five frames, as when the answer is late
// zenAdded and zenEditable, allEditable: the curator got or held him. zenLeft and allLeft: men still listed 0.8 s later,
// the headless client's own entity included.
// Case: wall. --param "arm,arm|n".
private _say = { diag_log text format ["[TRACE] %1", _this] };
private _arms = ["cp", "cp:VirtualMan_F", "virt"];
private _n = 10;
if (_param != "") then {
	(_param splitString "|") params [["_list", ""], ["_count", ""]];
	if (_list != "") then { _arms = _list splitString "," };
	if (_count != "") then { _n = parseNumber _count };
};
private _p = [3000, 3000, 0];
private _dest = _p vectorAdd [0, 14, 0];
(createVehicle ["Land_CncWall4_F", _p vectorAdd [0, 6, 0], [], 0, "CAN_COLLIDE"]) setDir 0;

// Made as Zeus Enhanced makes a curator for a player, owned by nobody here.
private _logicGroup = createGroup [sideLogic, true];
MX_curZen = _logicGroup createUnit ["ModuleCurator_F", [0, 0, 0], [], 0, "NONE"];
MX_curAll = _logicGroup createUnit ["ModuleCurator_F", [0, 0, 0], [], 0, "NONE"];
{ _x setVariable ["owner", "#adminLogged", true]; _x setVariable ["Addons", 3, true]; } forEach [MX_curZen, MX_curAll];
sleep 1;
["curators", allCurators, MX_curZen, MX_curAll] call _say;
MX_u = objNull;
MX_win = "";
MX_hits = createHashMap;
MX_note = {
	params ["_key"];
	if (MX_win == "") exitWith {};
	private _r = MX_hits getOrDefault [MX_win, createHashMap, true];
	_r set [_key, (_r getOrDefault [_key, 0]) + 1];
};
["AllVehicles", "InitPost", {
	params ["_o"];
	if (_o isKindOf "CAManBase" && { !(_o in [MX_u]) }) then {
		[{ if (!isNull _this) then { MX_curZen addCuratorEditableObjects [[_this], true]; "zenAdded" call MX_note } }, _o] call CBA_fnc_execNextFrame;
	};
}, true, [], true] call CBA_fnc_addClassEventHandler;
{
	_x params ["_event", "_exclude", "_key"];
	["CAManBase", _event, compile format ["if !((_this select 0) in [MX_u]) then { '%1' call MX_note }", _key], true, _exclude, true] call CBA_fnc_addClassEventHandler;
} forEach [["Init", [], "init"], ["InitPost", [], "initPost"], ["Init", ["VirtualMan_F"], "initExcl"], ["InitPost", ["VirtualMan_F"], "initPostExcl"]];
addMissionEventHandler ["EntityCreated", { params ["_e"]; if (_e isKindOf "CAManBase") then { "entityCreated" call MX_note } }];

MX_u = [west, _p] call BCT_spawnUnit;
MX_u setPosATL _p;
MX_u setDir 0;
MX_u disableAI "MOVE";
MX_u allowDamage false;
[[MX_u] call BCT_waitUnitInit, "asker initialised"] call BCT_assertTrue;
MX_c = objNull;
private _pfh = [{
	if (MX_win == "") exitWith {};
	MX_curAll addCuratorEditableObjects [allMissionObjects "CAManBase", true];
	private _c = MX_c;
	if (isNull _c) exitWith {};
	"alive" call MX_note;
	if (_c in curatorEditableObjects MX_curZen) then { "zenEditable" call MX_note };
	if (_c in curatorEditableObjects MX_curAll) then { "allEditable" call MX_note };
}, 0] call CBA_fnc_addPerFrameHandler;
sleep 1;
{
	private _arm = _x;
	for "_i" from 1 to _n do {
		MX_win = format ["%1-%2", _arm, _i];
		sleep 0.2;
		private _from = getPosASL MX_u;
		private _to = AGLToASL _dest;
		isNil {
			private _c = switch (true) do {
				case (_arm == "cp"): { calculatePath ["man", "CARELESS", ASLToATL _from, ASLToATL _to] };
				case (_arm select [0, 3] == "cp:"): { calculatePath [_arm select [3], "CARELESS", ASLToATL _from, ASLToATL _to] };
				default {
					private _a = createAgent ["VirtualMan_F", ASLToATL _from, [], 0, "CAN_COLLIDE"];
					_a setPosASL _from;
					hideObjectGlobal _a;
					_a allowDamage false;
					_a setBehaviour "CARELESS";
					_a
				};
			};
			_c addEventHandler ["PathCalculated", { params ["_c", "_path"]; if (count _path >= 2) then { "answered" call MX_note; if !(_c getVariable ["MX_late", false]) then { deleteVehicle _c } } }];
			_c setVariable ["MX_late", _arm == "virtlate"];
			if (_arm select [0, 4] == "virt") then { _c setDestination [ASLToATL _to, "LEADER PLANNED", true] };
			MX_c = _c;
			[{ params ["_c", "_t", "_f"]; isNull _c || { time >= _t && { diag_frameNo >= _f } } }, { deleteVehicle (_this select 0) },
				[_c, time + 0.15, diag_frameNo + 5]] call CBA_fnc_waitUntilAndExecute;
		};
		sleep 0.8;
		private _r = MX_hits getOrDefault [MX_win, createHashMap];
		([["arm", _arm], ["i", _i], ["fps", round diag_fps]] + ((keys _r) apply { [_x, _r get _x] })
			+ [["zenLeft", { !isNull _x && { _x isKindOf "CAManBase" } && { _x != MX_u } } count curatorEditableObjects MX_curZen],
			["allLeft", { !isNull _x && { _x isKindOf "CAManBase" } && { _x != MX_u } } count curatorEditableObjects MX_curAll]]) call MX_row;
	};
} forEach _arms;
MX_win = "";
[_pfh] call CBA_fnc_removePerFrameHandler;
["editable at the end", curatorEditableObjects MX_curZen, curatorEditableObjects MX_curAll] call _say;
[[MX_u]] call BCT_cleanup;
deleteVehicle MX_curZen;
deleteVehicle MX_curAll;
true
