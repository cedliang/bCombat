// How many planning agents a fight makes: the squad ambush of bench_steady_travel (travel_ambush, two squads of six,
// each ambushed by four riflemen) run as it is, with bcombat_fnc_route_request counted per soldier. A planner is a new
// request whose lane is blocked, which creates one VirtualMan_F agent (or calculatePath's civilian on master).
// Rows: one per soldier who asked at all, and one total with every planner's time, for the rate and the bursts.
private _say = { diag_log text format ["[TRACE] %1", _this] };
MX_calls = createHashMap;
MX_made = [];
MX_agents = 0;
addMissionEventHandler ["EntityCreated", { params ["_e"]; if (_e isKindOf "VirtualMan_F" || { typeOf _e == "C_man_1" }) then { MX_agents = MX_agents + 1 } }];
MX_request = bcombat_fnc_route_request;
bcombat_fnc_route_request = {
	params ["_unit"];
	private _old = _unit getVariable "bcombat_route";
	private _a0 = MX_agents;
	private _r = _this call MX_request;
	private _new = isNil "_old" || { (_old get "at") != (_r get "at") || { (_old get "from") isNotEqualTo (_r get "from") } };
	private _rec = MX_calls getOrDefault [netId _unit, [_unit, 0, 0, 0, createHashMap], true];
	_rec set [1, (_rec select 1) + 1];
	if (_new) then {
		_rec set [2, (_rec select 2) + 1];
		if (MX_agents > _a0) then {
			_rec set [3, (_rec select 3) + 1];
			MX_made pushBack [time, netId _unit];
		} else {
			private _why = [_r get "why", "clear"] select ((_r get "points") isNotEqualTo []);
			(_rec select 4) set [_why, ((_rec select 4) getOrDefault [_why, 0]) + 1];
		};
	};
	_r
};
private _saved = BCT_currentTest;
BCT_currentTest = "bench_steady_travel";
BCB_scenarioManifest = [["bench_steady_travel", "travel_ambush"]];
private _t0 = time;
call compile preprocessFileLineNumbers "bench\bench_steady_travel.sqf";
private _t1 = time;
BCT_currentTest = _saved;
bcombat_fnc_route_request = MX_request;
{
	_y params ["_unit", "_calls", "_new", "_planners", "_other"];
	[["unit", _x], ["side", if (isNull _unit) then { "" } else { str side group _unit }], ["type", if (isNull _unit) then { "" } else { typeOf _unit }],
		["calls", _calls], ["requests", _new], ["planners", _planners], ["other", toJSON _other]] call MX_row;
} forEach MX_calls;
private _times = MX_made apply { (round (((_x select 0) - _t0) * 100)) / 100 };
// The most planners in any one second.
private _peak = 0;
{ private _t = _x; _peak = _peak max ({ _x >= _t && { _x < _t + 1 } } count _times); } forEach _times;
[["unit", "all"], ["seconds", round (_t1 - _t0)], ["askers", count MX_calls], ["planners", count MX_made], ["agentsCreated", MX_agents], ["peakPerSecond", _peak],
	["times", str _times]] call MX_row;
true
