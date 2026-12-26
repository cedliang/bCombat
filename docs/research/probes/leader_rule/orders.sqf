// Can a real order be told from the change of plan a follower gets when his leader leaves for cover?
// Run by ../moving_start/start/run.py, which provides MS_* and the test helpers. Set in front of it:
//   LR_mood    "AWARE" or "COMBAT"
//   LR_squad   "march" (on a MOVE waypoint) or "halt" (no waypoint)
//   LR_when    "same" (the order in the frame the leader leaves, before or after him), "later" (0.02 to 1.5 s on)
//   LR_server  true, with --hc: the server sends the order to the Headless Client that owns the pair, as a mission does with
//              remoteExec. A doMove, doStop or doFollow given on the server itself does not reach a soldier owned elsewhere.
// Each lane is a pair. The follower makes a direct run to his own spot. "bare": from his formation plan, as a first run is
// today. "own": bCombat first gives him a doMove to that spot, as before a walk, and the run starts in the same frame.
// The run goes on whatever the judges say, so that all of it can be read. The judges:
//   guard    bcombat_fnc_hop_order_replaced, the check of master
//   reading  bcombat_fnc_order_new against the reading before the start
//   cleared  for "bare": the guard, but a plan to the squad's own waypoint is no order as long as his plan has not been
//            seen empty since the start, on a frame or at a change of command in the squad
//   kept     for "own": his plan has been to his own spot and is not any more, or is not after half a second, or his speed
//            is no longer the one the run gave him
private _events = ["none", "none", "none", "none", "move", "stop", "waypoint added", "waypoint moved", "command move", "follow", "speed 0",
	"move to leader's spot", "move to waypoint", "squad move", "stop then follow"];
if (LR_squad == "halt") then { _events = _events - ["waypoint moved", "move to waypoint"]; };
private _lanes = [];
{
	private _way = _x;
	{
		private _leaves = _x;
		{ _lanes pushBack [_way, _leaves, _x]; } forEach _events;
	} forEach ["stays", "runs", "walks"];
} forEach ["bare", "own"];

private _recs = [];
{
	private _at = [600 + (_forEachIndex mod 24) * 180, 600 + floor (_forEachIndex / 24) * 1100 + (MS_mission mod 3) * 7, 0];
	private _u = [west, _at] call BCT_spawnUnit;
	private _p = (group _u) createUnit ["B_Soldier_F", _at vectorAdd [5, -5, 0], [], 0, "NONE"];
	{ _x setDir 0; _x allowFleeing 0; _x setUnitPos "UP"; _x allowDamage false; } forEach [_u, _p];
	private _g = group _u;
	_g setBehaviour LR_mood;
	_g setCombatMode "YELLOW";
	private _rec = createHashMapFromArray [["n", _forEachIndex], ["lane", _x], ["u", _u], ["p", _p], ["g", _g], ["at", _at], ["log", []], ["changes", []], ["empty", false], ["held", false]];
	_g setVariable ["LR", _rec];
	_recs pushBack _rec;
} forEach _lanes;
{ [_x get "u"] call BCT_waitUnitInit; [_x get "p"] call BCT_waitUnitInit; } forEach _recs;
if (LR_squad == "march") then { { ((_x get "g") addWaypoint [(_x get "at") vectorAdd [0, 300, 0], 0]) setWaypointType "MOVE"; } forEach _recs; };
private _until = time + 25;
waitUntil {
	sleep 0.2;
	time > _until || { _recs findIf { !([_x get "p"] call bcombat_fnc_in_formation) || { LR_squad == "march" && { (_x get "u") distance2D (_x get "at") < 15 } } } < 0 }
};

LR_ask = bcombat_fnc_hop_order_replaced;
bcombat_fnc_hop_order_replaced = { false };
LR_state = {
	params ["_p"];
	(expectedDestination _p) params [["_pos", []], ["_mode", ""]];
	[currentCommand _p, _mode, if (count _pos < 2) then { [] } else { [(_pos select 0) toFixed 1, (_pos select 1) toFixed 1] }]
};
LR_plan = {
	params ["_rec"];
	(expectedDestination (_rec get "p")) params [["_pos", []], ["_mode", ""]];
	if (_mode == "DoNotPlan" && { count _pos >= 2 } && { (_pos select [0, 2]) isEqualTo [0, 0] }) then { _rec set ["empty", true]; };
	[_pos, _mode]
};
LR_note = {
	params ["_rec", "_judge", "_what"];
	if !(_judge in _rec) then { _rec set [_judge, [_what, time - (_rec get "t0")]]; };
};
LR_look = {
	params ["_rec"];
	private _p = _rec get "p";
	private _hop = _rec get "hop";
	if ((_hop get "result") != "") exitWith {
		if !("end" in _rec) then { _rec set ["end", [_hop get "result", time - (_rec get "t0"), _p distance2D (_rec get "spot")]]; };
	};
	([_rec] call LR_plan) params ["_pos", "_mode"];
	private _state = [_p] call LR_state;
	private _guard = [_p, _hop] call LR_ask;
	if (_guard) then { [_rec, "guard", "order"] call LR_note; };
	private _new = [_p, _rec get "before", [_p] call bcombat_fnc_order_reading] call bcombat_fnc_order_new;
	if (_new != "") then { [_rec, "reading", _new] call LR_note; };
	private _g = group _p;
	private _wps = waypoints _g;
	private _wp = if (currentWaypoint _g < count _wps) then { waypointPosition [_g, currentWaypoint _g] } else { [] };
	private _led = _mode == "LEADER PLANNED" && { _wp isNotEqualTo [] } && { _pos distance2D _wp < 1 || { _pos distance2D (_rec get "wasWaypoint") < 1 } };
	if (_guard && { !_led || { _rec get "empty" } }) then { [_rec, "cleared", "order"] call LR_note; };
	if ((_rec get "lane" select 0) == "own") then {
		if (getForcedSpeed _p != 20) then { [_rec, "kept", "speed"] call LR_note; };
		private _his = currentCommand _p == "MOVE" && { _mode == "LEADER PLANNED" } && { _pos distance2D (_rec get "spot") <= 2 };
		if (_his) then { _rec set ["held", true]; } else {
			if (_rec get "held" || { currentCommand _p != "MOVE" } || { _mode == "LEADER PLANNED" } || { time - (_rec get "t0") > 0.5 }) then { [_rec, "kept", "order"] call LR_note; };
		};
	};
	private _key = if ("formation" in toLowerANSI _mode) then { [_state select [0, 2], _guard, _new] } else { [_state, _guard, _new] };
	if (_key isNotEqualTo (_rec getOrDefault ["row", []])) then {
		_rec set ["row", _key];
		(_rec get "log") pushBack [(time - (_rec get "t0")) toFixed 2, diag_frameNo - (_rec get "f0"), _state, _guard, _new];
	};
};
LR_give = {
	params ["_event", "_u", "_p", "_west", "_leaderSpot"];
	private _g = group _p;
	switch (_event) do {
		case "move": { _p doMove _west; };
		case "stop": { doStop _p; };
		case "waypoint added": { _g setCurrentWaypoint (_g addWaypoint [_west, 0]); };
		case "waypoint moved": { [_g, currentWaypoint _g] setWaypointPosition [_west, 0]; };
		case "command move": { _p commandMove _west; };
		case "follow": { _p doFollow _u; };
		case "speed 0": { _p forceSpeed 0; };
		case "move to leader's spot": { _p doMove _leaderSpot; };
		case "move to waypoint": { _p doMove (waypointPosition [_g, currentWaypoint _g]); };
		case "squad move": { [_u, _p] doMove _west; };
		case "stop then follow": { doStop _p; _p doFollow _u; };
	};
};
LR_order = {
	params ["_rec"];
	(_rec get "lane") params ["", "", "_event"];
	_rec set ["given", time - (_rec get "t0")];
	if (_event == "none") exitWith {};
	private _args = [_event, _rec get "u", _rec get "p", (_rec get "at") vectorAdd [-80, 40, 0], _rec get "leaderSpot"];
	if (LR_server) then { [[clientOwner, _args], { params ["_owner", "_args"]; [_args, { _this call LR_give }] remoteExecCall ["call", _owner]; }] remoteExecCall ["call", 2]; } else { _args call LR_give; };
};
LR_begin = {
	params ["_rec"];
	(_rec get "lane") params ["_way", "_leaves"];
	private _n = _rec get "n";
	private _u = _rec get "u";
	private _p = _rec get "p";
	private _g = _rec get "g";
	private _spot = (getPosATL _p) vectorAdd [0, 11, 0];
	// In every other mission he has the shorter way and is there while the follower still runs.
	private _leaderSpot = (getPosATL _u) vectorAdd [0, [12, 6] select (MS_mission mod 2), 0];
	{ _rec set _x; } forEach [
		["spot", _spot], ["leaderSpot", _leaderSpot], ["t0", time], ["f0", diag_frameNo], ["before", [_p] call bcombat_fnc_order_reading],
		["was", [_p] call LR_state], ["speed", vectorMagnitude velocity _p],
		["wasWaypoint", if (LR_squad == "march") then { waypointPosition [_g, currentWaypoint _g] } else { [0, 0, 0] }]
	];
	_g addEventHandler ["CommandChanged", {
		params ["_grp", ["_cmd", ""]];
		private _rec = _grp getVariable "LR";
		(_rec get "changes") pushBack [diag_frameNo - (_rec get "f0"), _cmd, ([_rec get "p"] call LR_state) select [0, 2]];
		if ((((_rec getOrDefault ["hop", createHashMap]) getOrDefault ["result", "none"]) == "")) then { [_rec] call LR_plan; };
	}];
	private _plan = [_p, _spot] call bcombat_fnc_hop_probe;
	if ((_plan get "why") != "") exitWith { _rec set ["bad", _plan get "why"]; };
	private _first = _n mod 2 == 0 && { LR_when == "same" };
	if (_way == "own") then { _p doMove _spot; };
	private _hop = [_p, _plan, [], [[], _spot] select (_way == "own")] call bcombat_fnc_hop_start;
	if ((_hop getOrDefault ["result", "?"]) != "") exitWith { _rec set ["bad", _hop get "result"]; };
	_rec set ["hop", _hop];
	if (_first) then { [_rec] call LR_order; };
	switch (_leaves) do {
		case "runs": {
			private _lead = [_u, _leaderSpot] call bcombat_fnc_hop_probe;
			if ((_lead get "why") != "") exitWith { _rec set ["bad", "leader " + (_lead get "why")]; };
			private _run = [_u, _lead, [], [], [{ params ["_u"]; doStop _u; true }, []]] call bcombat_fnc_hop_start;
			if ((_run getOrDefault ["result", "?"]) != "") then { _rec set ["bad", "leader " + (_run get "result")]; };
		};
		case "walks": { _u doMove _leaderSpot; };
	};
	if (!_first && { LR_when == "same" }) then { [_rec] call LR_order; };
};
{
	private _rec = _x;
	isNil {
		[_rec] call LR_begin;
		if ("hop" in _rec) then { _rec set ["pfh", [{ [_this select 0] call LR_look; }, 0, _rec] call CBA_fnc_addPerFrameHandler]; };
	};
	if (LR_when == "later" && { "hop" in _rec }) then {
		private _delay = 0.02 + random 1.48;
		// Every other order comes from a script the scheduler runs, the rest from a frame handler.
		if ((_rec get "n") mod 2 == 0) then { [_rec, _delay] spawn { params ["_rec", "_delay"]; sleep _delay; [_rec] call LR_order; }; } else {
			[{ [_this] call LR_order; }, _rec, _delay] call CBA_fnc_waitAndExecute;
		};
	};
	sleep 0.05;
} forEach _recs;
sleep 6;
{
	private _rec = _x;
	(_rec get "lane") params ["_way", "_leaves", "_event"];
	if ("pfh" in _rec) then { [_rec get "pfh"] call CBA_fnc_removePerFrameHandler; };
	["LANE|n=%1|way=%2|leader=%3|order=%4|bad=%5|speed=%6|was=%7|given=%8|guard=%9|reading=%10|cleared=%11|kept=%12|end=%13|short=%14",
		_rec get "n", _way, _leaves, _event, _rec getOrDefault ["bad", ""], (_rec getOrDefault ["speed", -1]) toFixed 1, (_rec getOrDefault ["was", ["", ""]]) select [0, 2],
		(_rec getOrDefault ["given", -1]) toFixed 3, _rec getOrDefault ["guard", []], _rec getOrDefault ["reading", []], _rec getOrDefault ["cleared", []],
		_rec getOrDefault ["kept", []], _rec getOrDefault ["end", []], MS_mission mod 2] call MS_log;
	["EVENTS n=%1 %2", _rec get "n", (_rec get "changes") select [0, 10]] call MS_log;
	private _log = (_rec get "log") apply { str _x };
	// The log cuts a line at about a thousand characters.
	for "_i" from 0 to (count _log - 1) step 7 do { ["ROWS n=%1 %2", _rec get "n", (_log select [_i, 7]) joinString ";"] call MS_log; };
} forEach _recs;
{ [_x get "u", _x get "p"] call BCT_cleanup; } forEach _recs;
bcombat_fnc_hop_order_replaced = LR_ask;
true
