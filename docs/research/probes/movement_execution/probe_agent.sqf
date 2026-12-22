// What calculatePath leaves behind, what it costs, and who can read a per-frame setDestination.
private _say = { diag_log text format ["[TRACE] %1", _this] };
MX_created = [];
addMissionEventHandler ["EntityCreated", { params ["_e"]; MX_created pushBack [typeOf _e, diag_frameNo] }];
private _hcSees = { if (_hc) then { [[], { [count agents, count allUnits, count allMissionObjects "CAManBase"] remoteExec ["MX_hcSaw", 2] }] remoteExec ["call", owner HC1] } };
MX_hcSaw = { diag_log text format ["[TRACE] hc sees %1", _this] };
private _p = [2000, 2000, 0];
["before", count agents, count allUnits] call _say;
private _cost = [];
for "_i" from 1 to 20 do {
	private _t = diag_tickTime;
	private _a = calculatePath ["man", "CARELESS", _p vectorAdd [_i * 20, 0, 0], _p vectorAdd [_i * 20, 14, 0]];
	_cost pushBack ((diag_tickTime - _t) * 1000);
	_a setVariable ["MX_t", [time, diag_frameNo]];
	_a addEventHandler ["PathCalculated", {
		params ["_a", "_path"];
		(_a getVariable "MX_t") params ["_t", "_f"];
		if (true) then { diag_log text format ["[TRACE] callback after %1 s, %2 frames, points %3, type %4, simulated %5, hidden %6, local %7, pos %8", time - _t, diag_frameNo - _f, _path, typeOf _a, simulationEnabled _a, isObjectHidden _a, local _a, getPosATL _a] };
	}];
	if (_i == 1) then { MX_first = _a; };
	sleep 0.1;
};
["cost ms max/mean", selectMax _cost, (_cost call BIS_fnc_arithmeticMean)] call _say;
["after", count agents, count allUnits, isNull MX_first, bcombat_allowed_sides, MX_first getVariable ["bcombat_init_done", "no init"]] call _say;
call _hcSees;
sleep 3;
["3 s later", count agents, isNull MX_first, typeOf MX_first, MX_created] call _say;
call _hcSees;
// Early deletion inside or right after the callback.
MX_gone = 0;
for "_i" from 1 to 10 do {
	private _a = calculatePath ["man", "CARELESS", _p vectorAdd [_i * 20, 200, 0], _p vectorAdd [_i * 20, 214, 0]];
	_a addEventHandler ["PathCalculated", { params ["_a", "_path"]; if (count _path > 1) then { MX_gone = MX_gone + 1; [{ deleteVehicle _this }, _a] call CBA_fnc_execNextFrame; } }];
};
sleep 2;
["deleted early", MX_gone, count agents] call _say;
// Who sees the direct destination: a later per-frame handler, a scheduled script, an event.
private _u = [west, [4000, 4000, 0], "B_Soldier_F"] call BCT_spawnUnit;
sleep 1;
MX_seen = createHashMap;
MX_see = { params ["_u", "_who"]; private _k = _who + " " + ((expectedDestination _u) select 1); MX_seen set [_k, 1 + (MX_seen getOrDefault [_k, 0])] };
[{ [_this select 0, "handler before"] call MX_see }, 0, _u] call CBA_fnc_addPerFrameHandler;
_u doMove [4000, 4060, 0];
[{ (_this select 0) setDestination [[4000, 4060, 0], "LEADER DIRECT", false] }, 0, _u] call CBA_fnc_addPerFrameHandler;
[{ [_this select 0, "handler after"] call MX_see }, 0, _u] call CBA_fnc_addPerFrameHandler;
_u addEventHandler ["AnimChanged", { [_this select 0, "event"] call MX_see }];
private _end = time + 6;
while { time < _end } do { [_u, "scheduled"] call MX_see; sleep 0.001 };
["seen", MX_seen] call _say;
[[_u]] call BCT_cleanup;
[["arm", "agent"]] call MX_row;
true
