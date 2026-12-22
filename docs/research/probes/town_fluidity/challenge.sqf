// Orders that arrive while a squad is travelling in COMBAT. One case per squad, at 40 s, watched until 110 s.
params ["_seed"];
call compile preprocessFileLineNumbers "observe.sqf";
private _layout = (_seed - 1) mod 2;
private _routes = (call compile preprocessFileLineNumbers "routes.sqf") select { (_x select 1) == _layout };
TF_cases = ["edits", "deleted", "hold", "member", "leader", "stop", "calm", "path lock", "next"];
// One arm travels in AWARE, to show what Arma does with the same orders when no squad is in COMBAT.
{ [_forEachIndex, _x, ["COMBAT", "AWARE"] select (TF_arm == "combined_aware"), 1] call TF_spawnSquad } forEach _routes;
call compile preprocessFileLineNumbers "swap.sqf";
sleep 4;
{ if (TF_loaded) then { { [[_x, 8] call BCT_waitUnitInit, "actor initialised"] call BCT_assertTrue } forEach (_x select 3) } } forEach TF_squads;
call TF_startRecorder;
{
	private _case = TF_cases select ((_forEachIndex + 6 * (_seed - 1) + floor ((_seed - 1) / 3)) mod 9);
	_x set [6, _case];
	private _way = (_x select 1) select 5;
	private _wp = (_x select 2) addWaypoint [if (_case == "next") then { _way select 5 } else { (_x select 1) select 3 }, 0];
	_wp setWaypointType "MOVE";
	if (_case == "next") then {
		private _more = (_x select 2) addWaypoint [(_x select 1) select 3, 0];
		_more setWaypointType "MOVE";
	};
} forEach TF_squads;
waitUntil { sleep 0.02; time - TF_zero >= 40 };
{
	_x params ["_index", "_route", "_group", "_team", "", "", "_case"];
	private _live = [_group, currentWaypoint _group];
	private _start = (_route select 5) select 0;
	private _who = -1;
	private _to = _route select 3;
	switch (_case) do {
		// Three quick changes. The last one counts.
		case "edits": {
			_to = _route select 4;
			_live setWaypointPosition [_to, 0];
			[_live, _to, _route select 3] spawn {
				params ["_wp", "_a", "_b"];
				sleep 4; _wp setWaypointPosition [_b, 0];
				sleep 4; _wp setWaypointPosition [_a, 0];
			};
		};
		case "deleted": { for "_i" from (count waypoints _group - 1) to 0 step -1 do { deleteWaypoint [_group, _i] } };
		case "hold": { _to = getPosATL leader _group; _live setWaypointType "HOLD"; _live setWaypointPosition [_to, 0] };
		// Back to the start, so that obeying cannot be mistaken for travelling with the squad.
		case "member": { _who = 3; _to = _start; (_team select 3) doMove _to };
		case "leader": { _who = 0; _to = _start; (_team select 0) doMove _to };
		case "stop": { _who = 3; _to = getPosATL (_team select 3); doStop (_team select 3) };
		case "calm": { _group setBehaviour "AWARE" };
		case "path lock": { _who = 3; _to = getPosATL (_team select 3); (_team select 3) disableAI "PATH" };
	};
	diag_log text format ["[TF] case %1", [_index, _case, round (100 * (time - TF_zero)), _who, (_to select [0, 2]) apply { round (_x * 10) / 10 }]];
} forEach TF_squads;
waitUntil { sleep 0.05; time - TF_zero >= 110 };
call TF_stopRecorder;
TF_done = true;
