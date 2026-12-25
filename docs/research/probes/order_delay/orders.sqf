// How long a soldier takes to act on an order to move, by what he is doing and by who gives the order.
// One lane is a west soldier and an invulnerable east rifleman 120 m to the north. Every order is 60 m to the east.
//
// FO_params: [copies, window, what if]. "What if" is a diagnosis in the bcombat arm, done in the frame of the order to a soldier
// whose fire task holds his speed: "pause" gives the speed back and lets the task go on, "task" ends the task. "off" switches off
// the mod's own rule that an order ends the pause (bcombat_order_ends_pause). Situations:
//   idle    no enemy
//   fire    he fires at a passive enemy in plain view            mg     the same with an automatic rifleman
//   duel    the enemy fires at him, in the open                  wall   the same, he stands behind a low wall
// Orders: doMove (a script), commandMove (the radio order, as a player gives it), player (bcombat arm: commandMove with the
// mod told that a player leads him), waypoint (he leads a group of one and it gets a waypoint). For the first three he
// follows a leader who stands behind him and does nothing.
//
// In every situation but idle the order falls 0 to 0.6 s after a shot of his own, the first one after a random moment 2 to
// 9 s from the enemy's appearance. A line per lane: situation, order, whether it was given, his state at that moment, and seconds
// from the order until his plan is the ordered place, until he has gone 1 m and 3 m and has reached 2 m/s, and until the
// mod's fire pause (a speed limit of 0 or 0.01) ended; -1 for never within the window. Then shots after the order: all, before 1 m;
// and rounds that struck the enemy before 1 m.
// [OD LATE] lines hold the first seconds of a soldier slower than 3 s; the engine cuts them at about 1000 characters.
FO_params params [["_copies", 6], ["_window", 20], ["_whatIf", ""]];
private _isB = isClass (configFile >> "CfgPatches" >> "bcombat");
// The mod runs on the soldiers under test only, so both arms face the same opposition.
if (_isB) then {
	bcombat_allowed_sides = [west];
	bcombat_danger_max_distance = -1;
	OD_led = bcombat_fnc_is_player_led;
	bcombat_fnc_is_player_led = { params ["_unit"]; (_unit getVariable ["OD_player", false]) || { _this call OD_led } };
};
if (_whatIf == "off") then { bcombat_order_ends_pause = false; };
OD_whatIf = ["", _whatIf] select (_whatIf in ["pause", "task"]);
private _orders = ["doMove", "commandMove", "waypoint"];
if (_isB) then { _orders pushBack "player"; };
OD_lanes = [];
{
	private _case = _x;
	{
		private _order = _x;
		for "_i" from 1 to _copies do {
			private _k = count OD_lanes;
			private _at = [500 + 480 * (_k % 16), 500 + 620 * floor (_k / 16), 0];
			private _g = createGroup [west, true];
			if (_order != "waypoint") then {
				private _boss = _g createUnit ["B_Soldier_F", _at vectorAdd [4, -6, 0], [], 0, "CAN_COLLIDE"];
				{ _boss disableAI _x } forEach ["TARGET", "AUTOTARGET", "FIREWEAPON", "PATH", "FSM"];
				_boss setDir 0; _boss allowDamage false;
				_g selectLeader _boss;
			};
			private _u = _g createUnit [["B_Soldier_F", "B_soldier_AR_F"] select (_case == "mg"), _at, [], 0, "CAN_COLLIDE"];
			_u setDir 0; _u allowDamage false; _u allowFleeing 0; _u setSkill 0.7;
			_u setVariable ["OD_player", _order == "player"];
			_g setBehaviour "AWARE"; _g setCombatMode "YELLOW";
			private _lane = createHashMapFromArray [["case", _case], ["order", _order], ["u", _u], ["at", _at], ["e", objNull], ["shot", -1], ["shots", []], ["hits", []], ["struck", []], ["lag", random 0.6], ["seen", []]];
			_u setVariable ["OD_lane", _lane];
			_u addEventHandler ["Fired", {
				params ["_u"];
				private _lane = _u getVariable "OD_lane";
				_lane set ["shot", time]; (_lane get "shots") pushBack time;
			}];
			// Never out of rounds within a lane's life.
			_u addEventHandler ["Reloaded", { params ["_u", "", "", "", "_old"]; if (_old isNotEqualTo []) then { _u addMagazine (_old select 0); }; }];
			if (_case == "wall") then {
				private _w = createVehicle ["Land_CncBarrier_F", _at vectorAdd [0, 1.4, 0], [], 0, "CAN_COLLIDE"];
				_w setDir 0;
			};
			OD_lanes pushBack _lane;
		};
	} forEach _orders;
} forEach ["idle", "fire", "mg", "duel", "wall"];
sleep 6;
{
	private _case = _x get "case";
	if (_case != "idle") then {
		private _u = _x get "u";
		private _e = (createGroup [east, true]) createUnit ["O_Soldier_F", (_x get "at") vectorAdd [0, 120, 0], [], 0, "CAN_COLLIDE"];
		_e allowDamage false; _e allowFleeing 0; _e setDir 180; _e setUnitPos "UP";
		{ _e disableAI _x } forEach (["PATH", "MOVE"] + ([["TARGET", "AUTOTARGET", "FIREWEAPON", "FSM", "ANIM"], []] select (_case in ["duel", "wall"])));
		_e addEventHandler ["Reloaded", { params ["_u", "", "", "", "_old"]; if (_old isNotEqualTo []) then { _u addMagazine (_old select 0); }; }];
		if (_case in ["duel", "wall"]) then { (group _e) setCombatMode "RED"; (group _e) reveal [_u, 4]; };
		(group _u) reveal [_e, 4];
		_x set ["e", _e];
		_e setVariable ["OD_lane", _x];
		_e addEventHandler ["HitPart", {
			(_this select 0) params ["_e", "_shooter", "_round"];
			private _lane = _e getVariable "OD_lane";
			if (_shooter != (_lane get "u") || { _round in (_lane get "struck") }) exitWith {};
			(_lane get "struck") pushBack _round; (_lane get "hits") pushBack time;
		}];
	};
	_x set ["from", time + 2 + random 7];
} forEach OD_lanes;
OD_isB = _isB;
OD_state = {
	params ["_lane"];
	private _u = _lane get "u";
	private _task = ""; private _paused = false; private _look = false; private _held = false;
	if (OD_isB) then {
		_task = [_u] call bcombat_fnc_task_get_name;
		_paused = _u getVariable ["bcombat_fire_stopped", false];
		_look = "holdOrder" in (_u getVariable ["bcombat_fire_state", createHashMap]);
		_held = [_u] call bcombat_fnc_cover_owns_stop;
	};
	[_task, _paused, _look, _held, getForcedSpeed _u, currentCommand _u, stance _u, (vectorMagnitude velocity _u) toFixed 1]
};
OD_eh = addMissionEventHandler ["EachFrame", {
	{
		private _lane = _x;
		private _u = _lane get "u";
		private _t = _lane getOrDefault ["t", -1];
		if (_t < 0) then {
			if (time >= (_lane get "from") && { _lane get "case" == "idle" || { (_lane get "shot") >= (_lane get "from") && { time >= (_lane get "shot") + (_lane get "lag") } } }) then {
				private _goal = (getPosATL _u) vectorAdd [60, 0, 0]; _goal set [2, 0];
				_lane set ["goal", _goal]; _lane set ["start", getPosATL _u]; _lane set ["state", [_lane] call OD_state];
				_lane set ["t", time];
				switch (_lane get "order") do {
					case "doMove": { _u doMove _goal };
					case "waypoint": { (group _u) addWaypoint [_goal, 0] };
					default { _u commandMove _goal };
				};
				if (OD_whatIf != "" && { _u getVariable ["bcombat_fire_stopped", false] }) then {
					if (OD_whatIf == "task") exitWith { [_u] call bcombat_fnc_task_clear; };
					[_u] call bcombat_fnc_stop_clear;
					// The task keeps its clock and takes no second hold on his speed, as it does over a cover stop.
					private _fire = _u getVariable ["bcombat_fire_state", createHashMap];
					_fire set ["paused", false]; _fire set ["coverTiming", true];
				};
				_lane set ["times", [-1, -1, -1, -1, -1]];
			};
		} else {
			private _times = _lane get "times";
			private _dt = time - _t;
			private _gone = _u distance2D (_lane get "start");
			{
				if (_x && { (_times select _forEachIndex) < 0 }) then { _times set [_forEachIndex, _dt]; };
			} forEach [
				((expectedDestination _u) select 0) distance2D (_lane get "goal") < 3 && { (expectedDestination _u) select 1 != "DoNotPlan" },
				_gone >= 1, _gone >= 3, vectorMagnitude velocity _u >= 2, !(getForcedSpeed _u in [0, 0.01])
			];
			if (_dt >= (_lane getOrDefault ["next", 0]) && { (_times select 2) < 0 }) then {
				_lane set ["next", _dt + 1];
				(_lane get "seen") pushBack ([_dt toFixed 1] + ([_lane] call OD_state));
			};
		};
	} forEach OD_lanes;
}];
private _until = time + 40 + _window; // a lane whose soldier never fired gets no order
waitUntil { sleep 1; time > _until || { OD_lanes findIf { !("t" in _x) || { time < (_x get "t") + 21 } } < 0 } };
removeMissionEventHandler ["EachFrame", OD_eh];
{
	private _t = _x getOrDefault ["t", -1];
	if (_t < 0) then { diag_log text format ["[OD] %1", [_x get "case", _x get "order", false]]; continue; };
	private _one = (_x get "times") select 1;
	private _after = (_x get "shots") select { _x > _t && { _x <= _t + 20 } };
	diag_log text format ["[OD] %1", [_x get "case", _x get "order", true, _x get "state", (_x get "times") apply { _x toFixed 2 }, count _after,
		{ _one < 0 || { _x <= _t + _one } } count _after,
		{ _x > _t && { _x <= _t + ([_one, 20] select (_one < 0)) } } count (_x get "hits")]];
	if (_one < 0 || { _one > 3 }) then { diag_log text format ["[OD LATE] %1 %2 %3", _x get "case", _x get "order", _x get "seen"]; };
} forEach OD_lanes;
true
