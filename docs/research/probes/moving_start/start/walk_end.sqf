// How Arma itself ends a doMove, and what an order given in its last metre looks like. Plain Arma. Each lane has a squad of
// two: the leader stands, the other is sent 5 to 9 m by doMove. Nothing touches him again ("finish"), or within 0.9 m of the
// point he is given doStop, doFollow (his leader) or a doMove elsewhere. A number as the order is a doMove so many metres past
// the point on the line he comes along, given at 1 m. With "s" behind the number he is stopped 0.4 m before
// the point, with "f" he is sent to his leader by doFollow 0.6 m before it. With WE_free (--set "WE_free=true;") nobody has stopped the leader.
//   WE T  once a frame in which something changed from 1.6 m on: lane, order, stance, seconds since 1.6 m, metres past the point along his way, command,
//         planning mode, planned place's distance from the point, unitReady, speed, moveToCompleted,
//         metres from the planned place
//   WE O  the order: lane, seconds, metres
if (isNil "WE_free") then { WE_free = false; };
WE_lanes = [];
{
	_x params ["_order", "_stance"];
	for "_k" from 0 to 5 do {
		private _i = count WE_lanes;
		private _at = [800 + 60 * (_i mod 12), 1000 + 60 * floor (_i / 12), 0];
		private _g = createGroup [west, true];
		private _lead = _g createUnit ["B_Soldier_F", _at vectorAdd [-14, -4, 0], [], 0, "NONE"];
		private _u = _g createUnit ["B_Soldier_F", _at, [], 0, "NONE"];
		{ _x setPosATL ([_at, _at vectorAdd [-14, -4, 0]] select (_x == _lead)); _x setDir 0; _x allowFleeing 0; } forEach [_lead, _u];
		_g setBehaviour "COMBAT";
		_g setCombatMode "YELLOW";
		if (_stance != "AUTO") then { _u setUnitPos _stance; };
		WE_lanes pushBack createHashMapFromArray [["n", _i], ["u", _u], ["lead", _lead], ["order", _order], ["stance", _stance], ["to", _at vectorAdd [2, 5 + 0.67 * _k + random 0.6, 0]], ["phase", 0], ["last", ""]];
	};
} forEach (if (isNil "WE_cases") then { [["finish", "AUTO"], ["finish", "MIDDLE"], ["follow", "AUTO"], ["follow", "MIDDLE"], ["stop", "AUTO"], ["stop", "MIDDLE"], ["move", "AUTO"], ["move", "MIDDLE"], ["0.4", "AUTO"], ["0.4", "MIDDLE"], ["0.6", "AUTO"], ["0.6", "MIDDLE"], ["0.8", "AUTO"], ["0.8", "MIDDLE"]] } else { WE_cases });
sleep 6;
{ if (!WE_free) then { doStop (_x get "lead"); }; (_x get "u") doMove (_x get "to"); } forEach WE_lanes;
private _eh = addMissionEventHandler ["EachFrame", {
	{
		private _u = _x get "u";
		private _to = _x get "to";
		private _d = _u distance2D _to;
		if ((_x get "phase") == 0) then { if (_d > 1.6) then { continue }; _x set ["phase", 1]; _x set ["t", time]; };
		private _t = time - (_x get "t");
		if (_t > 8) then { continue };
		(expectedDestination _u) params ["_plan", "_mode"];
		private _dir = (_x getOrDefault ["way", 0]);
		if ((_x get "phase") == 1) then { _dir = _u getDir _to; _x set ["way", _dir]; };
		private _off = (getPosATL _u) vectorDiff _to;
		private _row = [((_off select 0) * sin _dir + (_off select 1) * cos _dir) toFixed 2, currentCommand _u, _mode, (_plan distance2D _to) toFixed 1, unitReady _u, (vectorMagnitude velocity _u) toFixed 1, moveToCompleted _u, (_u distance2D _plan) toFixed 1] joinString "|";
		if (_row != (_x get "last")) then {
			_x set ["last", _row];
			["WE T %1", [_x get "n", _x get "order", _x get "stance", _t toFixed 2, _row] joinString "|"] call MS_log;
		};
		if ((_x get "phase") == 1 && { _d <= ([1, 0.9] select ((_x get "order") in ["stop", "follow", "move"])) } && { (_x get "order") != "finish" }) then {
			_x set ["phase", 2];
			["WE O %1", [_x get "n", _t toFixed 2, _d toFixed 2] joinString "|"] call MS_log;
			switch (_x get "order") do {
				case "stop": { doStop _u; };
				case "follow": { _u doFollow (_x get "lead"); };
				case "move": { _u doMove (_to vectorAdd [12, 0, 0]); };
				default { private _dir = _u getDir _to; private _n = parseNumber (_x get "order"); _u doMove (_to vectorAdd [_n * sin _dir, _n * cos _dir, 0]); };
			};
		};
		private _after = (_x get "order") select [count (_x get "order") - 1];
		private _short = (_off select 0) * sin _dir + (_off select 1) * cos _dir;
		if ((_x get "phase") == 2 && { parseNumber (_x get "order") > 0 } && { _after in ["s", "f"] } && { _short >= ([-0.4, -0.6] select (_after == "f")) }) then {
			_x set ["phase", 3];
			["WE O %1", [_x get "n", _t toFixed 2, _d toFixed 2] joinString "|"] call MS_log;
			if (_after == "s") then { doStop _u; } else { _u doFollow (_x get "lead"); };
		};
	} forEach WE_lanes;
}];
sleep 25;
removeMissionEventHandler ["EachFrame", _eh];
[{ (_x get "phase") > 0 } count WE_lanes >= 40, "most lanes must reach the last metres"] call BCT_assertTrue;
true
