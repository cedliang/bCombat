// calculatePath with an exact class: which objects does it make? For each request every EntityCreated and every
// extended Init of a man is logged with the object, its class, side, position and whether it is the returned carrier,
// and one second later whether it still exists. --param is a comma list of classes ("man" is the preset).
private _say = { diag_log text format ["[TRACE] %1", _this] };
private _classes = if (_param == "") then { ["man", "VirtualMan_F", "B_Soldier_F", "O_Soldier_F"] } else { _param splitString "," };
private _p = [3000, 3000, 0];
private _dest = _p vectorAdd [0, 14, 0];
(createVehicle ["Land_CncWall4_F", _p vectorAdd [0, 6, 0], [], 0, "CAN_COLLIDE"]) setDir 0;
MX_seenObj = [];
addMissionEventHandler ["EntityCreated", { params ["_e"]; if (_e isKindOf "CAManBase") then { MX_seenObj pushBack ["created", _e, typeOf _e, str side _e, getPosATL _e, diag_frameNo] } }];
["CAManBase", "Init", { params ["_e"]; MX_seenObj pushBack ["init", _e, typeOf _e, str side _e, getPosATL _e, diag_frameNo] }, true, [], true] call CBA_fnc_addClassEventHandler;
private _u = [west, _p] call BCT_spawnUnit;
_u setPosATL _p;
_u disableAI "MOVE";
[[_u] call BCT_waitUnitInit, "asker initialised"] call BCT_assertTrue;
sleep 1;
{
	private _class = _x;
	for "_i" from 1 to 4 do {
		MX_seenObj = [];
		private _men0 = count (entities [["CAManBase"], [], true, false]);
		private _ag0 = count agents;
		private _c = calculatePath [_class, "CARELESS", _p, _dest];
		private _f0 = diag_frameNo;
		private _now = [typeOf _c, str side _c, getPosATL _c, isObjectHidden _c, local _c];
		_c addEventHandler ["PathCalculated", { params ["_c", "_path"]; MX_seenObj pushBack ["answer", _c, typeOf _c, count _path, getPosATL _c, diag_frameNo] }];
		sleep 1;
		private _log = MX_seenObj apply { [_x select 0, _x select 2, _x select 3, (_x select 4) apply { round _x }, (_x select 5) - _f0, (_x select 1) isEqualTo _c, isNull (_x select 1)] };
		[["class", _class], ["i", _i], ["carrier", _now], ["log", str _log],
			["menAfter", count (entities [["CAManBase"], [], true, false]) - _men0], ["agentsAfter", count agents - _ag0], ["carrierLeft", !isNull _c]] call MX_row;
		deleteVehicle _c;
		{ if (!isNull (_x select 1) && { (_x select 1) != _u }) then { deleteVehicle (_x select 1) } } forEach MX_seenObj;
		sleep 0.3;
	};
} forEach _classes;
true
