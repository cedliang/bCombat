// Ways of carrying out one ordered move. Each entry is [name, code run at the order with [unit, goal]].
// Every arm first applies what a bCombat cover move applies: no targeting, no watch, weak upright stance, speed cap 20.
MX_base = {
	params ["_u"];
	{ _u disableAI _x } forEach ["TARGET", "AUTOTARGET"];
	_u doWatch objNull;
	_u setUnitPosWeak "Up";
	_u forceSpeed 20;
};
// Puts the individual (not its group) into CARELESS around the order, until _until returns true or _limit seconds.
MX_careless = {
	params ["_u", "_goal", "_until", ["_limit", 2], ["_mode", "CARELESS"]];
	private _was = combatBehaviour _u;
	private _n = (_u getVariable "MX_rec") get "paths";
	_u setCombatBehaviour _mode;
	_u doMove _goal;
	[{
		params ["_u", "_was", "_until", "_n", "_t"];
		!local _u || { [_u, _n, time - _t] call _until }
	}, {
		params ["_u", "_was"];
		if (combatBehaviour _u in ["CARELESS", "AWARE"]) then { _u setCombatBehaviour _was };
	}, [_u, _was, _until, _n, time], _limit, {
		params ["_u", "_was"];
		if (combatBehaviour _u in ["CARELESS", "AWARE"]) then { _u setCombatBehaviour _was };
	}] call CBA_fnc_waitUntilAndExecute;
};
MX_off = {
	params ["_u", "_goal", "_features"];
	{ _u disableAI _x } forEach _features;
	_u doMove _goal;
};
// Asks the engine for a route planned as if there were no enemy, then hands _use its points.
MX_route = {
	params ["_u", "_goal", "_use"];
	private _a = calculatePath ["man", "CARELESS", getPosATL _u, _goal];
	_a setVariable ["MX_for", [_u, _goal, _use]];
	_a addEventHandler ["PathCalculated", {
		params ["_a", "_path"];
		(_a getVariable ["MX_for", []]) params ["_u", "_goal", "_use"];
		if (isNil "_u" || { count _path < 2 }) exitWith {};
		_a setVariable ["MX_for", nil];
		[_u, _goal, _path] call _use;
	}];
};
// Follows route points with direct destinations: the engine walks, but never plans.
MX_nodes = {
	params ["_u", "_goal", "_path", ["_how", "LEADER DIRECT"]];
	if (currentCommand _u != "STOP") then { _u doMove _goal };
	[{
		params ["_s", "_h"];
		_s params ["_u", "_goal", "_path", "_i", "_how"];
		if (isNull _u || { _u distance2D _goal < 1 }) exitWith { [_h] call CBA_fnc_removePerFrameHandler };
		while { _i < count _path - 1 && { _u distance2D (_path select _i) < 1 } } do { _i = _i + 1 };
		_s set [3, _i];
		_u setDestination [ASLToAGL (_path select _i), _how, false];
	}, 0, [_u, _goal, _path, 1, _how]] call CBA_fnc_addPerFrameHandler;
};
// A man's width of free ground between two points at foot level (ASL), at shin and chest height.
MX_clear = {
	params ["_u", "_from", "_to"];
	private _d = _to vectorDiff _from;
	_d set [2, 0];
	private _side = ((vectorNormalized _d) vectorCrossProduct [0, 0, 1]) vectorMultiply 0.35;
	[[-1, 0.5], [1, 0.5], [-1, 1.2], [1, 1.2]] findIf {
		private _o = (_side vectorMultiply (_x select 0)) vectorAdd [0, 0, _x select 1];
		(lineIntersectsSurfaces [_from vectorAdd _o, _to vectorAdd _o, _u, objNull, true, 1, "GEOM", "NONE"]) isNotEqualTo []
	} < 0
};
// Pure pursuit: aims at a point _ahead metres further along the route than the soldier's nearest point on it, so a
// missed node is never circled. Before each write it reads the plan: any other destination is a new order.
MX_pursue = {
	params ["_u", "_goal", "_path", ["_ahead", 3]];
	private _pts = (_path apply { [_x select 0, _x select 1, 0] });
	_pts set [0, getPosATL _u];
	_pts pushBack [_goal select 0, _goal select 1, 0];
	if (currentCommand _u != "STOP") then { _u doMove _goal };
	private _id = [{
		params ["_s", "_h"];
		_s params ["_u", "_goal", "_pts", "_i", "_ahead", "_t"];
		if (isNull _u || { ((_u getVariable "MX_rec") get "arrive") >= 0 }) exitWith { [_h] call CBA_fnc_removePerFrameHandler };
		if (time - _t > 0.3 && { ((expectedDestination _u) select 0) distance2D _goal > 1 }) exitWith {
			(_u getVariable "MX_rec") set ["yield", 1];
			[_h] call CBA_fnc_removePerFrameHandler;
		};
		private _p = getPosATL _u;
		_p set [2, 0];
		// Nearest point on this leg and the next ones, never backwards.
		private _best = [1e9, _i, 0];
		for "_k" from _i to ((_i + 2) min (count _pts - 2)) do {
			private _a = _pts select _k;
			private _d = (_pts select (_k + 1)) vectorDiff _a;
			private _len = (vectorMagnitude _d) max 0.01;
			private _along = 0 max (((_p vectorDiff _a) vectorDotProduct _d) / _len) min _len;
			private _off = _p distance2D (_a vectorAdd (_d vectorMultiply (_along / _len)));
			if (_off < (_best select 0)) then { _best = [_off, _k, _along] };
		};
		_best params ["", "_k", "_along"];
		_s set [3, _k];
		private _aim = {
		private _left = _along + _this;
		private _to = _pts select -1;
		for "_j" from _k to (count _pts - 2) do {
			private _len = (_pts select _j) distance2D (_pts select (_j + 1));
			if (_left <= _len) exitWith {
				_to = (_pts select _j) vectorAdd (((_pts select (_j + 1)) vectorDiff (_pts select _j)) vectorMultiply (_left / (_len max 0.01)));
			};
			_left = _left - _len;
		};
		_to
		};
		// The farthest look-ahead he can walk straight to. With none, close in on the route itself.
		private _to = [];
		{
			private _p2 = _x call _aim;
			if ([_u, getPosASL _u, ATLToASL _p2] call MX_clear) exitWith { _to = _p2 };
		} forEach [_ahead, _ahead * 0.66, _ahead * 0.33];
		if (_to isEqualTo []) then { _to = 0.6 call _aim; (_u getVariable "MX_rec") set ["tight", ((_u getVariable "MX_rec") getOrDefault ["tight", 0]) + 1]; };
		_u setDestination [_to, "LEADER DIRECT", false];
	}, 0, [_u, _goal, _pts, 0, _ahead, time]] call CBA_fnc_addPerFrameHandler;
};
// Plans only when the straight line is not free.
MX_line = {
	params ["_u", "_goal"];
	private _free = [_u, getPosASL _u, ATLToASL _goal] call MX_clear;
	if (_free) then { [_u, _goal, [getPosATL _u, _goal]] call MX_pursue } else { _u doMove _goal; [_u, _goal, MX_pursue] call MX_route };
};
MX_arms = [
	["stock", { params ["_u", "_g"]; _u doMove _g; }],
	["carelessPath", { params ["_u", "_g"]; [_u, _g, { params ["_u", "_n"]; ((_u getVariable "MX_rec") get "paths") > _n }] call MX_careless; }],
	["carelessStep", { params ["_u", "_g"]; [_u, _g, { params ["_u"]; ((_u getVariable "MX_rec") get "first") >= 0 }, 3] call MX_careless; }],
	["carelessTrip", { params ["_u", "_g"]; [_u, _g, { params ["_u"]; ((_u getVariable "MX_rec") get "arrive") >= 0 }, 12] call MX_careless; }],
	["awareTrip", { params ["_u", "_g"]; [_u, _g, { params ["_u"]; ((_u getVariable "MX_rec") get "arrive") >= 0 }, 12, "AWARE"] call MX_careless; }],
	["again", { params ["_u", "_g"]; _u doMove _g; [{ (_this select 0) doMove (_this select 1) }, _this, 1] call CBA_fnc_waitAndExecute; }],
	["noFsm", { params ["_u", "_g"]; [_u, _g, ["FSM"]] call MX_off; }],
	["pursue", { params ["_u", "_g"]; [_u, _g, MX_pursue] call MX_route; }],
	["aware", { params ["_u", "_g"]; _u disableAI "AUTOCOMBAT"; _u setCombatBehaviour "AWARE"; _u doMove _g; }],
	["forget", { params ["_u", "_g"]; { (group _u) forgetTarget (_x select 1) } forEach (_u targetsQuery [objNull, sideUnknown, "", [], 0]); _u doMove _g; }],
	["routeNodes", { params ["_u", "_g"]; [_u, _g, MX_nodes] call MX_route; }],
	["pursueFar", { params ["_u", "_g"]; [_u, _g, { _this + [4.5] call MX_pursue }] call MX_route; }],
	["pursueLine", { params ["_u", "_g"]; [_u, _g] call MX_line; }],
	["noneOfIt", { params ["_u", "_g"]; [_u, _g, ["COVER", "FSM", "SUPPRESSION", "CHECKVISIBLE", "AUTOCOMBAT", "WEAPONAIM"]] call MX_off; }],
	["pursueNear", { params ["_u", "_g"]; [_u, _g, { _this + [2] call MX_pursue }] call MX_route; }],
	["fighting", { params ["_u", "_g"]; { _u enableAI _x } forEach ["TARGET", "AUTOTARGET"]; _u doMove _g; }]
];
