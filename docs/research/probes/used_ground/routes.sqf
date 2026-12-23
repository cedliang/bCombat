
// ---- Appended to bench\helpers.sqf by docs/research/probes/used_ground/bench.py. Reads only, on every arm alike.
// Logs each soldier's first planned route of 60 m or more in a scene: start, end, farthest point off the straight line between
// them and length. In COMBAT the engine plans 25 m at a time, so each leader's place is logged as well, 15 s after his squad got a
// waypoint 60 m or more away: metres along and beside the straight line to it.
if (isNil "UG_scene") then {
	UG_scene = "";
	UG_run = BCB_runScenario;
	UG_index = 0;
	[] spawn {
		while { true } do {
			{
				if (UG_scene != "" && { local _x } && { (_x getVariable ["UG_scene", ""]) != UG_scene }) then {
					_x setVariable ["UG_scene", UG_scene];
					_x addEventHandler ["PathCalculated", {
						params ["_who", "_path"];
						if (_who getVariable ["UG_done", false] || { count _path < 2 }) exitWith {};
						private _a = _path select 0;
						private _b = _path select -1;
						private _span = _a distance2D _b;
						if (_span < 60) exitWith {};
						_who setVariable ["UG_done", true];
						private _ux = ((_b select 0) - (_a select 0)) / _span;
						private _uy = ((_b select 1) - (_a select 1)) / _span;
						private _side = 0;
						private _long = 0;
						{
							private _off = ((_x select 0) - (_a select 0)) * _uy - ((_x select 1) - (_a select 1)) * _ux;
							if (abs _off > abs _side) then { _side = _off };
							if (_forEachIndex > 0) then { _long = _long + (_x distance2D (_path select (_forEachIndex - 1))) };
						} forEach _path;
						diag_log text format ["[UG] route %1 %2 side=%3 lead=%4 t=%5 x=%6 y=%7 ex=%8 ey=%9 dev=%10 span=%11 len=%12", UG_index, UG_scene, side group _who,
							parseNumber (_who == leader _who), (time - UG_started) toFixed 1, (_a select 0) toFixed 0, (_a select 1) toFixed 0, (_b select 0) toFixed 0, (_b select 1) toFixed 0,
							_side toFixed 0, _span toFixed 0, _long toFixed 0];
					}];
				};
			} forEach allUnits;
			{
				private _lead = leader _x;
				if (UG_scene != "" && { !isNull _lead } && { local _lead } && { (_lead getVariable ["UG_scene", ""]) == UG_scene }) then {
					private _mark = _x getVariable "UG_mark";
					if (isNil "_mark") then {
						private _goal = waypointPosition [_x, currentWaypoint _x];
						if (currentWaypoint _x < count waypoints _x && { _goal isNotEqualTo [0,0,0] } && { _lead distance2D _goal > 60 }) then { _x setVariable ["UG_mark", [time, getPosATL _lead, _goal, _lead]] };
					} else {
						_mark params ["_at", "_from", "_goal", "_who"];
						if (_at >= 0 && { time > _at + 15 }) then {
							_x setVariable ["UG_mark", [-1, _from, _goal, _who]];
							if (!alive _who) exitWith {};
							private _span = _from distance2D _goal;
							private _dir = (_goal vectorDiff _from) vectorMultiply (1 / _span);
							private _gone = (getPosATL _who) vectorDiff _from;
							diag_log text format ["[UG] lead %1 %2 side=%3 x=%4 y=%5 along=%6 beside=%7 span=%8 mode=%9", UG_index, UG_scene, side _x, (_from select 0) toFixed 0, (_from select 1) toFixed 0,
								((_gone select 0) * (_dir select 0) + (_gone select 1) * (_dir select 1)) toFixed 1, ((_gone select 0) * (_dir select 1) - (_gone select 1) * (_dir select 0)) toFixed 1, _span toFixed 0, behaviour _who];
						};
					};
				};
			} forEach allGroups;
			sleep 0.25;
		};
	};
};
BCB_runScenario = {
	private _go = _this call UG_run;
	if (_go && { UG_late > 0 } && { UG_index == 0 }) then { sleep UG_late };
	if (_go) then {
		UG_index = UG_index + 1;
		if (UG_reset && { UG_index > 1 }) then { call UG_resetNow };
		UG_scene = format ["%1/%2", BCT_currentTest, _this select 0];
		UG_started = time;
		diag_log text format ["[UG] scene %1 %2 units=%3 groups=%4", UG_index, UG_scene, count allUnits, count allGroups];
	};
	_go
};
