// How near its goal Arma ends a doMove, by the length of the move and by who gives it from what. Plain Arma. Lanes of two:
// the leader stands, the other one is sent a doMove of 1.9 to 6 m from rest, or in the middle of a longer one (R).
//   SM E  the MOVE is gone: lane, length, stance, from rest or R, seconds since the order, metres from the goal, metres walked,
//         planning mode, metres from the planned place to the goal as it was given, speed
SM_lanes = [];
{
	_x params ["_long", "_stance", "_running"];
	for "_k" from 0 to 5 do {
		private _i = count SM_lanes;
		private _at = [800 + 60 * (_i mod 12), 1000 + 60 * floor (_i / 12), 0];
		private _g = createGroup [west, true];
		private _lead = _g createUnit ["B_Soldier_F", _at vectorAdd [-14, -4, 0], [], 0, "NONE"];
		private _u = _g createUnit ["B_Soldier_F", _at, [], 0, "NONE"];
		{ _x setPosATL ([_at, _at vectorAdd [-14, -4, 0]] select (_x == _lead)); _x setDir 0; _x allowFleeing 0; } forEach [_lead, _u];
		_g setBehaviour "COMBAT";
		_g setCombatMode "YELLOW";
		if (_stance != "AUTO") then { _u setUnitPos _stance; };
		SM_lanes pushBack createHashMapFromArray [["n", _i], ["u", _u], ["lead", _lead], ["long", _long], ["stance", _stance], ["run", _running], ["at", _at], ["phase", [0, -1] select _running]];
	};
} forEach [[1.9, "AUTO", false], [2.4, "AUTO", false], [3, "AUTO", false], [4, "AUTO", false], [6, "AUTO", false], [1.9, "MIDDLE", false], [2.4, "MIDDLE", false], [3, "MIDDLE", false], [4, "MIDDLE", false], [2.4, "AUTO", true], [4, "AUTO", true], [2.4, "MIDDLE", true], [4, "MIDDLE", true]];
sleep 6;
private _go = {
	params ["_lane"];
	private _u = _lane get "u";
	private _from = getPosATL _u;
	private _dir = 20;
	private _goal = _from vectorAdd [(_lane get "long") * sin _dir, (_lane get "long") * cos _dir, 0];
	_u doMove _goal;
	_lane set ["from", _from];
	_lane set ["goal", _goal];
	_lane set ["t", time];
	_lane set ["phase", 1];
};
{
	doStop (_x get "lead");
	if (_x get "run") then { (_x get "u") doMove ((_x get "at") vectorAdd [20 * sin 20, 20 * cos 20, 0]); } else { [_x] call _go; };
} forEach SM_lanes;
SM_go = _go;
private _eh = addMissionEventHandler ["EachFrame", {
	{
		private _u = _x get "u";
		if ((_x get "phase") == -1) then { if (_u distance2D (_x get "at") > 4) then { [_x] call SM_go; }; continue };
		if ((_x get "phase") != 1) then { continue };
		if (currentCommand _u == "MOVE") then { _x set ["seen", true]; _x set ["plan", (expectedDestination _u) select 0]; continue };
		if !(_x getOrDefault ["seen", false]) then { if (time - (_x get "t") < 1) then { continue }; };
		_x set ["phase", 2];
		private _goal = _x get "goal";
		["SM E %1", [_x get "n", _x get "long", _x get "stance", ["rest", "R"] select (_x get "run"), (time - (_x get "t")) toFixed 2, (_u distance2D _goal) toFixed 2, (_u distance2D (_x get "from")) toFixed 2, (expectedDestination _u) select 1, ((_x getOrDefault ["plan", _goal]) distance2D _goal) toFixed 2, (vectorMagnitude velocity _u) toFixed 1] joinString "|"] call MS_log;
	} forEach SM_lanes;
}];
sleep 20;
removeMissionEventHandler ["EachFrame", _eh];
[{ (_x get "phase") == 2 } count SM_lanes >= 60, "most lanes must end their move"] call BCT_assertTrue;
true
