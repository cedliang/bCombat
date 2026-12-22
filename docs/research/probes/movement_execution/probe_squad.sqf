// Two matched squads on the same two-waypoint route, ambushed from the flank by live riflemen halfway: one steered,
// one not. The ambushers disappear 45 s later and the squad has to finish its route. Nobody takes damage, so both
// squads stay whole. Rows are per squad: what became of its walks to cover, how long men stood still during them, and
// "arrive": the ambushers have never been seen and are put there from kilometres away. Otherwise they stand there as
// captives, whom the squad may already know, and turn hostile.
// whether the mission's waypoints were left alone, completed, and by whom. "close" puts the ambush at 45 m.
// The stock arm never gets a route, so it never hops along one.
MX_request = bcombat_fnc_route_request;
MX_onPath = bcombat_fnc_route_on_path;
bcombat_fnc_route_on_path = {
	private _for = (_this select 0) getVariable ["bcombat_route_for", []];
	_this call MX_onPath;
	if (_for isNotEqualTo [] && { count (_this select 1) > 1 }) then { diag_log text ("[PATH] " + toJSON [["took", time - ((_for select 1) get "at")], ["why", (_for select 1) get "why"], ["points", count ((_for select 1) get "points")], ["fps", round diag_fps]]) };
};
bcombat_fnc_route_request = { if ((_this select 0) getVariable ["MX_steer", true]) then { _this call MX_request } else { createHashMapFromArray [["points", []], ["why", "stock"]] } };
// "now" hops along a route from the start of every walk instead of once the engine has held the soldier; "soon" after 1 s.
if ("now" in _case) then { bcombat_route_first_wait = 0; bcombat_route_wait = 0 };
if ("soon" in _case) then { bcombat_route_first_wait = 1; bcombat_route_wait = 0.6 };
bcombat_allow_smoke_grenades = false;
bcombat_owner_log_size = 200;
MX_hopEnd = bcombat_fnc_hop_end;
bcombat_fnc_hop_end = {
	params ["_u", "_hop", "_result"];
	if (!isNull _u && { "route" in _hop } && { _result != "arrived" } && { (_hop get "result") == "" } && { (_hop get "braking") == "" }) then {
		private _from = getPosASL _u;
		private _ahead = _from vectorAdd [1.5 * sin getDir _u, 1.5 * cos getDir _u, 0];
		private _z = getTerrainHeightASL _from;
		private _hits = [];
		if (_result == "blocked") then {
			if ([_u, _from, _ahead] call bcombat_fnc_hop_man_in_lane) then { _hits pushBack "man" };
			if !([_u, _from, _ahead, 0.25, _hop get "boxes", true] call bcombat_fnc_hop_boxes_clear) then { _hits pushBack "box" };
			if !([_u, _from, _ahead, 0.02, _hop get "boxes", true] call bcombat_fnc_hop_boxes_clear) then { _hits pushBack "box centre" };
			{
				private _side = [_x * cos getDir _u, -_x * sin getDir _u, 0];
				{ if ([_from vectorAdd _side vectorAdd [0, 0, _x], _ahead vectorAdd _side vectorAdd [0, 0, _x], _u] call bcombat_fnc_hop_ray_blocked) then { _hits pushBack format ["ray %1 %2 %3", _side apply { _x toFixed 1 }, _x, typeOf ((lineIntersectsSurfaces [_from vectorAdd _side vectorAdd [0, 0, _x], _ahead vectorAdd _side vectorAdd [0, 0, _x], _u, objNull, true, 1, "GEOM", "NONE"]) param [0, [0, 0, objNull]] select 2)] } } forEach [0.35, 1];
			} forEach [0, -0.25, 0.25];
		};
		diag_log text ("[ENDED] " + toJSON [["hits", _hits], ["turn", round (((((_u getDir (_hop get "aim")) - getDir _u + 540) mod 360) - 180))], ["aim", (_u distance2D (_hop get "aim")) toFixed 1], ["why", _result], ["after", round (100 * (time - (_hop get "start"))) / 100], ["ran", (_hop get "runAt") >= 0], ["left", round (_hop get "left")], ["leg", _hop get "leg"], ["legs", count (_hop get "path")],
			["cmd", currentCommand _u], ["pre", _hop get "preCmd"], ["mode", (expectedDestination _u) select 1], ["moved", round (((expectedDestination _u) select 0) distance2D (_hop get "preDest"))], ["leader", _u == leader _u], ["anim", animationState _u]]);
	};
	_this call MX_hopEnd
};
private _far = [90, 45] select ("close" in _case);
private _all = [];
private _squads = [];
for "_i" from 0 to 1 do {
	private _on = (_i + _rotation) mod 2 == 0;
	private _base = [800, 1500 + 3500 * _i, 0];
	private _g = createGroup [west, true];
	private _team = [];
	{
		private _u = _g createUnit [_x, _base vectorAdd [-6 * _forEachIndex, -4 * _forEachIndex, 0], [], 0, "NONE"];
		_u allowDamage false;
		_u allowFleeing 0;
		_u setVariable ["MX_steer", _on];
		_team pushBack _u;
		_all pushBack _u;
	} forEach ["B_Soldier_TL_F", "B_Soldier_F", "B_soldier_AR_F", "B_Soldier_F", "B_Soldier_GL_F", "B_Soldier_F"];
	// Scattered walls along the way, the same for both squads.
	private _seed = 7919 * _rotation;
	for "_k" from 0 to 27 do {
		private _w = createVehicle [["Land_CncWall4_F", "Land_CncBarrier_F"] select (_k mod 2),
			_base vectorAdd [20 + 8 * _k, -18 + 36 * ((_seed + _k) random 1), 0], [], 0, "CAN_COLLIDE"];
		_w setDir (180 * ((_seed + 100 + _k) random 1));
		_all pushBack _w;
	};
	_g setBehaviour "AWARE";
	_g setCombatMode "YELLOW";
	_g setSpeedMode "NORMAL";
	private _spots = [_base vectorAdd [150, 0, 0], _base vectorAdd [215, 0, 0]];
	{ private _wp = _g addWaypoint [_x, 0]; _wp setWaypointType "MOVE"; _wp setWaypointCompletionRadius 8 } forEach _spots;
	// The engine moves a waypoint placed on a wall aside. Compare with where they really are.
	_spots = ((waypoints _g) select [1, 2]) apply { waypointPosition _x };
	private _foes = createGroup [east, true];
	for "_k" from 0 to 3 do {
		private _e = _foes createUnit ["O_Soldier_F", _base vectorAdd [80 + 12 * _k, _far, 0], [], 0, "NONE"];
		_e setDir 180;
		_e disableAI "PATH";
		_e allowDamage false;
		if ("arrive" in _case) then {
			_e setVariable ["MX_spot", getPosATL _e];
			_e setPosATL [-3000 - 60 * _k, -3000 - 400 * _i, 0];
			_e disableAI "MOVE";
		} else { _e setCaptive true };
		_e disableAI "FIREWEAPON";
		_all pushBack _e;
	};
	_g addEventHandler ["KnowsAboutChanged", {
		params ["_group", "_target", "", "_old"];
		if (_old == 0 && { (side group _target) getFriend west < 0.6 }) then { _group setVariable ["MX_newAt", time] };
	}];
	_squads pushBack createHashMapFromArray [
		["on", _on], ["team", _team], ["g", _g], ["spots", _spots], ["foes", _foes], ["contact", -1], ["wp1", -1], ["wp2", -1], ["men", -1],
		["walk", 0], ["still", 0], ["long", 0], ["exposed", 0], ["last", time], ["t0", time], ["stand", createHashMap]
	];
};
sleep 2;
isNil {
	{
		private _s = _x;
		_s set ["t0", time];
		[{
			params ["_s", "_handle"];
			private _g = _s get "g";
			if (isNull _g || { "done" in _s }) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
			private _dt = time - (_s get "last");
			_s set ["last", time];
			private _now = time - (_s get "t0");
			private _team = _s get "team";
			if ((_s get "contact") < 0 && { ((getPosATL leader _g) select 0) > 870 }) then {
				_s set ["contact", _now];
				{ _x setCaptive false; if (!isNil { _x getVariable "MX_spot" }) then { _x setPosATL (_x getVariable "MX_spot"); _x enableAI "MOVE" }; _x enableAI "FIREWEAPON"; _x reveal [leader _g, 4]; _x doTarget (_team select (_forEachIndex mod 6)) } forEach units (_s get "foes");
			};
			if ((_s get "contact") >= 0 && { _now > (_s get "contact") + 45 } && { !isNull (_s get "foes") }) then { { deleteVehicle _x } forEach units (_s get "foes") };
			if ((_s get "wp1") < 0 && { currentWaypoint _g >= 2 }) then { _s set ["wp1", _now] };
			if ((_s get "wp2") < 0 && { currentWaypoint _g >= 3 }) then { _s set ["wp2", _now] };
			private _last = (_s get "spots") select 1;
			if ((_s get "men") < 0 && { ({ _x distance2D _last < 45 } count _team) == count _team }) then { _s set ["men", _now] };
			private _stand = _s get "stand";
			{
				private _k = str _forEachIndex;
				if ([_x] call bcombat_fnc_cover_moving) then {
					_s set ["walk", (_s get "walk") + _dt];
					if (vectorMagnitude velocity _x < 0.5) then {
						_s set ["still", (_s get "still") + _dt];
						private _for = (_stand getOrDefault [_k, 0]) + _dt;
						if (_for >= 2.5 && { _for - _dt < 2.5 }) then {
							_s set ["long", (_s get "long") + 1];
							private _log = (_x getVariable ["bcombat_owner_log", []]) select { (_x select 1) == "cover" };
							private _sent = _log select { (_x select 2) == "moving" };
							private _goal = [_x] call bcombat_fnc_cover_target;
							private _way = _x getVariable ["bcombat_route", createHashMap];
							diag_log text ("[HELD] " + toJSON [["arm", ["stock", "steer"] select (_s get "on")], ["man", _forEachIndex], ["leader", _x == leader _g],
								["sinceOrder", round (10 * (time - (_sent param [count _sent - 1, [time]] select 0))) / 10], ["how", _sent param [count _sent - 1, ["", "", "", "", ""]] select 4],
								["cmd", currentCommand _x], ["mode", (expectedDestination _x) select 1], ["planOff", round (((expectedDestination _x) select 0) distance2D _goal)],
								["left", round (_x distance2D _goal)], ["sinceNew", round (time - (_g getVariable ["MX_newAt", -100]))], ["anim", animationState _x], ["state", getUnitState _x],
								["stance", stance _x], ["posture", unitPos _x], ["wanted", _x getVariable ["bcombat_stance", ""]], ["speed", getForcedSpeed _x], ["hop", [_x] call bcombat_fnc_hop_active],
								["path", _x checkAIFeature "PATH" && { _x checkAIFeature "MOVE" }], ["supp", (getSuppression _x) toFixed 1], ["why", _way getOrDefault ["why", "none"]],
								["route", count (_way getOrDefault ["points", []])], ["fired", _x getVariable ["MX_shots", 0]]]);
						};
						_stand set [_k, _for];
					} else { _stand set [_k, 0] };
				} else { _stand set [_k, 0] };
			} forEach _team;
		}, 0, _s] call CBA_fnc_addPerFrameHandler;
	} forEach _squads;
};
[{ (_squads findIf { (_x get "men") < 0 }) < 0 }, _window, 0.5] call BCT_waitUntil;
{
	private _s = _x;
	_s set ["done", true];
	private _team = _s get "team";
	private _g = _s get "g";
	private _ends = [];
	{ _ends append ((_x getVariable ["bcombat_owner_log", []]) select { (_x select 1) == "cover" && { (_x select 2) in ["holding", "arrived", "abandoned"] } }) } forEach _team;
	// Every hop along a route and what followed it.
	{
		private _log = (_x getVariable ["bcombat_owner_log", []]) select { (_x select 1) == "cover" };
		{
			if ((_x param [5, ""]) find " route" >= 0) then {
				diag_log text ("[ROUTE] " + toJSON [["sent", _x param [5, ""]], ["after", round (100 * ((_x select 0) - ((_log param [_forEachIndex - 1, _x]) select 0))) / 100],
					["next", (_log param [_forEachIndex + 1, ["", "", "", "", "", ""]]) select [2, 4]], ["took", round (100 * (((_log param [_forEachIndex + 1, _x]) select 0) - (_x select 0))) / 100]]);
			};
		} forEach _log;
	} forEach _team;
	// A soldier refused over and over: what came before.
	{
		private _log = _x getVariable ["bcombat_owner_log", []];
		private _i = _log findIf { (_x param [5, ""]) == "new order before launch" };
		if (_i >= 0) then { diag_log text ("[REFUSED] " + toJSON [["arm", ["stock", "steer"] select (_s get "on")], ["leader", _x == leader _g], ["times", { (_x param [5, ""]) == "new order before launch" } count _log], ["log", (_log select [(_i - 10) max 0, 13]) apply { [(_x select 0) toFixed 1] + (_x select [1, 5]) }]]) };
	} forEach _team;
	// One line per walk: how long from the order to its end.
	{
		private _open = -1;
		private _log = _x getVariable ["bcombat_owner_log", []];
		{
			_x params ["_at", "_what", "_phase", "", "_how", "_why"];
			if (_what == "cover") then {
				if (_phase == "requested") then { _open = _at };
				if (_open >= 0 && { _phase in ["holding", "arrived", "abandoned"] }) then {
					if (_why == "order replaced") then {
						private _i = _log find _x;
						diag_log text ("[REPLACED] " + toJSON [["arm", ["stock", "steer"] select (_s get "on")], ["before", (_log select [(_i - 5) max 0, 6]) apply { [round (10 * ((_x select 0) - _at)) / 10] + (_x select [1, 5]) }]]);
					};
					diag_log text ("[WALK] " + toJSON [["arm", ["stock", "steer"] select (_s get "on")], ["took", round (100 * (_at - _open)) / 100], ["end", _phase], ["why", _why]]);
					_open = -1;
				};
			};
		} forEach (_x getVariable ["bcombat_owner_log", []]);
	} forEach _team;
	private _made = _ends select { (_x select 2) != "abandoned" };
	private _r = { (round (_this * 100)) / 100 };
	[
		["arm", ["stock", "steer"] select (_s get "on")], ["contact", (_s get "contact") call _r], ["wp1", (_s get "wp1") call _r],
		["wp2", (_s get "wp2") call _r], ["men", (_s get "men") call _r], ["walks", count _ends], ["made", count _made],
		["timedOut", { (_x param [5, ""]) == "timed out" } count _ends], ["walk", (_s get "walk") call _r], ["still", (_s get "still") call _r],
		["long", _s get "long"], ["same", count waypoints _g == 3 && { (_s get "spots") findIf { private _p = _x; (waypoints _g) findIf { waypointPosition _x distance2D _p < 0.1 } < 0 } < 0 }],
		["stops", { currentCommand _x == "STOP" } count _team], ["locked", { !(_x checkAIFeature "TARGET") || { getForcedSpeed _x >= 0 } } count _team],
		["wps", str ((waypoints _g) apply { [waypointType _x, ((waypointPosition _x) vectorDiff ((_s get "spots") select 0)) apply { round _x }] })], ["leaderLeft", (leader _g distance2D ((_s get "spots") select 1)) call _r], ["steering", { [_x] call bcombat_fnc_hop_active } count _team]
	] call MX_row;
} forEach _squads;
[_all] call BCT_cleanup;
bcombat_fnc_route_request = MX_request;
bcombat_fnc_hop_end = MX_hopEnd;
bcombat_fnc_route_on_path = MX_onPath;
true
